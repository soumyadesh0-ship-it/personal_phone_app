import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/database/entries_repository.dart';
import '../../core/database/app_database.dart';
import '../../core/database/workouts_repository.dart';
import '../../core/theme/app_palette.dart';
import '../../core/widgets/mood_character.dart';
import '../../core/widgets/playful_widgets.dart';
import '../workout/workout_stats_service.dart';
import '../wellbeing/mood_tracker.dart';
import '../wellbeing/today_screen_time.dart';
import '../wellbeing/activities_screen.dart';
import '../expenses/expenses_screen.dart';
import '../calendar/activity_calendar_screen.dart';

/// Main personal dashboard displaying real daily activity from entries and
/// workouts, quick shortcuts, and recent captures.
class TodayScreen extends StatelessWidget {
  const TodayScreen({
    super.key,
    required this.entriesRepository,
    required this.database,
    required this.workoutsRepository,
    required this.onNavigateTab,
  });

  final EntriesRepository entriesRepository;
  final AppDatabase database;
  final WorkoutsRepository workoutsRepository;
  final ValueChanged<int> onNavigateTab;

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
                        onTap: () => onNavigateTab(2),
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
