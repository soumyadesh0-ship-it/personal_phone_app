import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/database/app_database.dart';
import '../../core/database/entries_repository.dart';
import '../../core/database/planner_repository.dart';
import '../../core/database/workouts_repository.dart';
import '../../core/theme/app_palette.dart';
import '../../core/widgets/mood_character.dart';
import '../../core/widgets/playful_widgets.dart';
import '../calendar/activity_calendar_screen.dart';
import '../expenses/expenses_screen.dart';
import '../wellbeing/activities_screen.dart';
import '../wellbeing/mood_tracker.dart';
import '../wellbeing/today_screen_time.dart';
import '../workout/exercise_plan_service.dart';
import '../workout/workout_stats_service.dart';

/// Main personal dashboard showing screen time, refocus tiles, Redirect button,
/// deadlines, three priorities, today's exercise blocks, and a shortcut to Journal.
class TodayScreen extends StatelessWidget {
  const TodayScreen({
    super.key,
    required this.entriesRepository,
    required this.database,
    required this.workoutsRepository,
    required this.onNavigateTab,
    this.exercisePlanLoader,
  });

  final EntriesRepository entriesRepository;
  final AppDatabase database;
  final WorkoutsRepository workoutsRepository;
  final ValueChanged<int> onNavigateTab;
  final Future<ExerciseWeekPlan> Function()? exercisePlanLoader;

  static final DateFormat _dateFormat = DateFormat('EEEE, d MMM yyyy');

  String _greeting(DateTime now) {
    final hour = now.hour;
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

  bool _isSameDay(DateTime a, DateTime b) {
    final la = a.toLocal();
    final lb = b.toLocal();
    return la.year == lb.year && la.month == lb.month && la.day == lb.day;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = AppColors.of(context);
    final brightness = theme.brightness;
    final now = DateTime.now();

    return StreamBuilder<List<EntryItem>>(
      stream: entriesRepository.watchAllEntries(),
      builder: (context, entrySnapshot) {
        return StreamBuilder<List<WorkoutItem>>(
          stream: workoutsRepository.watchAllWorkouts(),
          builder: (context, workoutSnapshot) {
            final entries = entrySnapshot.data ?? const <EntryItem>[];
            final workouts = workoutSnapshot.data ?? const <WorkoutItem>[];
            final entriesToday = entries
                .where((e) => _isSameDay(e.createdAt, now))
                .toList();
            final workoutStats = WorkoutStats.compute(workouts, now: now);

            return ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
              children: [
                // Greeting Hero Card
                Container(
                  decoration: BoxDecoration(
                    color: AppPalette.softTint(AppPalette.yellow, brightness),
                    borderRadius: BorderRadius.circular(28),
                    border: Border.all(
                      color: AppPalette.yellow.withValues(alpha: 0.6),
                      width: 1.3,
                    ),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Stack(
                    children: [
                      const Positioned(
                        right: -10,
                        bottom: -14,
                        child: PeekingFace(
                          width: 112,
                          height: 78,
                          inkColor: AppPalette.charcoal,
                        ),
                      ),
                      const Positioned(
                        right: 102,
                        top: 14,
                        child: SparkleDoodle(
                          size: 18,
                          color: AppPalette.charcoal,
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 20, 96, 20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _dateFormat.format(now),
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: brightness == Brightness.light
                                    ? AppPalette.charcoal.withValues(
                                        alpha: 0.72,
                                      )
                                    : palette.inkMuted,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              '${_greeting(now)}!',
                              style: theme.textTheme.headlineMedium?.copyWith(
                                color: brightness == Brightness.light
                                    ? AppPalette.charcoal
                                    : palette.ink,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              entriesToday.isEmpty &&
                                      workoutStats.todaySessions == 0
                                  ? 'Ready whenever you want to capture a thought or log a session.'
                                  : '${entriesToday.length} ${entriesToday.length == 1 ? 'capture' : 'captures'} · ${workoutStats.todayMinutes} min workout today',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: brightness == Brightness.light
                                    ? AppPalette.charcoal.withValues(alpha: 0.8)
                                    : palette.inkMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Today's real overview cards (2-column)
                Row(
                  children: [
                    Expanded(
                      child: _MetricTile(
                        title: 'Captures today',
                        value: '${entriesToday.length}',
                        subtitle: '${entries.length} total saved',
                        accent: AppPalette.skyBlue,
                        character: CharacterKind.curiousArch,
                        onTap: () => onNavigateTab(1),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _MetricTile(
                        title: 'Workout today',
                        value: '${workoutStats.todayMinutes}m',
                        subtitle:
                            '${workoutStats.todaySessions} ${workoutStats.todaySessions == 1 ? 'session' : 'sessions'}',
                        accent: AppPalette.coral,
                        character: CharacterKind.focusedTriangle,
                        onTap: () => onNavigateTab(4),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Secondary real overview strip
                PlayfulCard(
                  onTap: () => onNavigateTab(3),
                  color: AppPalette.softTint(AppPalette.lime, brightness),
                  borderColor: AppPalette.lime.withValues(alpha: 0.55),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 14,
                  ),
                  child: Row(
                    children: [
                      const MoodCharacter(
                        kind: CharacterKind.happyCircle,
                        size: 38,
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'This week',
                              style: theme.textTheme.titleSmall,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${workoutStats.weeklySessions} ${workoutStats.weeklySessions == 1 ? 'workout' : 'workouts'} · ${workoutStats.weeklyMinutes} min logged',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: palette.inkMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        Icons.arrow_forward_ios_rounded,
                        size: 16,
                        color: palette.ink,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                _TodayExerciseBlocksSection(
                  loader: exercisePlanLoader ?? ExercisePlanService.load,
                  onOpenWorkout: () => onNavigateTab(4),
                ),
                const SizedBox(height: 16),
                _TodayDeadlinesAndPriorities(
                  database: database,
                  onOpenPlan: () => onNavigateTab(2),
                ),
                const SizedBox(height: 16),
                _RedirectButton(),
                const SizedBox(height: 12),
                PlayfulCard(
                  onTap: () => onNavigateTab(1),
                  color: AppPalette.softTint(AppPalette.lavender, brightness),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.book_outlined),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Open Journal (text, voice & photo)',
                          style: theme.textTheme.titleSmall,
                        ),
                      ),
                      const Icon(Icons.chevron_right_rounded),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                TodayScreenTime(
                  database: database,
                  entries: entries,
                  entriesRepository: entriesRepository,
                ),
                const SizedBox(height: 16),
                ExpenseSummaryCard(database: database),
                const SizedBox(height: 16),
                Text('Your Space', style: theme.textTheme.titleMedium),
                const SizedBox(height: 8),
                MoodTracker(database: database),
                const SizedBox(height: 12),
                PlayfulCard(
                  onTap: () => Navigator.of(context).push(
                    PlayfulPageRoute<void>(
                      builder: (_) => ActivityCalendarScreen(
                        database: database,
                        entriesRepository: entriesRepository,
                        workoutsRepository: workoutsRepository,
                      ),
                    ),
                  ),
                  color: AppPalette.softTint(AppPalette.skyBlue, brightness),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 15,
                    vertical: 12,
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.calendar_month_rounded),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Activity calendar',
                          style: theme.textTheme.titleSmall,
                        ),
                      ),
                      const Icon(Icons.chevron_right_rounded),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                SavedActivitySuggestions(database: database),
                const SizedBox(height: 18),
              ],
            );
          },
        );
      },
    );
  }
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({
    required this.title,
    required this.value,
    required this.subtitle,
    required this.accent,
    required this.character,
    required this.onTap,
  });

  final String title;
  final String value;
  final String subtitle;
  final Color accent;
  final CharacterKind character;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = AppColors.of(context);

    return PlayfulCard(
      onTap: onTap,
      color: AppPalette.softTint(accent, theme.brightness),
      borderColor: accent.withValues(alpha: 0.55),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: palette.ink,
                  ),
                ),
              ),
              MoodCharacter(kind: character, size: 28, color: accent),
            ],
          ),
          const SizedBox(height: 12),
          Text(value, style: theme.textTheme.displaySmall),
          const SizedBox(height: 2),
          Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall?.copyWith(color: palette.inkMuted),
          ),
        ],
      ),
    );
  }
}

class _TodayExerciseBlocksSection extends StatelessWidget {
  const _TodayExerciseBlocksSection({
    required this.loader,
    required this.onOpenWorkout,
  });

  final Future<ExerciseWeekPlan> Function() loader;
  final VoidCallback onOpenWorkout;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<ExerciseWeekPlan>(
      future: loader(),
      builder: (context, snapshot) {
        final plan = snapshot.data;
        if (plan == null) return const SizedBox.shrink();
        final todayPlan = plan.forDate(DateTime.now());
        final theme = Theme.of(context);

        return PlayfulCard(
          onTap: onOpenWorkout,
          color: AppPalette.softTint(AppPalette.coral, theme.brightness),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      "Today's exercise: ${todayPlan.title}",
                      style: theme.textTheme.titleSmall,
                    ),
                  ),
                  Text(
                    todayPlan.isRestDay ? 'Rest' : '${todayPlan.totalMinutes} min',
                    style: theme.textTheme.labelMedium,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              for (final block in todayPlan.blocks)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(block.title, style: theme.textTheme.bodySmall),
                      ),
                      Text(
                        block.minutes > 0 ? '${block.minutes} min' : 'optional',
                        style: theme.textTheme.labelSmall,
                      ),
                    ],
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _TodayDeadlinesAndPriorities extends StatelessWidget {
  const _TodayDeadlinesAndPriorities({
    required this.database,
    required this.onOpenPlan,
  });

  final AppDatabase database;
  final VoidCallback onOpenPlan;

  @override
  Widget build(BuildContext context) {
    final repo = PlannerRepository(database);
    return FutureBuilder<List<PlannerTask>>(
      future: repo.getTasks(),
      builder: (context, snap) {
        final all = (snap.data ?? const <PlannerTask>[])
            .where((t) => t.status != 'done')
            .toList();
        final priorities = all.take(3).toList();
        final now = DateTime.now();
        final next7 = now.add(const Duration(days: 7));
        final deadlines = all.where((t) {
          if (t.dueDate == null) return false;
          final d = t.dueDate!.toLocal();
          return !d.isBefore(DateTime(now.year, now.month, now.day)) &&
              !d.isAfter(next7);
        }).toList();
        final theme = Theme.of(context);

        return PlayfulCard(
          onTap: onOpenPlan,
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Three priorities', style: theme.textTheme.titleSmall),
              const SizedBox(height: 6),
              if (priorities.isEmpty)
                Text(
                  'No open tasks yet. Add deadlines in Plan.',
                  style: theme.textTheme.bodySmall,
                )
              else
                for (final p in priorities)
                  Text('• ${p.title} (${p.track})', style: theme.textTheme.bodySmall),
              const SizedBox(height: 10),
              Text(
                'Deadlines (next 7 days): ${deadlines.length}',
                style: theme.textTheme.labelMedium,
              ),
            ],
          ),
        );
      },
    );
  }
}

class _RedirectButton extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return PillActionButton(
      label: 'Redirect',
      icon: Icons.autorenew_rounded,
      backgroundColor: AppPalette.yellow,
      foregroundColor: AppPalette.charcoal,
      badgeColor: AppPalette.charcoal,
      badgeIconColor: AppPalette.yellow,
      onPressed: () {
        showDialog<void>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Redirect your attention'),
            content: const Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Pick one step away from scrolling:'),
                SizedBox(height: 10),
                Text('• 25-minute drawing sprint'),
                SizedBox(height: 6),
                Text('• 25-minute hardware bench time'),
                SizedBox(height: 6),
                Text('• One Apna Sigma module'),
              ],
            ),
            actions: [
              FilledButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: const Text('Got it'),
              ),
            ],
          ),
        );
      },
    );
  }
}
