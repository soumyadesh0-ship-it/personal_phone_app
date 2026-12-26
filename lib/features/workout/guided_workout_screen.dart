import 'dart:async';
import 'dart:convert';

import 'package:drift/drift.dart' show Variable;
import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

import '../../core/database/app_database.dart';
import '../../core/database/workouts_repository.dart';
import '../../core/theme/app_palette.dart';
import '../../core/widgets/playful_widgets.dart';

class GuidedWorkoutsScreen extends StatefulWidget {
  const GuidedWorkoutsScreen({
    super.key,
    required this.database,
    required this.workoutsRepository,
  });
  final AppDatabase database;
  final WorkoutsRepository workoutsRepository;
  @override
  State<GuidedWorkoutsScreen> createState() => _GuidedWorkoutsScreenState();
}

class _GuidedWorkoutsScreenState extends State<GuidedWorkoutsScreen> {
  List<Map<String, Object?>> _routines = const [];
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final rows = await widget.database
        .customSelect(
          'SELECT r.id,r.name,r.activity_type,COUNT(e.id) AS exercise_count FROM workout_routines r LEFT JOIN routine_exercises e ON e.routine_id=r.id GROUP BY r.id ORDER BY r.created_at',
        )
        .get();
    if (mounted) {
      setState(
        () => _routines = rows
            .map((row) => Map<String, Object?>.from(row.data))
            .toList(),
      );
    }
  }

  Future<void> _routineDialog({Map<String, Object?>? item}) async {
    final name = TextEditingController(text: item?['name'] as String? ?? '');
    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(item == null ? 'New routine' : 'Edit routine'),
        content: TextField(
          controller: name,
          autofocus: true,
          decoration: const InputDecoration(labelText: 'Routine name'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (name.text.trim().isNotEmpty) {
                Navigator.pop(context, name.text.trim());
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (result == null) return;
    if (item == null) {
      await widget.database.customStatement(
        'INSERT INTO workout_routines(id,name,activity_type,created_at) VALUES(?,?,?,?)',
        [
          const Uuid().v4(),
          result,
          'Strength',
          DateTime.now().millisecondsSinceEpoch,
        ],
      );
    } else {
      await widget.database.customStatement(
        'UPDATE workout_routines SET name=? WHERE id=?',
        [result, item['id']],
      );
    }
    await _load();
  }

  Future<void> _delete(Map<String, Object?> item) async {
    await widget.database.customStatement(
      'DELETE FROM routine_exercises WHERE routine_id=?',
      [item['id']],
    );
    await widget.database.customStatement(
      'DELETE FROM workout_routines WHERE id=?',
      [item['id']],
    );
    await _load();
  }

  Future<void> _openRoutine(Map<String, Object?> item) async {
    await Navigator.of(context).push(
      PlayfulPageRoute<void>(
        builder: (_) => RoutineExercisesScreen(
          database: widget.database,
          routineId: item['id']! as String,
          routineName: item['name']! as String,
        ),
      ),
    );
    _load();
  }

  Future<void> _start(Map<String, Object?> item) async {
    await Navigator.of(context).push(
      PlayfulPageRoute<void>(
        builder: (_) => GuidedSessionScreen(
          database: widget.database,
          repository: widget.workoutsRepository,
          routineId: item['id']! as String,
          routineName: item['name']! as String,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Guided workouts'),
      actions: [
        IconButton(
          onPressed: _routineDialog,
          tooltip: 'Create routine',
          icon: const Icon(Icons.add_rounded),
        ),
      ],
    ),
    body: ListView(
      padding: const EdgeInsets.all(20),
      children: [
        for (final routine in _routines)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: PlayfulCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          routine['name']! as String,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ),
                      IconButton(
                        onPressed: () => _routineDialog(item: routine),
                        icon: const Icon(Icons.edit_outlined),
                      ),
                      IconButton(
                        onPressed: () => _delete(routine),
                        icon: const Icon(Icons.delete_outline_rounded),
                      ),
                    ],
                  ),
                  Text(
                    '${routine['exercise_count']} exercises · ${routine['activity_type']}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    alignment: WrapAlignment.end,
                    children: [
                      TextButton.icon(
                        onPressed: () => _openRoutine(routine),
                        icon: const Icon(Icons.tune_rounded),
                        label: const Text('Edit exercises'),
                      ),
                      FilledButton.icon(
                        onPressed: () => _start(routine),
                        icon: const Icon(Icons.play_arrow_rounded),
                        label: const Text('Start'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        if (_routines.isEmpty)
          const PlayfulCard(
            child: Text('Create a routine and add exercises to begin.'),
          ),
      ],
    ),
  );
}

class RoutineExercisesScreen extends StatefulWidget {
  const RoutineExercisesScreen({
    super.key,
    required this.database,
    required this.routineId,
    required this.routineName,
  });
  final AppDatabase database;
  final String routineId;
  final String routineName;
  @override
  State<RoutineExercisesScreen> createState() => _RoutineExercisesScreenState();
}

class _RoutineExercisesScreenState extends State<RoutineExercisesScreen> {
  List<Map<String, Object?>> _exercises = const [];
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final rows = await widget.database
        .customSelect(
          'SELECT * FROM routine_exercises WHERE routine_id=? ORDER BY position',
          variables: [Variable<String>(widget.routineId)],
        )
        .get();
    if (mounted) {
      setState(
        () => _exercises = rows
            .map((r) => Map<String, Object?>.from(r.data))
            .toList(),
      );
    }
  }

  Future<void> _edit({Map<String, Object?>? item}) async {
    final name = TextEditingController(text: item?['name'] as String? ?? '');
    final sets = TextEditingController(text: '${item?['set_count'] ?? 3}');
    final reps = TextEditingController(text: '${item?['reps_per_set'] ?? 10}');
    final seconds = TextEditingController(
      text: '${item?['suggested_seconds'] ?? 60}',
    );
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(item == null ? 'Add exercise' : 'Edit exercise'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: name,
              autofocus: true,
              decoration: const InputDecoration(labelText: 'Exercise name'),
            ),
            TextField(
              controller: sets,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Sets'),
            ),
            TextField(
              controller: reps,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Repetitions per set',
              ),
            ),
            TextField(
              controller: seconds,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Suggested seconds per set',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (name.text.trim().isNotEmpty) Navigator.pop(context, true);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (result != true) return;
    final values = [
      name.text.trim(),
      int.tryParse(sets.text) ?? 3,
      int.tryParse(reps.text) ?? 10,
      int.tryParse(seconds.text) ?? 60,
    ];
    if (item == null) {
      await widget.database.customStatement(
        'INSERT INTO routine_exercises(id,routine_id,name,set_count,reps_per_set,suggested_seconds,position) VALUES(?,?,?,?,?,?,?)',
        [const Uuid().v4(), widget.routineId, ...values, _exercises.length],
      );
    } else {
      await widget.database.customStatement(
        'UPDATE routine_exercises SET name=?,set_count=?,reps_per_set=?,suggested_seconds=? WHERE id=?',
        [...values, item['id']],
      );
    }
    await _load();
  }

  Future<void> _delete(Map<String, Object?> item) async {
    await widget.database.customStatement(
      'DELETE FROM routine_exercises WHERE id=?',
      [item['id']],
    );
    await _load();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(widget.routineName),
      actions: [
        IconButton(onPressed: _edit, icon: const Icon(Icons.add_rounded)),
      ],
    ),
    body: ListView(
      padding: const EdgeInsets.all(20),
      children: [
        for (final exercise in _exercises)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: PlayfulCard(
              child: ListTile(
                title: Text(exercise['name']! as String),
                subtitle: Text(
                  '${exercise['set_count']} sets · ${exercise['reps_per_set']} reps · ${exercise['suggested_seconds']} sec/set',
                ),
                trailing: Wrap(
                  children: [
                    IconButton(
                      onPressed: () => _edit(item: exercise),
                      icon: const Icon(Icons.edit_outlined),
                    ),
                    IconButton(
                      onPressed: () => _delete(exercise),
                      icon: const Icon(Icons.delete_outline),
                    ),
                  ],
                ),
              ),
            ),
          ),
        if (_exercises.isEmpty)
          const PlayfulCard(child: Text('Add exercises to this routine.')),
      ],
    ),
  );
}

class GuidedSessionScreen extends StatefulWidget {
  const GuidedSessionScreen({
    super.key,
    required this.database,
    required this.repository,
    required this.routineId,
    required this.routineName,
  });
  final AppDatabase database;
  final WorkoutsRepository repository;
  final String routineId;
  final String routineName;
  @override
  State<GuidedSessionScreen> createState() => _GuidedSessionScreenState();
}

class _GuidedSessionScreenState extends State<GuidedSessionScreen> {
  List<Map<String, Object?>> _exercises = const [];
  final Map<String, Set<int>> _sets = {};
  final Map<String, int> _seconds = {};
  final Set<String> _finishedTimers = {};
  String? _activeId;
  DateTime? _runStart;
  Timer? _ticker;
  int _selected = 0;
  bool _saving = false;
  bool _logged = false;
  @override
  void initState() {
    super.initState();
    _load();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && _activeId != null) setState(() {});
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    final rows = await widget.database
        .customSelect(
          'SELECT * FROM routine_exercises WHERE routine_id=? ORDER BY position',
          variables: [Variable<String>(widget.routineId)],
        )
        .get();
    if (mounted) {
      setState(
        () => _exercises = rows
            .map((r) => Map<String, Object?>.from(r.data))
            .toList(),
      );
    }
  }

  int _elapsed(Map<String, Object?> exercise) =>
      (_seconds[exercise['id']] ?? 0) +
      (_activeId == exercise['id'] && _runStart != null
          ? DateTime.now().difference(_runStart!).inSeconds
          : 0);
  void _toggleTimer(Map<String, Object?> exercise) {
    final id = exercise['id']! as String;
    if (_finishedTimers.contains(id)) return;
    setState(() {
      if (_activeId == id) {
        _seconds[id] = _elapsed(exercise);
        _activeId = null;
        _runStart = null;
      } else {
        if (_activeId != null) {
          final previous = _exercises.firstWhere((e) => e['id'] == _activeId);
          _seconds[_activeId!] = _elapsed(previous);
        }
        _activeId = id;
        _runStart = DateTime.now();
      }
    });
  }

  void _finishTimer(Map<String, Object?> exercise) {
    final id = exercise['id']! as String;
    setState(() {
      if (_activeId == id) _seconds[id] = _elapsed(exercise);
      if (_activeId == id) {
        _activeId = null;
        _runStart = null;
      }
      _finishedTimers.add(id);
    });
  }

  int get _setCount => _sets.values.fold(0, (total, set) => total + set.length);
  int get _completeExercises => _exercises
      .where(
        (exercise) =>
            (_sets[exercise['id']]?.length ?? 0) ==
            (exercise['set_count']! as int),
      )
      .length;
  int get _reps => _exercises.fold(
    0,
    (total, e) =>
        total + (_sets[e['id']]?.length ?? 0) * (e['reps_per_set']! as int),
  );
  int get _totalSeconds =>
      _seconds.values.fold(0, (a, b) => a + b) +
      (_activeId == null
          ? 0
          : _elapsed(_exercises.firstWhere((e) => e['id'] == _activeId)) -
                (_seconds[_activeId] ?? 0));
  Future<void> _logWorkout() async {
    if (_saving || _logged || _setCount == 0) return;
    setState(() => _saving = true);
    if (_activeId != null) {
      final active = _exercises.firstWhere((e) => e['id'] == _activeId);
      _seconds[_activeId!] = _elapsed(active);
      _activeId = null;
      _runStart = null;
    }
    final notes = jsonEncode({
      'guided': true,
      'sets': _sets.map((id, value) => MapEntry(id, value.toList())),
      'exerciseSeconds': _seconds,
      'totalReps': _reps,
    });
    try {
      await widget.repository.addWorkout(
        name: widget.routineName,
        activityType: 'Strength',
        workoutDate: DateTime.now(),
        durationMinutes: (_totalSeconds / 60).ceil().clamp(1, 1440),
        notes: notes,
      );
      if (mounted) {
        setState(() {
          _logged = true;
          _saving = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Workout saved for today.')),
        );
      }
    } catch (_) {
      if (mounted) setState(() => _saving = false);
      rethrow;
    }
  }

  @override
  Widget build(BuildContext context) {
    final exercises = _exercises;
    return Scaffold(
      appBar: AppBar(title: Text(widget.routineName)),
      body: exercises.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(18),
              children: [
                PlayfulCard(
                  color: AppPalette.softTint(
                    AppPalette.lime,
                    Theme.of(context).brightness,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          '$_completeExercises/${_exercises.length} exercises complete',
                        ),
                      ),
                      Text('$_setCount sets · $_reps reps'),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                for (var i = 0; i < exercises.length; i++) ...[
                  Builder(
                    builder: (context) {
                      final exercise = exercises[i];
                      final id = exercise['id']! as String;
                      final setCount = exercise['set_count']! as int;
                      final reps = exercise['reps_per_set']! as int;
                      final completed = _sets.putIfAbsent(id, () => <int>{});
                      final elapsed = _elapsed(exercise);
                      return PlayfulCard(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    exercise['name']! as String,
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium,
                                  ),
                                ),
                                if (completed.length == setCount)
                                  const Icon(
                                    Icons.check_circle_rounded,
                                    color: AppPalette.lime,
                                  ),
                              ],
                            ),
                            Text(
                              '$setCount sets · $reps reps per set · suggested ${(exercise['suggested_seconds']! as int) ~/ 60} min/set',
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 6,
                              children: [
                                for (var set = 0; set < setCount; set++)
                                  FilterChip(
                                    label: Text('Set ${set + 1}'),
                                    selected: completed.contains(set),
                                    onSelected: (selected) => setState(() {
                                      if (selected) {
                                        completed.add(set);
                                      } else {
                                        completed.remove(set);
                                      }
                                    }),
                                  ),
                              ],
                            ),
                            Wrap(
                              alignment: WrapAlignment.spaceBetween,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text(
                                  'Exercise time ${elapsed ~/ 60}:${(elapsed % 60).toString().padLeft(2, '0')}',
                                ),
                                FilledButton.tonalIcon(
                                  onPressed: () =>
                                      setState(() => _selected = i),
                                  icon: const Icon(Icons.touch_app_outlined),
                                  label: Text(
                                    _selected == i ? 'Selected' : 'Select',
                                  ),
                                ),
                                TextButton.icon(
                                  onPressed: _finishedTimers.contains(id)
                                      ? null
                                      : () => _toggleTimer(exercise),
                                  icon: Icon(
                                    _activeId == id
                                        ? Icons.pause_rounded
                                        : Icons.play_arrow_rounded,
                                  ),
                                  label: Text(
                                    _activeId == id
                                        ? 'Pause'
                                        : _finishedTimers.contains(id)
                                        ? 'Finished'
                                        : _seconds.containsKey(id)
                                        ? 'Resume'
                                        : 'Start timer',
                                  ),
                                ),
                                if (!_finishedTimers.contains(id) &&
                                    _seconds.containsKey(id) &&
                                    _activeId != id)
                                  TextButton(
                                    onPressed: () => _finishTimer(exercise),
                                    child: const Text('Finish'),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 8),
                ],
                const SizedBox(height: 8),
                Text(
                  'Workout summary',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                Text(
                  '$_setCount sets completed · $_reps repetitions · ${_totalSeconds ~/ 60} min timed',
                ),
                const SizedBox(height: 10),
                FilledButton.icon(
                  onPressed: _setCount == 0 || _saving || _logged
                      ? null
                      : _logWorkout,
                  icon: Icon(
                    _logged ? Icons.check_rounded : Icons.save_rounded,
                  ),
                  label: Text(
                    _logged
                        ? 'Workout logged'
                        : _saving
                        ? 'Saving…'
                        : 'Log Workout for Today',
                  ),
                ),
              ],
            ),
    );
  }
}
