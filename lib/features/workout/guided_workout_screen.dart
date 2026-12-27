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
          'SELECT r.id,r.name,r.activity_type,r.sort_order,COUNT(e.id) AS exercise_count FROM workout_routines r LEFT JOIN routine_exercises e ON e.routine_id=r.id GROUP BY r.id ORDER BY r.sort_order,r.created_at',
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
        'INSERT INTO workout_routines(id,name,activity_type,created_at,sort_order) VALUES(?,?,?,?,?)',
        [
          const Uuid().v4(),
          result,
          'Strength',
          DateTime.now().millisecondsSinceEpoch,
          _routines.length,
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

  Future<void> _moveRoutine(int index, int delta) async {
    final target = index + delta;
    if (target < 0 || target >= _routines.length) return;
    final reordered = [..._routines];
    final moved = reordered.removeAt(index);
    reordered.insert(target, moved);
    await widget.database.transaction(() async {
      for (var i = 0; i < reordered.length; i++) {
        await widget.database.customStatement(
          'UPDATE workout_routines SET sort_order=? WHERE id=?',
          [i, reordered[i]['id']],
        );
      }
    });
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
        for (
          var routineIndex = 0;
          routineIndex < _routines.length;
          routineIndex++
        )
          Builder(
            builder: (context) {
              final routine = _routines[routineIndex];
              return Padding(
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
                            tooltip: 'Move routine up',
                            onPressed: routineIndex == 0
                                ? null
                                : () => _moveRoutine(routineIndex, -1),
                            icon: const Icon(Icons.arrow_upward_rounded),
                          ),
                          IconButton(
                            tooltip: 'Move routine down',
                            onPressed: routineIndex == _routines.length - 1
                                ? null
                                : () => _moveRoutine(routineIndex, 1),
                            icon: const Icon(Icons.arrow_downward_rounded),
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
              );
            },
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

  Future<void> _moveExercise(int index, int delta) async {
    final target = index + delta;
    if (target < 0 || target >= _exercises.length) return;
    final reordered = [..._exercises];
    final moved = reordered.removeAt(index);
    reordered.insert(target, moved);
    await widget.database.transaction(() async {
      for (var i = 0; i < reordered.length; i++) {
        await widget.database.customStatement(
          'UPDATE routine_exercises SET position=? WHERE id=?',
          [i, reordered[i]['id']],
        );
      }
    });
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
        for (
          var exerciseIndex = 0;
          exerciseIndex < _exercises.length;
          exerciseIndex++
        )
          Builder(
            builder: (context) {
              final exercise = _exercises[exerciseIndex];
              return Padding(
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
                          tooltip: 'Move exercise up',
                          onPressed: exerciseIndex == 0
                              ? null
                              : () => _moveExercise(exerciseIndex, -1),
                          icon: const Icon(Icons.arrow_upward_rounded),
                        ),
                        IconButton(
                          tooltip: 'Move exercise down',
                          onPressed: exerciseIndex == _exercises.length - 1
                              ? null
                              : () => _moveExercise(exerciseIndex, 1),
                          icon: const Icon(Icons.arrow_downward_rounded),
                        ),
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
              );
            },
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
    this.embedded = false,
  });
  final AppDatabase database;
  final WorkoutsRepository repository;
  final String routineId;
  final String routineName;
  final bool embedded;
  @override
  State<GuidedSessionScreen> createState() => _GuidedSessionScreenState();
}

class _GuidedSessionScreenState extends State<GuidedSessionScreen> {
  List<Map<String, Object?>> _exercises = const [];
  final Map<String, Set<int>> _sets = {};
  final Map<String, int> _seconds = {};
  final Set<String> _finishedTimers = {};
  String? _activeTimerKey;
  DateTime? _runStart;
  DateTime? _workoutStartedAt;
  DateTime? _workoutSegmentStart;
  int _workoutElapsedBeforeSegment = 0;
  Timer? _ticker;
  bool _saving = false;
  bool _logged = false;
  @override
  void initState() {
    super.initState();
    _load();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && _activeTimerKey != null) setState(() {});
    });
  }

  @override
  void dispose() {
    if (!_logged) {
      if (_activeTimerKey != null) {
        _seconds[_activeTimerKey!] = _elapsed(_activeTimerKey!);
        _activeTimerKey = null;
        _runStart = null;
      }
      if (_workoutSegmentStart != null) {
        _workoutElapsedBeforeSegment = _overallSeconds;
        _workoutSegmentStart = null;
        unawaited(_persistDraft().catchError((_) {}));
      }
    }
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
    final draft = await widget.database
        .customSelect(
          'SELECT started_at,session_json FROM workout_session_drafts WHERE routine_id=?',
          variables: [Variable<String>(widget.routineId)],
        )
        .getSingleOrNull();
    if (mounted) {
      setState(() {
        _exercises = rows
            .map((r) => Map<String, Object?>.from(r.data))
            .toList();
        if (draft != null) {
          try {
            final data = jsonDecode(draft.read<String>('session_json')) as Map;
            final savedSets = data['sets'] as Map? ?? const {};
            for (final entry in savedSets.entries) {
              _sets[entry.key.toString()] = (entry.value as List)
                  .whereType<int>()
                  .toSet();
            }
            final savedSeconds = data['seconds'] as Map? ?? const {};
            for (final entry in savedSeconds.entries) {
              if (entry.value is int) {
                _seconds[entry.key.toString()] = entry.value as int;
              }
            }
            _workoutStartedAt = DateTime.fromMillisecondsSinceEpoch(
              draft.read<int>('started_at'),
            );
            _workoutElapsedBeforeSegment = data['overallSeconds'] as int? ?? 0;
            _workoutSegmentStart = DateTime.now();
          } catch (_) {}
        }
      });
    }
  }

  Future<void> _persistDraft() async {
    final startedAt = _workoutStartedAt;
    if (startedAt == null || _logged) return;
    final sessionJson = jsonEncode({
      'sets': _sets.map((id, values) => MapEntry(id, values.toList())),
      'seconds': _seconds,
      'overallSeconds': _overallSeconds,
    });
    await widget.database.customStatement(
      'INSERT OR REPLACE INTO workout_session_drafts(routine_id,started_at,updated_at,session_json) VALUES(?,?,?,?)',
      [
        widget.routineId,
        startedAt.millisecondsSinceEpoch,
        DateTime.now().millisecondsSinceEpoch,
        sessionJson,
      ],
    );
  }

  String _timerKey(Map<String, Object?> exercise, int set) =>
      '${exercise['id']}:$set';
  int _elapsed(String key) =>
      (_seconds[key] ?? 0) +
      (_activeTimerKey == key && _runStart != null
          ? DateTime.now().difference(_runStart!).inSeconds
          : 0);
  void _toggleTimer(Map<String, Object?> exercise, int set) {
    final key = _timerKey(exercise, set);
    if (_finishedTimers.contains(key) || _logged) return;
    setState(() {
      if (_activeTimerKey == key) {
        _seconds[key] = _elapsed(key);
        _activeTimerKey = null;
        _runStart = null;
      } else {
        if (_activeTimerKey != null) {
          _seconds[_activeTimerKey!] = _elapsed(_activeTimerKey!);
        }
        _workoutStartedAt ??= DateTime.now();
        _workoutSegmentStart ??= DateTime.now();
        _activeTimerKey = key;
        _runStart = DateTime.now();
      }
    });
    unawaited(_persistDraft());
  }

  void _finishTimer(Map<String, Object?> exercise, int set) {
    final key = _timerKey(exercise, set);
    setState(() {
      if (_activeTimerKey == key) _seconds[key] = _elapsed(key);
      if (_activeTimerKey == key) {
        _activeTimerKey = null;
        _runStart = null;
      }
      _finishedTimers.add(key);
    });
    unawaited(_persistDraft());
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
      (_activeTimerKey == null
          ? 0
          : _elapsed(_activeTimerKey!) - (_seconds[_activeTimerKey] ?? 0));
  int get _overallSeconds {
    final activeSegment = _workoutSegmentStart == null
        ? 0
        : DateTime.now().difference(_workoutSegmentStart!).inSeconds;
    final sessionSeconds = _workoutElapsedBeforeSegment + activeSegment;
    return sessionSeconds > _totalSeconds ? sessionSeconds : _totalSeconds;
  }

  bool get _allSetsComplete =>
      _exercises.isNotEmpty &&
      _exercises.every(
        (exercise) =>
            (_sets[exercise['id']]?.length ?? 0) ==
            (exercise['set_count']! as int),
      );

  void _setCompleted(Map<String, Object?> exercise, int set, bool complete) {
    if (_logged) return;
    setState(() {
      final setIndexes = _sets.putIfAbsent(
        exercise['id']! as String,
        () => <int>{},
      );
      if (complete) {
        setIndexes.add(set);
        _workoutStartedAt ??= DateTime.now();
        _workoutSegmentStart ??= DateTime.now();
      } else {
        setIndexes.remove(set);
      }
    });
    unawaited(_persistDraft());
    if (_allSetsComplete) _logWorkout();
  }

  Future<void> _logWorkout() async {
    if (_saving || _logged || !_allSetsComplete) return;
    setState(() => _saving = true);
    if (_activeTimerKey != null) {
      _seconds[_activeTimerKey!] = _elapsed(_activeTimerKey!);
      _activeTimerKey = null;
      _runStart = null;
    }
    final notes = jsonEncode({
      'guided': true,
      'sets': _sets.map((id, value) => MapEntry(id, value.toList())),
      'exerciseSeconds': _seconds,
      'totalReps': _reps,
      'overallSeconds': _overallSeconds,
      'exerciseNames': _exercises.map((exercise) => exercise['name']).toList(),
    });
    try {
      await widget.repository.addWorkout(
        name: widget.routineName,
        activityType: 'Strength',
        workoutDate: DateTime.now(),
        durationMinutes: (_overallSeconds / 60).ceil().clamp(1, 1440),
        notes: notes,
      );
      await widget.database.customStatement(
        'DELETE FROM workout_session_drafts WHERE routine_id=?',
        [widget.routineId],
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
    final sessionContent = <Widget>[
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
                          style: Theme.of(context).textTheme.titleMedium,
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
                  for (var set = 0; set < setCount; set++)
                    _ExerciseSetRow(
                      number: set + 1,
                      completed: completed.contains(set),
                      elapsed: _elapsed(_timerKey(exercise, set)),
                      timerStarted: _seconds.containsKey(
                        _timerKey(exercise, set),
                      ),
                      active: _activeTimerKey == _timerKey(exercise, set),
                      timerFinished: _finishedTimers.contains(
                        _timerKey(exercise, set),
                      ),
                      locked: _logged,
                      onCompleteChanged: (value) =>
                          _setCompleted(exercise, set, value),
                      onTimerPressed: () => _toggleTimer(exercise, set),
                      onTimerFinish: () => _finishTimer(exercise, set),
                    ),
                ],
              ),
            );
          },
        ),
        const SizedBox(height: 8),
      ],
      const SizedBox(height: 8),
      Text('Workout summary', style: Theme.of(context).textTheme.titleMedium),
      Text(
        '$_setCount sets completed · $_reps repetitions · ${_overallSeconds ~/ 60} min elapsed',
      ),
      const SizedBox(height: 10),
      Text(
        _logged
            ? 'Workout saved for today.'
            : _saving
            ? 'Saving workout…'
            : 'Confirm each set as you complete it. The workout saves automatically when all sets are complete.',
        style: Theme.of(context).textTheme.bodySmall,
      ),
    ];
    if (widget.embedded) {
      if (exercises.isEmpty) return const LinearProgressIndicator();
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: sessionContent,
      );
    }
    return Scaffold(
      appBar: AppBar(title: Text(widget.routineName)),
      body: exercises.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(18),
              children: sessionContent,
            ),
    );
  }
}

class _ExerciseSetRow extends StatelessWidget {
  const _ExerciseSetRow({
    required this.number,
    required this.completed,
    required this.elapsed,
    required this.timerStarted,
    required this.active,
    required this.timerFinished,
    required this.locked,
    required this.onCompleteChanged,
    required this.onTimerPressed,
    required this.onTimerFinish,
  });

  final int number;
  final bool completed;
  final int elapsed;
  final bool timerStarted;
  final bool active;
  final bool timerFinished;
  final bool locked;
  final ValueChanged<bool> onCompleteChanged;
  final VoidCallback onTimerPressed;
  final VoidCallback onTimerFinish;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 5),
    child: Material(
      color: Theme.of(context).colorScheme.surfaceContainerLow,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        child: Row(
          children: [
            Checkbox(
              value: completed,
              onChanged: locked
                  ? null
                  : (value) => onCompleteChanged(value ?? false),
            ),
            Expanded(
              child: Text(
                'Set $number · ${elapsed ~/ 60}:${(elapsed % 60).toString().padLeft(2, '0')}',
              ),
            ),
            IconButton(
              tooltip: active
                  ? 'Pause set timer'
                  : timerFinished
                  ? 'Timer finished'
                  : timerStarted
                  ? 'Resume set timer'
                  : 'Start set timer',
              onPressed: locked || timerFinished ? null : onTimerPressed,
              icon: Icon(
                active
                    ? Icons.pause_rounded
                    : timerFinished
                    ? Icons.timer_off_rounded
                    : Icons.play_arrow_rounded,
              ),
            ),
            if (!timerFinished && timerStarted && !active)
              IconButton(
                tooltip: 'Finish set timer',
                onPressed: locked ? null : onTimerFinish,
                icon: const Icon(Icons.stop_circle_outlined),
              ),
          ],
        ),
      ),
    ),
  );
}
