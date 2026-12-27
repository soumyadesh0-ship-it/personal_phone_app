import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

import '../../core/database/app_database.dart';
import '../../core/database/entries_repository.dart';
import '../../core/database/workouts_repository.dart';
import '../../core/theme/app_palette.dart';
import '../../core/widgets/playful_widgets.dart';
import '../capture/entry_detail_screen.dart';
import '../expenses/expenses_screen.dart';
import '../wellbeing/activities_screen.dart';
import '../workout/guided_workout_screen.dart';
import '../workout/workout_detail_screen.dart';

class GlobalSearchScreen extends StatefulWidget {
  const GlobalSearchScreen({
    super.key,
    required this.database,
    required this.entriesRepository,
    required this.workoutsRepository,
  });

  final AppDatabase database;
  final EntriesRepository entriesRepository;
  final WorkoutsRepository workoutsRepository;

  @override
  State<GlobalSearchScreen> createState() => _GlobalSearchScreenState();
}

class _GlobalSearchScreenState extends State<GlobalSearchScreen> {
  final _controller = TextEditingController();
  String _query = '';
  late final Future<List<_SearchRecord>> _records = _load();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<List<_SearchRecord>> _load() async {
    final result = <_SearchRecord>[];
    for (final entry in await widget.entriesRepository.getAllEntries()) {
      result.add(
        _SearchRecord(
          kind: entry.type == 'audio' ? 'Voice recording' : 'Journal entry',
          title: entry.transcript,
          detail: entry.type == 'audio'
              ? 'Recording: ${entry.mediaPath == null ? 'Audio' : p.basenameWithoutExtension(entry.mediaPath!)}'
              : 'Capture',
          source: entry,
        ),
      );
    }
    for (final workout in await widget.workoutsRepository.getAllWorkouts()) {
      result.add(
        _SearchRecord(
          kind: 'Workout',
          title: workout.name,
          detail: workout.notes,
          source: workout,
        ),
      );
    }
    final activities = await widget.database.customSelect('''
      SELECT a.id,a.name,a.category,'' AS notes,NULL AS started_at,NULL AS duration_seconds
      FROM personal_activities a
      UNION ALL
      SELECT s.activity_id AS id,COALESCE(a.name,'Saved activity') AS name,
        'Completed activity' AS category,s.notes,s.started_at,s.duration_seconds
      FROM activity_sessions s LEFT JOIN personal_activities a ON a.id=s.activity_id
      WHERE s.ended_at IS NOT NULL
    ''').get();
    for (final row in activities) {
      result.add(
        _SearchRecord(
          kind: row.readNullable<int>('started_at') == null
              ? 'Activity'
              : 'Activity session',
          title: row.read<String>('name'),
          detail:
              '${row.read<String>('category')} ${row.read<String>('notes')}',
          source: row,
        ),
      );
    }
    final expenses = await widget.database.customSelect('''
      SELECT id,description,category,amount_minor,notes FROM expenses
    ''').get();
    for (final row in expenses) {
      result.add(
        _SearchRecord(
          kind: 'Expense',
          title: row.read<String>('description'),
          detail:
              '${row.read<String>('category')} ${row.read<String>('notes')} ${(row.read<int>('amount_minor') / 100).toStringAsFixed(2)}',
          source: row,
        ),
      );
    }
    final routines = await widget.database.customSelect('''
      SELECT r.id,r.name,r.activity_type,
        COALESCE(GROUP_CONCAT(e.name,' '),'') AS exercise_names
      FROM workout_routines r LEFT JOIN routine_exercises e ON e.routine_id=r.id
      GROUP BY r.id
    ''').get();
    for (final row in routines) {
      result.add(
        _SearchRecord(
          kind: 'Workout routine',
          title: row.read<String>('name'),
          detail:
              '${row.read<String>('activity_type')} ${row.read<String>('exercise_names')}',
          source: row,
        ),
      );
    }
    return result;
  }

  Future<void> _open(_SearchRecord record) async {
    switch (record.kind) {
      case 'Journal entry':
      case 'Voice recording':
        await Navigator.of(context).push(
          PlayfulPageRoute<void>(
            builder: (_) => EntryDetailScreen(
              entry: record.source as EntryItem,
              repository: widget.entriesRepository,
            ),
          ),
        );
      case 'Workout':
        await Navigator.of(context).push(
          PlayfulPageRoute<void>(
            builder: (_) => WorkoutDetailScreen(
              workout: record.source as WorkoutItem,
              repository: widget.workoutsRepository,
            ),
          ),
        );
      case 'Activity':
        await Navigator.of(context).push(
          PlayfulPageRoute<void>(
            builder: (_) => ActivitiesScreen(database: widget.database),
          ),
        );
      case 'Activity session':
        final row = record.source as dynamic;
        await showDialog<void>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(record.title),
            content: Text(
              '${DateTime.fromMillisecondsSinceEpoch(row.read<int>('started_at')).toLocal()}\n${row.read<int>('duration_seconds') ~/ 60} minutes${row.read<String>('notes').isEmpty ? '' : '\n\n${row.read<String>('notes')}'}',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Close'),
              ),
            ],
          ),
        );
      case 'Expense':
        final row = record.source as dynamic;
        await showDialog<void>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(record.title),
            content: Text(
              '${row.read<String>('category')} · ${(row.read<int>('amount_minor') / 100).toStringAsFixed(2)}${row.read<String>('notes').isEmpty ? '' : '\n\n${row.read<String>('notes')}'}',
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
      case 'Workout routine':
        await Navigator.of(context).push(
          PlayfulPageRoute<void>(
            builder: (_) => GuidedWorkoutsScreen(
              database: widget.database,
              workoutsRepository: widget.workoutsRepository,
            ),
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Search your records')),
    body: FutureBuilder<List<_SearchRecord>>(
      future: _records,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return const Center(child: Text('Search is unavailable right now.'));
        }
        final query = _query.trim().toLowerCase();
        final matches = query.isEmpty
            ? const <_SearchRecord>[]
            : (snapshot.data ?? const <_SearchRecord>[])
                  .where(
                    (item) =>
                        item.title.toLowerCase().contains(query) ||
                        item.detail.toLowerCase().contains(query) ||
                        item.kind.toLowerCase().contains(query),
                  )
                  .toList();
        return ListView(
          padding: const EdgeInsets.all(20),
          children: [
            TextField(
              controller: _controller,
              autofocus: true,
              onChanged: (value) => setState(() => _query = value),
              decoration: InputDecoration(
                labelText:
                    'Search journal, voice, activities, expenses, workouts',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _query.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Clear search',
                        onPressed: () {
                          _controller.clear();
                          setState(() => _query = '');
                        },
                        icon: const Icon(Icons.close_rounded),
                      ),
              ),
            ),
            const SizedBox(height: 14),
            if (query.isEmpty)
              const PlayfulCard(
                child: Text(
                  'Search stays on this device. Enter a word or phrase to find saved records.',
                ),
              )
            else if (matches.isEmpty)
              const PlayfulCard(child: Text('No matching saved records.'))
            else
              for (final record in matches)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: PlayfulCard(
                    onTap: () => _open(record),
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        Icon(
                          record.kind == 'Expense'
                              ? Icons.receipt_long_outlined
                              : record.kind.contains('Workout')
                              ? Icons.fitness_center_rounded
                              : Icons.search_rounded,
                          color: AppColors.of(context).ink,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                record.kind,
                                style: Theme.of(context).textTheme.labelSmall,
                              ),
                              Text(
                                record.title,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                              if (record.detail.isNotEmpty)
                                Text(
                                  record.detail,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                            ],
                          ),
                        ),
                        const Icon(Icons.chevron_right_rounded),
                      ],
                    ),
                  ),
                ),
          ],
        );
      },
    ),
  );
}

class _SearchRecord {
  const _SearchRecord({
    required this.kind,
    required this.title,
    required this.detail,
    required this.source,
  });

  final String kind;
  final String title;
  final String detail;
  final Object source;
}
