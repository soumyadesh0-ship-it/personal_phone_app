import 'dart:convert';

import 'package:drift/drift.dart' show Variable;
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/database/app_database.dart';

import '../../core/database/workouts_repository.dart';
import '../../core/theme/app_palette.dart';
import '../../core/widgets/mood_character.dart';
import '../../core/widgets/playful_widgets.dart';
import 'workout_detail_screen.dart';
import 'workout_form_screen.dart';
import 'workout_stats_service.dart';
import 'guided_workout_screen.dart';
import 'weekly_exercise_plan_card.dart';

enum _WorkoutSort { newest, oldest, longest }

/// Functional Workout tab with dashboard, session recording, history, filters,
/// sorting, and real statistics computed from the encrypted database.
class WorkoutScreen extends StatefulWidget {
  const WorkoutScreen({
    super.key,
    required this.database,
    required this.repository,
  });

  final AppDatabase database;
  final WorkoutsRepository repository;

  @override
  State<WorkoutScreen> createState() => _WorkoutScreenState();
}

class _WorkoutScreenState extends State<WorkoutScreen> {
  String? _activityFilter;
  _WorkoutSort _sort = _WorkoutSort.newest;

  static final DateFormat _dateFormat = DateFormat('d MMM yyyy');

  Future<void> _openCreateForm() async {
    final created = await Navigator.of(context).push<WorkoutItem>(
      PlayfulPageRoute<WorkoutItem>(
        builder: (_) => WorkoutFormScreen(repository: widget.repository),
      ),
    );
    if (created != null && mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Saved "${created.name}".')));
    }
  }

  List<WorkoutItem> _applyFilterAndSort(List<WorkoutItem> all) {
    final list = _activityFilter == null
        ? List<WorkoutItem>.of(all)
        : all.where((w) => w.activityType == _activityFilter).toList();

    switch (_sort) {
      case _WorkoutSort.newest:
        list.sort((a, b) => b.workoutDate.compareTo(a.workoutDate));
      case _WorkoutSort.oldest:
        list.sort((a, b) => a.workoutDate.compareTo(b.workoutDate));
      case _WorkoutSort.longest:
        list.sort((a, b) => b.durationMinutes.compareTo(a.durationMinutes));
    }
    return list;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = AppColors.of(context);

    return StreamBuilder<List<WorkoutItem>>(
      stream: widget.repository.watchAllWorkouts(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: PlayfulCard(
                color: AppPalette.softTint(AppPalette.coral, theme.brightness),
                borderColor: AppPalette.coral,
                child: Text(
                  'Could not load workouts: ${snapshot.error}',
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          );
        }

        if (!snapshot.hasData) {
          return Center(
            child: CircularProgressIndicator(color: theme.colorScheme.primary),
          );
        }

        final allWorkouts = snapshot.data!;
        final stats = WorkoutStats.compute(allWorkouts);
        final history = _applyFilterAndSort(allWorkouts);

        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          children: [
            // Today's workout hero banner
            Container(
              decoration: BoxDecoration(
                color: AppPalette.coral,
                borderRadius: BorderRadius.circular(26),
                border: Border.all(
                  color: AppPalette.charcoal.withValues(alpha: 0.16),
                  width: 1.2,
                ),
              ),
              clipBehavior: Clip.antiAlias,
              child: Stack(
                children: [
                  const Positioned(
                    right: -8,
                    bottom: -12,
                    child: PeekingFace(
                      width: 108,
                      height: 76,
                      inkColor: AppPalette.charcoal,
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 18, 100, 18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'TODAY\'S WORKOUT',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.6,
                            color: AppPalette.charcoal,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          stats.todaySessions == 0
                              ? 'No workout logged today yet.'
                              : '${stats.todayMinutes} min logged',
                          style: theme.textTheme.headlineSmall?.copyWith(
                            color: AppPalette.charcoal,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          stats.todaySessions == 0
                              ? 'Complete a routine below to record today’s workout.'
                              : '${stats.todaySessions} ${stats.todaySessions == 1 ? 'session' : 'sessions'} completed today',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: AppPalette.charcoal.withValues(alpha: 0.8),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            const SizedBox(height: 14),
            if (stats.todaySessions > 0)
              _TodayWorkoutDetails(workouts: allWorkouts),
            _WorkoutStatTile(
              label: "This Week's Analysis",
              value: '${stats.weeklySessions} workouts',
              subtitle: '${stats.weeklyMinutes} minutes completed',
              accent: AppPalette.lime,
            ),
            const SizedBox(height: 8),
            _WorkoutStatTile(
              label: 'All-Time Analysis',
              value: '${stats.totalSessions} workouts',
              subtitle: '${stats.totalMinutes} minutes completed',
              accent: AppPalette.yellow,
            ),
            const SizedBox(height: 18),
            WeeklyExercisePlanCard(database: widget.database),
            const SizedBox(height: 18),
            _GuidedRoutineDashboard(
              database: widget.database,
              repository: widget.repository,
            ),
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: _openCreateForm,
                icon: const Icon(Icons.edit_note_rounded),
                label: const Text('Add a manual workout record'),
              ),
            ),
            const SizedBox(height: 18),

            if (allWorkouts.isEmpty)
              PlayfulCard(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 28,
                ),
                child: Column(
                  children: [
                    const MoodCharacter(
                      kind: CharacterKind.focusedTriangle,
                      size: 64,
                      color: AppPalette.coral,
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'No workouts logged yet',
                      style: theme.textTheme.titleMedium,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Tap "Log a workout" above to track your first session locally.',
                      style: theme.textTheme.bodySmall,
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              )
            else ...[
              // Monthly trend bar chart
              _MonthlyTrendCard(trends: stats.monthlyTrends),
              const SizedBox(height: 16),

              // Activity breakdown
              PlayfulCard(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Activity breakdown',
                      style: theme.textTheme.titleMedium,
                    ),
                    const SizedBox(height: 12),
                    for (final item in stats.breakdown) ...[
                      Row(
                        children: [
                          Container(
                            width: 10,
                            height: 10,
                            decoration: BoxDecoration(
                              color: AppPalette.colorForWorkoutType(
                                item.activityType,
                              ),
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              item.activityType,
                              style: theme.textTheme.bodyMedium,
                            ),
                          ),
                          Text(
                            '${item.sessions} · ${item.totalMinutes}m',
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: palette.inkMuted,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 22),

              // History header + sort dropdown
              Row(
                children: [
                  Expanded(
                    child: Text('History', style: theme.textTheme.titleMedium),
                  ),
                  PopupMenuButton<_WorkoutSort>(
                    initialValue: _sort,
                    onSelected: (value) => setState(() => _sort = value),
                    itemBuilder: (_) => const [
                      PopupMenuItem(
                        value: _WorkoutSort.newest,
                        child: Text('Newest first'),
                      ),
                      PopupMenuItem(
                        value: _WorkoutSort.oldest,
                        child: Text('Oldest first'),
                      ),
                      PopupMenuItem(
                        value: _WorkoutSort.longest,
                        child: Text('Longest first'),
                      ),
                    ],
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: ShapeDecoration(
                        color: palette.card,
                        shape: StadiumBorder(
                          side: BorderSide(color: palette.border),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.sort_rounded,
                            size: 16,
                            color: palette.ink,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            switch (_sort) {
                              _WorkoutSort.newest => 'Newest',
                              _WorkoutSort.oldest => 'Oldest',
                              _WorkoutSort.longest => 'Longest',
                            },
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: palette.ink,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              // Activity filter pills
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _TypeFilterPill(
                      label: 'All',
                      selected: _activityFilter == null,
                      accent: AppPalette.charcoal,
                      onTap: () => setState(() => _activityFilter = null),
                    ),
                    for (final type in kWorkoutActivityTypes) ...[
                      const SizedBox(width: 8),
                      _TypeFilterPill(
                        label: type,
                        selected: _activityFilter == type,
                        accent: AppPalette.colorForWorkoutType(type),
                        onTap: () {
                          setState(() {
                            _activityFilter = _activityFilter == type
                                ? null
                                : type;
                          });
                        },
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 12),

              if (history.isEmpty)
                PlayfulCard(
                  padding: const EdgeInsets.all(20),
                  child: Text(
                    'No workouts match this activity filter.',
                    style: theme.textTheme.bodySmall,
                    textAlign: TextAlign.center,
                  ),
                )
              else
                for (final workout in history) ...[
                  _WorkoutHistoryCard(
                    workout: workout,
                    formattedDate: _dateFormat.format(
                      workout.workoutDate.toLocal(),
                    ),
                    onTap: () {
                      Navigator.of(context).push(
                        PlayfulPageRoute<void>(
                          builder: (_) => WorkoutDetailScreen(
                            workout: workout,
                            repository: widget.repository,
                          ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 10),
                ],
            ],
          ],
        );
      },
    );
  }
}

class _WorkoutStatTile extends StatelessWidget {
  const _WorkoutStatTile({
    required this.label,
    required this.value,
    required this.subtitle,
    required this.accent,
  });

  final String label;
  final String value;
  final String subtitle;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return PlayfulCard(
      color: AppPalette.softTint(accent, theme.brightness),
      borderColor: accent.withValues(alpha: 0.55),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: theme.textTheme.labelMedium?.copyWith(
              color: AppColors.of(context).ink,
            ),
          ),
          const SizedBox(height: 6),
          Text(value, style: theme.textTheme.displaySmall),
          Text(subtitle, style: theme.textTheme.bodySmall),
        ],
      ),
    );
  }
}

class _TodayWorkoutDetails extends StatelessWidget {
  const _TodayWorkoutDetails({required this.workouts});
  final List<WorkoutItem> workouts;

  @override
  Widget build(BuildContext context) {
    final today = DateTime.now();
    final sessions = workouts.where((workout) {
      final date = workout.workoutDate.toLocal();
      return date.year == today.year &&
          date.month == today.month &&
          date.day == today.day;
    }).toList();
    final guided = sessions.where((workout) {
      try {
        return jsonDecode(workout.notes) is Map &&
            (jsonDecode(workout.notes) as Map)['guided'] == true;
      } catch (_) {
        return false;
      }
    }).toList();
    final latest = guided.isEmpty ? null : guided.first;
    Map<String, Object?> data = const {};
    if (latest != null) {
      try {
        data = Map<String, Object?>.from(jsonDecode(latest.notes) as Map);
      } catch (_) {}
    }
    final sets = data['sets'] is Map ? data['sets'] as Map : const {};
    final completedSets = sets.values.fold<int>(
      0,
      (total, value) => total + (value is List ? value.length : 0),
    );
    final exerciseNames =
        (data['exerciseNames'] as List?)?.whereType<String>().toList() ??
        const <String>[];
    final completedExercises = exerciseNames.isEmpty
        ? sets.values.where((value) => value is List && value.isNotEmpty).length
        : exerciseNames.length;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: PlayfulCard(
        color: AppPalette.softTint(
          AppPalette.coral,
          Theme.of(context).brightness,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "Today's completion",
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: 5),
            Text(
              '$completedExercises exercises · $completedSets sets completed',
            ),
            if (latest != null)
              Text(
                '${latest.durationMinutes} min · ${data['totalReps'] ?? 0} reps',
              ),
          ],
        ),
      ),
    );
  }
}

class _GuidedRoutineDashboard extends StatefulWidget {
  const _GuidedRoutineDashboard({
    required this.database,
    required this.repository,
  });
  final AppDatabase database;
  final WorkoutsRepository repository;
  @override
  State<_GuidedRoutineDashboard> createState() =>
      _GuidedRoutineDashboardState();
}

class _GuidedRoutineDashboardState extends State<_GuidedRoutineDashboard> {
  late Future<List<Map<String, Object?>>> _routines;
  String? _selectedId;
  @override
  void initState() {
    super.initState();
    _routines = _load();
  }

  Future<List<Map<String, Object?>>> _load() async {
    final rows = await widget.database
        .customSelect(
          'SELECT id,name FROM workout_routines ORDER BY created_at',
        )
        .get();
    final result = rows
        .map((row) => Map<String, Object?>.from(row.data))
        .toList();
    if (result.isNotEmpty && !result.any((item) => item['id'] == _selectedId)) {
      _selectedId = result.first['id']! as String;
    }
    return result;
  }

  Future<void> _manage() async {
    await Navigator.of(context).push(
      PlayfulPageRoute<void>(
        builder: (_) => GuidedWorkoutsScreen(
          database: widget.database,
          workoutsRepository: widget.repository,
        ),
      ),
    );
    if (mounted) setState(() => _routines = _load());
  }

  @override
  Widget build(BuildContext context) =>
      FutureBuilder<List<Map<String, Object?>>>(
        future: _routines,
        builder: (context, snapshot) {
          final routines = snapshot.data ?? const <Map<String, Object?>>[];
          final selected = routines
              .where((item) => item['id'] == _selectedId)
              .firstOrNull;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Guided Workout Routine',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  IconButton(
                    onPressed: _manage,
                    tooltip: 'Edit routines and exercises',
                    icon: const Icon(Icons.tune_rounded),
                  ),
                ],
              ),
              if (snapshot.connectionState != ConnectionState.done)
                const LinearProgressIndicator()
              else if (selected == null)
                PlayfulCard(
                  child: TextButton.icon(
                    onPressed: _manage,
                    icon: const Icon(Icons.add_rounded),
                    label: const Text('Create a workout routine'),
                  ),
                )
              else
                _RoutineChecklistPreview(
                  key: ValueKey(selected['id']),
                  routine: selected,
                  database: widget.database,
                  repository: widget.repository,
                  routines: routines,
                  onSelect: (id) => setState(() => _selectedId = id),
                ),
            ],
          );
        },
      );
}

class _RoutineChecklistPreview extends StatefulWidget {
  const _RoutineChecklistPreview({
    super.key,
    required this.routine,
    required this.database,
    required this.repository,
    required this.routines,
    required this.onSelect,
  });
  final Map<String, Object?> routine;
  final AppDatabase database;
  final WorkoutsRepository repository;
  final List<Map<String, Object?>> routines;
  final ValueChanged<String> onSelect;
  @override
  State<_RoutineChecklistPreview> createState() =>
      _RoutineChecklistPreviewState();
}

class _RoutineChecklistPreviewState extends State<_RoutineChecklistPreview> {
  late Future<List<Map<String, Object?>>> _exercises;
  @override
  void initState() {
    super.initState();
    _exercises = _load();
  }

  Future<List<Map<String, Object?>>> _load() async {
    final rows = await widget.database
        .customSelect(
          'SELECT * FROM routine_exercises WHERE routine_id=? ORDER BY position',
          variables: [Variable<String>(widget.routine['id']! as String)],
        )
        .get();
    return rows.map((row) => Map<String, Object?>.from(row.data)).toList();
  }

  @override
  Widget build(
    BuildContext context,
  ) => FutureBuilder<List<Map<String, Object?>>>(
    future: _exercises,
    builder: (context, snapshot) {
      final exercises = snapshot.data ?? const <Map<String, Object?>>[];
      return PlayfulCard(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (widget.routines.length > 1)
              DropdownButton<String>(
                isExpanded: true,
                value: widget.routine['id']! as String,
                items: [
                  for (final routine in widget.routines)
                    DropdownMenuItem(
                      value: routine['id']! as String,
                      child: Text(routine['name']! as String),
                    ),
                ],
                onChanged: (value) {
                  if (value != null) widget.onSelect(value);
                },
              )
            else
              Text(
                widget.routine['name']! as String,
                style: Theme.of(context).textTheme.titleSmall,
              ),
            if (snapshot.connectionState != ConnectionState.done)
              const LinearProgressIndicator()
            else if (exercises.isEmpty)
              const Text('This routine has no exercises yet.')
            else
              for (final exercise in exercises)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.radio_button_unchecked_rounded,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          exercise['name']! as String,
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ),
                      Text(
                        '${exercise['set_count']} × ${exercise['reps_per_set']}',
                        style: Theme.of(context).textTheme.labelMedium,
                      ),
                    ],
                  ),
                ),
            const SizedBox(height: 12),
            if (exercises.isNotEmpty) ...[
              const SizedBox(height: 14),
              const Divider(),
              Text(
                'Set-by-set workout controls',
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(height: 6),
              GuidedSessionScreen(
                key: ValueKey('inline-${widget.routine['id']}'),
                database: widget.database,
                repository: widget.repository,
                routineId: widget.routine['id']! as String,
                routineName: widget.routine['name']! as String,
                embedded: true,
              ),
            ],
          ],
        ),
      );
    },
  );
}

class _MonthlyTrendCard extends StatelessWidget {
  const _MonthlyTrendCard({required this.trends});

  final List<MonthlyWorkoutTrend> trends;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = AppColors.of(context);
    final maxMin = trends.fold<int>(
      1,
      (prev, t) => t.totalMinutes > prev ? t.totalMinutes : prev,
    );
    final maxY = (maxMin * 1.25).ceilToDouble();

    return PlayfulCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Monthly activity trend', style: theme.textTheme.titleMedium),
          const SizedBox(height: 2),
          Text(
            'Total minutes over the last 4 months',
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 150,
            child: BarChart(
              BarChartData(
                alignment: BarChartAlignment.spaceAround,
                maxY: maxY < 10 ? 10 : maxY,
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  getDrawingHorizontalLine: (_) => FlLine(
                    color: palette.border.withValues(alpha: 0.65),
                    strokeWidth: 1,
                    dashArray: [4, 4],
                  ),
                ),
                borderData: FlBorderData(show: false),
                barTouchData: BarTouchData(
                  touchTooltipData: BarTouchTooltipData(
                    getTooltipColor: (_) => AppPalette.charcoal,
                    getTooltipItem: (group, idx, rod, rodIdx) {
                      final t = trends[idx];
                      return BarTooltipItem(
                        '${t.label}\n${t.totalMinutes} min · ${t.sessions}x',
                        const TextStyle(
                          color: AppPalette.cream,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      );
                    },
                  ),
                ),
                titlesData: FlTitlesData(
                  topTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  rightTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  leftTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (value, meta) {
                        final idx = value.toInt();
                        if (idx < 0 || idx >= trends.length) {
                          return const SizedBox.shrink();
                        }
                        return Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(
                            trends[idx].label,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: palette.inkMuted,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                barGroups: [
                  for (var i = 0; i < trends.length; i++)
                    BarChartGroupData(
                      x: i,
                      barRods: [
                        BarChartRodData(
                          toY: trends[i].totalMinutes.toDouble(),
                          width: 30,
                          color: AppPalette.skyBlue,
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(10),
                          ),
                          backDrawRodData: BackgroundBarChartRodData(
                            show: true,
                            toY: maxY < 10 ? 10 : maxY,
                            color: palette.cardSoft,
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TypeFilterPill extends StatelessWidget {
  const _TypeFilterPill({
    required this.label,
    required this.selected,
    required this.accent,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = AppColors.of(context);
    final isDarkSelected = selected && accent == AppPalette.charcoal;

    return Material(
      color: selected ? accent : palette.card,
      shape: StadiumBorder(
        side: BorderSide(
          color: selected ? AppPalette.charcoal : palette.border,
          width: 1.2,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        customBorder: const StadiumBorder(),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: selected
                  ? (isDarkSelected ? AppPalette.cream : AppPalette.charcoal)
                  : palette.ink,
            ),
          ),
        ),
      ),
    );
  }
}

class _WorkoutHistoryCard extends StatelessWidget {
  const _WorkoutHistoryCard({
    required this.workout,
    required this.formattedDate,
    required this.onTap,
  });

  final WorkoutItem workout;
  final String formattedDate;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = AppColors.of(context);
    final accent = AppPalette.colorForWorkoutType(workout.activityType);

    return PlayfulCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: accent,
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.fitness_center_rounded,
              color: AppPalette.charcoal,
              size: 20,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  workout.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleSmall,
                ),
                const SizedBox(height: 2),
                Text(
                  '${workout.activityType} · $formattedDate',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: palette.inkMuted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: ShapeDecoration(
              color: palette.cardSoft,
              shape: const StadiumBorder(),
            ),
            child: Text(
              '${workout.durationMinutes}m',
              style: theme.textTheme.labelMedium?.copyWith(color: palette.ink),
            ),
          ),
        ],
      ),
    );
  }
}
