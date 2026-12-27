import 'dart:convert';

import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/database/app_database.dart';
import '../../core/database/entries_repository.dart';
import '../../core/database/workouts_repository.dart';
import '../../core/theme/app_palette.dart';
import '../../core/widgets/playful_widgets.dart';
import '../capture/entry_detail_screen.dart';
import '../expenses/expenses_screen.dart';
import '../wellbeing/mood_tracker.dart';
import '../workout/workout_detail_screen.dart';

class ActivityCalendarScreen extends StatefulWidget {
  const ActivityCalendarScreen({
    super.key,
    required this.database,
    required this.entriesRepository,
    required this.workoutsRepository,
  });

  final AppDatabase database;
  final EntriesRepository entriesRepository;
  final WorkoutsRepository workoutsRepository;

  @override
  State<ActivityCalendarScreen> createState() => _ActivityCalendarScreenState();
}

class _ActivityCalendarScreenState extends State<ActivityCalendarScreen> {
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);
  DateTime _selected = DateTime.now();
  late Future<List<_ActivityEvent>> _events;
  final Set<String> _selectedKinds = {
    'Journal entry',
    'Voice note',
    'Workout',
    'Personal activity',
    'Mood',
    'Expense',
  };

  static const _filterKinds = <(String, String)>[
    ('Journal entry', 'Journal'),
    ('Voice note', 'Voice'),
    ('Workout', 'Workout'),
    ('Personal activity', 'Activity'),
    ('Mood', 'Mood'),
    ('Expense', 'Expense'),
  ];

  DateTime _day(DateTime value) => DateTime(value.year, value.month, value.day);

  @override
  void initState() {
    super.initState();
    _events = _loadEvents();
  }

  Future<List<_ActivityEvent>> _loadEvents() async {
    final result = <_ActivityEvent>[];
    final entries = await widget.entriesRepository.getAllEntries();
    for (final entry in entries) {
      result.add(
        _ActivityEvent(
          at: entry.createdAt.toLocal(),
          day: _day(entry.createdAt.toLocal()),
          kind: entry.type == 'audio' ? 'Voice note' : 'Journal entry',
          title: entry.transcript,
          source: entry,
        ),
      );
    }

    final workouts = await widget.workoutsRepository.getAllWorkouts();
    for (final workout in workouts) {
      var exerciseSummary = '';
      try {
        final parsed = jsonDecode(workout.notes);
        if (parsed is Map && parsed['exerciseNames'] is List) {
          exerciseSummary = (parsed['exerciseNames'] as List)
              .whereType<String>()
              .join(', ');
        }
      } catch (_) {}
      result.add(
        _ActivityEvent(
          at: workout.workoutDate.toLocal(),
          day: _day(workout.workoutDate.toLocal()),
          kind: 'Workout',
          title: exerciseSummary.isEmpty
              ? workout.name
              : '${workout.name}: $exerciseSummary',
          detail: '${workout.durationMinutes} min',
          source: workout,
        ),
      );
    }

    final activityRows = await widget.database.customSelect('''
      SELECT s.id,s.activity_id,s.started_at,s.ended_at,s.duration_seconds,s.notes,a.name
      FROM activity_sessions s LEFT JOIN personal_activities a ON a.id=s.activity_id
      WHERE s.started_at IS NOT NULL
    ''').get();
    for (final row in activityRows) {
      final started = DateTime.fromMillisecondsSinceEpoch(
        row.read<int>('started_at'),
      ).toLocal();
      final duration = row.read<int>('duration_seconds');
      result.add(
        _ActivityEvent(
          at: started,
          day: _day(started),
          kind: 'Personal activity',
          title: row.readNullable<String>('name') ?? 'Saved activity',
          detail: '${duration ~/ 60} min',
          source: _ActivitySessionRecord(
            row.read<String>('id'),
            row.readNullable<String>('name') ?? 'Saved activity',
            started,
            duration,
            row.read<String>('notes'),
          ),
        ),
      );
    }

    final moods = await widget.database
        .customSelect(
          'SELECT id,mood_date,mood,notes,updated_at FROM daily_moods',
        )
        .get();
    for (final row in moods) {
      final date = DateTime.fromMillisecondsSinceEpoch(
        row.read<int>('mood_date'),
      ).toLocal();
      final savedAt = DateTime.fromMillisecondsSinceEpoch(
        row.read<int>('updated_at'),
      ).toLocal();
      result.add(
        _ActivityEvent(
          at: savedAt,
          day: _day(date),
          kind: 'Mood',
          title: row.read<String>('mood'),
          detail: row.read<String>('notes'),
          source: row.read<String>('id'),
        ),
      );
    }

    final expenses = await widget.database.customSelect('''
      SELECT id,expense_date,created_at,description,amount_minor,category
      FROM expenses
    ''').get();
    for (final row in expenses) {
      final date = DateTime.fromMillisecondsSinceEpoch(
        row.read<int>('expense_date'),
      ).toLocal();
      final created = DateTime.fromMillisecondsSinceEpoch(
        row.read<int>('created_at'),
      ).toLocal();
      result.add(
        _ActivityEvent(
          at: created,
          day: _day(date),
          kind: 'Expense',
          title: row.read<String>('description'),
          detail:
              '${row.read<String>('category')} · ${(row.read<int>('amount_minor') / 100).toStringAsFixed(2)}',
          source: row.read<String>('id'),
        ),
      );
    }

    result.sort((a, b) => a.at.compareTo(b.at));
    return result;
  }

  Future<void> _openEvent(_ActivityEvent event) async {
    switch (event.kind) {
      case 'Journal entry':
      case 'Voice note':
        await Navigator.of(context).push(
          PlayfulPageRoute<void>(
            builder: (_) => EntryDetailScreen(
              entry: event.source as EntryItem,
              repository: widget.entriesRepository,
            ),
          ),
        );
      case 'Workout':
        await Navigator.of(context).push(
          PlayfulPageRoute<void>(
            builder: (_) => WorkoutDetailScreen(
              workout: event.source as WorkoutItem,
              repository: widget.workoutsRepository,
            ),
          ),
        );
      case 'Mood':
        await showDialog<void>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text('${event.title} mood'),
            content: Text(
              event.detail.isEmpty ? 'Saved for this day.' : event.detail,
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Close'),
              ),
              TextButton(
                onPressed: () {
                  Navigator.pop(context);
                  Navigator.of(this.context).push(
                    PlayfulPageRoute<void>(
                      builder: (_) =>
                          MoodHistoryScreen(database: widget.database),
                    ),
                  );
                },
                child: const Text('Mood history'),
              ),
            ],
          ),
        );
      case 'Expense':
        await showDialog<void>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(event.title),
            content: Text(
              '${event.detail}\n${DateFormat('EEEE, d MMM yyyy').format(event.day)}',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Close'),
              ),
              TextButton(
                onPressed: () {
                  Navigator.pop(context);
                  Navigator.of(this.context).push(
                    PlayfulPageRoute<void>(
                      builder: (_) => ExpensesScreen(database: widget.database),
                    ),
                  );
                },
                child: const Text('Expenses'),
              ),
            ],
          ),
        );
      case 'Personal activity':
        final session = event.source as _ActivitySessionRecord;
        await showDialog<void>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(session.name),
            content: Text(
              '${DateFormat('h:mm a').format(session.startedAt)} · ${session.durationSeconds ~/ 60} minutes${session.notes.isEmpty ? '' : '\n\n${session.notes}'}',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Close'),
              ),
            ],
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<List<_ActivityEvent>>(
    future: _events,
    builder: (context, snapshot) {
      final events = snapshot.data ?? const <_ActivityEvent>[];
      final visibleEvents = events
          .where((event) => _selectedKinds.contains(event.kind))
          .toList();
      final markedDays = visibleEvents.map((event) => event.day).toSet();
      final dayEvents = visibleEvents
          .where((event) => event.day == _day(_selected))
          .toList();
      final first = DateTime(_month.year, _month.month, 1);
      final leading = first.weekday - DateTime.monday;
      final daysInMonth = DateTime(_month.year, _month.month + 1, 0).day;
      final count = ((leading + daysInMonth + 6) ~/ 7) * 7;
      final palette = AppColors.of(context);
      final theme = Theme.of(context);
      return ListView(
        padding: const EdgeInsets.fromLTRB(18, 10, 18, 28),
        children: [
          PlayfulCard(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                Row(
                  children: [
                    IconButton(
                      onPressed: () => setState(
                        () => _month = DateTime(_month.year, _month.month - 1),
                      ),
                      icon: const Icon(Icons.chevron_left_rounded),
                    ),
                    Expanded(
                      child: Center(
                        child: Text(
                          DateFormat('MMMM yyyy').format(_month),
                          style: theme.textTheme.titleMedium,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: () => setState(() {
                        _month = DateTime.now();
                        _selected = DateTime.now();
                      }),
                      child: const Text('Today'),
                    ),
                    IconButton(
                      onPressed: () => setState(
                        () => _month = DateTime(_month.year, _month.month + 1),
                      ),
                      icon: const Icon(Icons.chevron_right_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    for (final label in const [
                      'M',
                      'T',
                      'W',
                      'T',
                      'F',
                      'S',
                      'S',
                    ])
                      Expanded(
                        child: Center(
                          child: Text(label, style: theme.textTheme.labelSmall),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                for (var row = 0; row < count ~/ 7; row++)
                  Row(
                    children: [
                      for (var column = 0; column < 7; column++)
                        Expanded(
                          child: _calendarCell(
                            context,
                            first,
                            leading + row * 7 + column,
                            daysInMonth,
                            markedDays,
                            palette,
                          ),
                        ),
                    ],
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text(
            DateFormat('EEEE, d MMMM').format(_selected),
            style: theme.textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          if (snapshot.connectionState != ConnectionState.done)
            const LinearProgressIndicator()
          else if (dayEvents.isEmpty)
            const PlayfulCard(child: Text('No saved activity for this date.'))
          else
            for (final event in dayEvents)
              Padding(
                padding: const EdgeInsets.only(bottom: 7),
                child: PlayfulCard(
                  onTap: () => _openEvent(event),
                  padding: const EdgeInsets.all(13),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 62,
                        child: Text(
                          DateFormat('h:mm a').format(event.at),
                          style: theme.textTheme.labelSmall,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              event.kind,
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: palette.inkMuted,
                              ),
                            ),
                            Text(
                              event.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.titleSmall,
                            ),
                            if (event.detail.isNotEmpty)
                              Text(
                                event.detail,
                                style: theme.textTheme.bodySmall,
                              ),
                          ],
                        ),
                      ),
                      const Icon(Icons.chevron_right_rounded),
                    ],
                  ),
                ),
              ),
          const SizedBox(height: 16),
          Text('Filter by type', style: theme.textTheme.titleSmall),
          const SizedBox(height: 6),
          Material(
            color: Colors.transparent,
            child: Wrap(
              spacing: 6,
              children: [
                for (final (kind, label) in _filterKinds)
                  FilterChip(
                    label: Text(label),
                    selected: _selectedKinds.contains(kind),
                    onSelected: (selected) => setState(() {
                      if (selected) {
                        _selectedKinds.add(kind);
                      } else {
                        _selectedKinds.remove(kind);
                      }
                    }),
                  ),
              ],
            ),
          ),
        ],
      );
    },
  );

  Widget _calendarCell(
    BuildContext context,
    DateTime first,
    int offset,
    int daysInMonth,
    Set<DateTime> markedDays,
    AppColors palette,
  ) {
    final number = offset + 1;
    final inMonth = number >= 1 && number <= daysInMonth;
    final date = DateTime(_month.year, _month.month, number);
    final selected = inMonth && _day(date) == _day(_selected);
    final marked = inMonth && markedDays.contains(_day(date));
    final isToday = inMonth && _day(date) == _day(DateTime.now());
    return GestureDetector(
      onTap: inMonth ? () => setState(() => _selected = date) : null,
      child: SizedBox(
        height: 42,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 32,
              height: 29,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: selected ? Theme.of(context).colorScheme.primary : null,
                borderRadius: BorderRadius.circular(10),
                border: isToday && !selected
                    ? Border.all(color: palette.inkMuted)
                    : null,
              ),
              child: Text(
                inMonth ? '$number' : '',
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: selected
                      ? Theme.of(context).colorScheme.onPrimary
                      : null,
                ),
              ),
            ),
            Container(
              width: 4,
              height: 4,
              decoration: BoxDecoration(
                color: marked ? AppPalette.coral : Colors.transparent,
                shape: BoxShape.circle,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ActivityEvent {
  const _ActivityEvent({
    required this.at,
    required this.day,
    required this.kind,
    required this.title,
    this.detail = '',
    required this.source,
  });
  final DateTime at;
  final DateTime day;
  final String kind;
  final String title;
  final String detail;
  final Object source;
}

class _ActivitySessionRecord {
  const _ActivitySessionRecord(
    this.id,
    this.name,
    this.startedAt,
    this.durationSeconds,
    this.notes,
  );
  final String id;
  final String name;
  final DateTime startedAt;
  final int durationSeconds;
  final String notes;
}
