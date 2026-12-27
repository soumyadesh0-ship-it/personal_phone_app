import 'dart:async';

import 'package:drift/drift.dart' show Variable;
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

import '../../core/database/app_database.dart';
import '../../core/theme/app_palette.dart';
import '../../core/widgets/playful_widgets.dart';

class ActivitiesScreen extends StatefulWidget {
  const ActivitiesScreen({super.key, required this.database});
  final AppDatabase database;
  @override
  State<ActivitiesScreen> createState() => _ActivitiesScreenState();
}

class _ActivitiesScreenState extends State<ActivitiesScreen> {
  List<Map<String, Object?>> _activities = const [];
  final Map<String, int> _todaySeconds = {};
  final Map<String, int> _weekSeconds = {};
  List<Map<String, Object?>> _completedSessions = const [];
  Set<String> _frequentActivityIds = const {};
  bool _loading = true;
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final monday = today.subtract(
      Duration(days: today.weekday - DateTime.monday),
    );
    final rows = await widget.database
        .customSelect(
          'SELECT * FROM personal_activities ORDER BY is_favorite DESC,name',
        )
        .get();
    final sessions = await widget.database.customSelect('''
      SELECT s.id,s.activity_id,s.started_at,s.ended_at,s.duration_seconds,s.notes,a.name
      FROM activity_sessions s LEFT JOIN personal_activities a ON a.id=s.activity_id
      WHERE s.ended_at IS NOT NULL ORDER BY s.started_at DESC
    ''').get();
    final frequentRows = await widget.database.customSelect('''
      SELECT activity_id,COUNT(*) AS session_count
      FROM activity_sessions WHERE ended_at IS NOT NULL
      GROUP BY activity_id ORDER BY session_count DESC LIMIT 3
    ''').get();
    final sums = await widget.database
        .customSelect(
          '''SELECT activity_id,
            SUM(CASE WHEN started_at >= ? THEN duration_seconds ELSE 0 END) AS today_total,
            SUM(duration_seconds) AS week_total
            FROM activity_sessions WHERE started_at >= ? AND started_at < ?
              AND ended_at IS NOT NULL GROUP BY activity_id''',
          variables: [
            Variable<int>(today.millisecondsSinceEpoch),
            Variable<int>(monday.millisecondsSinceEpoch),
            Variable<int>(now.millisecondsSinceEpoch),
          ],
        )
        .get();
    if (!mounted) return;
    setState(() {
      _activities = rows.map((r) => Map<String, Object?>.from(r.data)).toList();
      _completedSessions = sessions
          .map((row) => Map<String, Object?>.from(row.data))
          .toList();
      _frequentActivityIds = frequentRows
          .map((row) => row.read<String>('activity_id'))
          .toSet();
      _todaySeconds.clear();
      _weekSeconds.clear();
      for (final row in sums) {
        _todaySeconds[row.read<String>('activity_id')] = row.read<int>(
          'today_total',
        );
        _weekSeconds[row.read<String>('activity_id')] = row.read<int>(
          'week_total',
        );
      }
      _loading = false;
    });
  }

  Future<void> _editSession(Map<String, Object?> session) async {
    final duration = TextEditingController(
      text: '${(session['duration_seconds']! as int) ~/ 60}',
    );
    final notes = TextEditingController(text: session['notes']! as String);
    final result = await showDialog<(int, String)?>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Edit completed session'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: duration,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Minutes spent'),
            ),
            TextField(
              controller: notes,
              decoration: const InputDecoration(labelText: 'Notes'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final minutes = int.tryParse(duration.text);
              if (minutes != null && minutes > 0) {
                Navigator.pop(context, (minutes, notes.text.trim()));
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    duration.dispose();
    notes.dispose();
    if (result == null) return;
    await widget.database.customStatement(
      'UPDATE activity_sessions SET duration_seconds=?,notes=? WHERE id=? AND ended_at IS NOT NULL',
      [result.$1 * 60, result.$2, session['id']],
    );
    await _load();
  }

  Future<void> _deleteSession(Map<String, Object?> session) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete completed session?'),
        content: const Text('This removes the saved activity session.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await widget.database.customStatement(
      'DELETE FROM activity_sessions WHERE id=? AND ended_at IS NOT NULL',
      [session['id']],
    );
    await _load();
  }

  Future<void> _createOrEdit({Map<String, Object?>? item}) async {
    final name = TextEditingController(text: item?['name'] as String? ?? '');
    final category = TextEditingController(
      text: item?['category'] as String? ?? 'Personal',
    );
    final target = TextEditingController(
      text: '${item?['target_minutes'] ?? 20}',
    );
    var period = item?['goal_period'] as String? ?? 'daily';
    final result = await showDialog<(String, String, int, String)?>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(item == null ? 'Add an activity' : 'Edit activity'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: name,
                autofocus: true,
                decoration: const InputDecoration(labelText: 'Name'),
              ),
              TextField(
                controller: category,
                decoration: const InputDecoration(labelText: 'Category'),
              ),
              TextField(
                controller: target,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Target duration in minutes',
                ),
              ),
              DropdownButtonFormField<String>(
                initialValue: period,
                decoration: const InputDecoration(labelText: 'Goal period'),
                items: const [
                  DropdownMenuItem(value: 'daily', child: Text('Daily')),
                  DropdownMenuItem(value: 'weekly', child: Text('Weekly')),
                ],
                onChanged: (value) =>
                    setDialogState(() => period = value ?? 'daily'),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                final minutes = int.tryParse(target.text) ?? 20;
                if (name.text.trim().isNotEmpty && minutes > 0) {
                  Navigator.pop(context, (
                    name.text.trim(),
                    category.text.trim(),
                    minutes,
                    period,
                  ));
                }
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    if (result == null) return;
    final now = DateTime.now().millisecondsSinceEpoch;
    if (item == null) {
      await widget.database.customStatement(
        'INSERT INTO personal_activities(id,name,category,target_minutes,goal_period,created_at) VALUES(?,?,?,?,?,?)',
        [
          const Uuid().v4(),
          result.$1,
          result.$2.isEmpty ? 'Personal' : result.$2,
          result.$3,
          result.$4,
          now,
        ],
      );
    } else {
      await widget.database.customStatement(
        'UPDATE personal_activities SET name=?, category=?, target_minutes=?, goal_period=? WHERE id=?',
        [
          result.$1,
          result.$2.isEmpty ? 'Personal' : result.$2,
          result.$3,
          result.$4,
          item['id'],
        ],
      );
    }
    await _load();
  }

  Future<void> _delete(Map<String, Object?> item) async {
    await widget.database.customStatement(
      'DELETE FROM activity_sessions WHERE activity_id=?',
      [item['id']],
    );
    await widget.database.customStatement(
      'DELETE FROM personal_activities WHERE id=?',
      [item['id']],
    );
    await _load();
  }

  Future<void> _toggleFavorite(Map<String, Object?> item) async {
    await widget.database.customStatement(
      'UPDATE personal_activities SET is_favorite=? WHERE id=?',
      [(item['is_favorite']! as int) == 0 ? 1 : 0, item['id']],
    );
    await _load();
  }

  Future<void> _start(Map<String, Object?> item) async {
    await Navigator.of(context).push(
      PlayfulPageRoute<void>(
        builder: (_) => ActivityTimerScreen(
          database: widget.database,
          id: item['id']! as String,
          name: item['name']! as String,
          targetMinutes: item['target_minutes']! as int,
        ),
      ),
    );
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Your activities'),
        actions: [
          IconButton(
            onPressed: _createOrEdit,
            tooltip: 'Add activity',
            icon: const Icon(Icons.add_rounded),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(20),
              children: [
                PlayfulCard(
                  color: AppPalette.softTint(AppPalette.lime, theme.brightness),
                  padding: const EdgeInsets.all(18),
                  child: Text(
                    'Choose one small thing to make time for. Your activity sessions stay on this device.',
                    style: theme.textTheme.bodyMedium,
                  ),
                ),
                const SizedBox(height: 14),
                if (_activities.isEmpty)
                  PlayfulCard(
                    child: Column(
                      children: [
                        const Icon(Icons.draw_rounded, size: 34),
                        const SizedBox(height: 8),
                        const Text('Add a personal activity to get started.'),
                        const SizedBox(height: 10),
                        FilledButton.icon(
                          onPressed: _createOrEdit,
                          icon: const Icon(Icons.add),
                          label: const Text('Create activity'),
                        ),
                      ],
                    ),
                  )
                else ...[
                  if (_activities.any((item) => item['is_favorite'] == 1)) ...[
                    Text(
                      'Favourites (shown first)',
                      style: theme.textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                  ],
                  for (final item in _activities) ...[
                    Builder(
                      builder: (context) {
                        final id = item['id']! as String;
                        final period =
                            item['goal_period'] as String? ?? 'daily';
                        final completed = (_todaySeconds[id] ?? 0) ~/ 60;
                        final target = item['target_minutes']! as int;
                        final shownCompleted = period == 'weekly'
                            ? (_weekSeconds[id] ?? 0) ~/ 60
                            : completed;
                        return PlayfulCard(
                          padding: const EdgeInsets.all(15),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  CircleAvatar(
                                    child: const Icon(Icons.spa_outlined),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          item['name']! as String,
                                          style: theme.textTheme.titleSmall,
                                        ),
                                        Text(
                                          item['category']! as String,
                                          style: theme.textTheme.labelSmall,
                                        ),
                                        if (_frequentActivityIds.contains(id))
                                          Text(
                                            'Frequently used',
                                            style: theme.textTheme.labelSmall,
                                          ),
                                      ],
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: item['is_favorite'] == 1
                                        ? 'Remove favorite'
                                        : 'Add favorite',
                                    onPressed: () => _toggleFavorite(item),
                                    icon: Icon(
                                      item['is_favorite'] == 1
                                          ? Icons.star_rounded
                                          : Icons.star_outline_rounded,
                                    ),
                                  ),
                                  IconButton(
                                    onPressed: () => _createOrEdit(item: item),
                                    icon: const Icon(Icons.edit_outlined),
                                  ),
                                  IconButton(
                                    onPressed: () => _delete(item),
                                    icon: const Icon(
                                      Icons.delete_outline_rounded,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 9),
                              LinearProgressIndicator(
                                value: (shownCompleted / target).clamp(0, 1),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                period == 'weekly'
                                    ? '$shownCompleted of $target min this week'
                                    : '$shownCompleted of $target min today',
                                style: theme.textTheme.labelSmall,
                              ),
                              Align(
                                alignment: Alignment.centerRight,
                                child: FilledButton.tonalIcon(
                                  onPressed: () => _start(item),
                                  icon: const Icon(Icons.play_arrow_rounded),
                                  label: const Text('Start session'),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 10),
                  ],
                  if (_activities.isNotEmpty)
                    Align(
                      alignment: Alignment.center,
                      child: TextButton.icon(
                        onPressed: _createOrEdit,
                        icon: const Icon(Icons.add),
                        label: const Text('Add an activity'),
                      ),
                    ),
                ],
                const SizedBox(height: 18),
                Text('Completed sessions', style: theme.textTheme.titleMedium),
                const SizedBox(height: 8),
                if (_completedSessions.isEmpty)
                  const PlayfulCard(
                    child: Text(
                      'Completed activity sessions will appear here.',
                    ),
                  )
                else
                  for (final session in _completedSessions)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: PlayfulCard(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        child: ListTile(
                          title: Text(
                            session['name'] as String? ?? 'Saved activity',
                          ),
                          subtitle: Text(
                            '${DateFormat('EEE, d MMM · h:mm a').format(DateTime.fromMillisecondsSinceEpoch(session['started_at']! as int).toLocal())} · ${(session['duration_seconds']! as int) ~/ 60} min${(session['notes']! as String).isEmpty ? '' : ' · ${session['notes']}'}',
                          ),
                          trailing: PopupMenuButton<String>(
                            onSelected: (value) => value == 'edit'
                                ? _editSession(session)
                                : _deleteSession(session),
                            itemBuilder: (context) => const [
                              PopupMenuItem(value: 'edit', child: Text('Edit')),
                              PopupMenuItem(
                                value: 'delete',
                                child: Text('Delete'),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
              ],
            ),
    );
  }
}

class ActivityTimerScreen extends StatefulWidget {
  const ActivityTimerScreen({
    super.key,
    required this.database,
    required this.id,
    required this.name,
    required this.targetMinutes,
  });
  final AppDatabase database;
  final String id;
  final String name;
  final int targetMinutes;
  @override
  State<ActivityTimerScreen> createState() => _ActivityTimerScreenState();
}

class SavedActivitySuggestions extends StatefulWidget {
  const SavedActivitySuggestions({super.key, required this.database});
  final AppDatabase database;
  @override
  State<SavedActivitySuggestions> createState() =>
      _SavedActivitySuggestionsState();
}

class _SavedActivitySuggestionsState extends State<SavedActivitySuggestions> {
  late Future<List<Map<String, Object?>>> _activities;
  @override
  void initState() {
    super.initState();
    _activities = _load();
  }

  Future<List<Map<String, Object?>>> _load() async {
    final rows = await widget.database
        .customSelect(
          'SELECT id,name,category,target_minutes FROM personal_activities ORDER BY is_favorite DESC,name',
        )
        .get();
    return rows.map((row) => Map<String, Object?>.from(row.data)).toList();
  }

  @override
  Widget build(
    BuildContext context,
  ) => FutureBuilder<List<Map<String, Object?>>>(
    future: _activities,
    builder: (context, snapshot) {
      if (snapshot.connectionState != ConnectionState.done) {
        return const SizedBox.shrink();
      }
      final activities = snapshot.data ?? const [];
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Suggested personal activities',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          if (activities.isEmpty)
            PlayfulCard(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  const Icon(Icons.draw_rounded),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text(
                      'Add activities you care about, then start a session whenever you have a little time.',
                    ),
                  ),
                  TextButton(
                    onPressed: () => Navigator.of(context).push(
                      PlayfulPageRoute<void>(
                        builder: (_) =>
                            ActivitiesScreen(database: widget.database),
                      ),
                    ),
                    child: const Text('Add'),
                  ),
                ],
              ),
            )
          else
            for (final activity in activities.take(2))
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: PlayfulCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.spa_outlined),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              activity['name']! as String,
                              style: Theme.of(context).textTheme.titleSmall,
                            ),
                            Text(
                              '${activity['category']} · ${activity['target_minutes']} min goal',
                              style: Theme.of(context).textTheme.labelSmall,
                            ),
                          ],
                        ),
                      ),
                      TextButton.icon(
                        onPressed: () => Navigator.of(context).push(
                          PlayfulPageRoute<void>(
                            builder: (_) => ActivityTimerScreen(
                              database: widget.database,
                              id: activity['id']! as String,
                              name: activity['name']! as String,
                              targetMinutes: activity['target_minutes']! as int,
                            ),
                          ),
                        ),
                        icon: const Icon(Icons.play_arrow_rounded),
                        label: const Text('Start'),
                      ),
                    ],
                  ),
                ),
              ),
        ],
      );
    },
  );
}

class _ActivityTimerScreenState extends State<ActivityTimerScreen> {
  Timer? _ticker;
  int _elapsed = 0;
  int? _runStarted;
  String? _sessionId;
  bool _running = false;
  final _notes = TextEditingController();
  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_running && mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _start() async {
    final now = DateTime.now().millisecondsSinceEpoch;
    if (_sessionId == null) {
      _sessionId = const Uuid().v4();
      await widget.database.customStatement(
        'INSERT INTO activity_sessions(id,activity_id,started_at,duration_seconds) VALUES(?,?,?,0)',
        [_sessionId, widget.id, now],
      );
    } else {
      await widget.database.customStatement(
        'UPDATE activity_sessions SET duration_seconds=? WHERE id=?',
        [_elapsed ~/ 1000, _sessionId],
      );
    }
    setState(() {
      _runStarted = now;
      _running = true;
    });
  }

  Future<void> _pause() async {
    final nowElapsed =
        DateTime.now().millisecondsSinceEpoch -
        (_runStarted ?? DateTime.now().millisecondsSinceEpoch);
    setState(() {
      _elapsed += nowElapsed;
      _runStarted = null;
      _running = false;
    });
    await widget.database.customStatement(
      'UPDATE activity_sessions SET duration_seconds=? WHERE id=?',
      [_elapsed ~/ 1000, _sessionId],
    );
  }

  Future<void> _finish() async {
    if (_running) await _pause();
    if (_sessionId != null) {
      await widget.database.customStatement(
        'UPDATE activity_sessions SET ended_at=?, duration_seconds=?, notes=? WHERE id=?',
        [
          DateTime.now().millisecondsSinceEpoch,
          _elapsed ~/ 1000,
          _notes.text.trim(),
          _sessionId,
        ],
      );
    }
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final elapsed = _running && _runStarted != null
        ? _elapsed + DateTime.now().millisecondsSinceEpoch - _runStarted!
        : _elapsed;
    final minutes = elapsed ~/ 60000;
    final seconds = (elapsed ~/ 1000) % 60;
    final progress = (elapsed / (widget.targetMinutes * 60000)).clamp(0.0, 1.0);
    return Scaffold(
      appBar: AppBar(title: const Text('Activity session')),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.self_improvement_rounded, size: 56),
              const SizedBox(height: 12),
              Text(
                widget.name,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 6),
              Text('Target ${widget.targetMinutes} minutes'),
              const SizedBox(height: 22),
              SizedBox(
                width: 220,
                height: 220,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox.expand(
                      child: CircularProgressIndicator(
                        value: progress,
                        strokeWidth: 10,
                      ),
                    ),
                    Text(
                      '$minutes:${seconds.toString().padLeft(2, '0')}',
                      style: Theme.of(context).textTheme.displaySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  FilledButton.icon(
                    onPressed: _running ? _pause : _start,
                    icon: Icon(
                      _running ? Icons.pause_rounded : Icons.play_arrow_rounded,
                    ),
                    label: Text(
                      _running
                          ? 'Pause'
                          : _elapsed == 0
                          ? 'Start'
                          : 'Resume',
                    ),
                  ),
                  if (_sessionId != null) ...[
                    const SizedBox(width: 10),
                    FilledButton.tonal(
                      onPressed: _finish,
                      child: const Text('Finish'),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _notes,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Session notes (optional)',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
