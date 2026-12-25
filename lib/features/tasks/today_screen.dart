import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/database/entries_repository.dart';
import '../../core/database/workouts_repository.dart';
import '../../core/theme/app_palette.dart';
import '../../core/widgets/mood_character.dart';
import '../../core/widgets/playful_widgets.dart';
import '../capture/entry_detail_screen.dart';
import '../workout/workout_stats_service.dart';

/// Main personal dashboard displaying real daily activity from entries and
/// workouts, quick shortcuts, and recent captures.
class TodayScreen extends StatelessWidget {
  const TodayScreen({
    super.key,
    required this.entriesRepository,
    required this.workoutsRepository,
    required this.onNavigateTab,
    required this.onOpenSettings,
  });

  final EntriesRepository entriesRepository;
  final WorkoutsRepository workoutsRepository;
  final ValueChanged<int> onNavigateTab;
  final VoidCallback onOpenSettings;

  static final DateFormat _dateFormat = DateFormat('EEEE, d MMM yyyy');
  static final DateFormat _timeFormat = DateFormat('h:mm a');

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
            final entriesToday =
                entries.where((e) => _isSameDay(e.createdAt, now)).toList();
            final workoutStats = WorkoutStats.compute(workouts, now: now);
            final recentEntries = entries.take(3).toList(growable: false);
            final hasAnyData = entries.isNotEmpty || workouts.isNotEmpty;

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
                                    ? AppPalette.charcoal.withValues(alpha: 0.72)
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
                              entriesToday.isEmpty && workoutStats.todaySessions == 0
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

                // Quick Capture Pill Action
                PillActionButton(
                  label: 'Capture a thought',
                  icon: Icons.edit_note_rounded,
                  onPressed: () => onNavigateTab(1),
                ),
                const SizedBox(height: 18),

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
                const SizedBox(height: 22),

                // Shortcuts row
                Text('Quick shortcuts', style: theme.textTheme.titleMedium),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _ShortcutPill(
                      icon: Icons.book_outlined,
                      label: 'Journal',
                      accent: AppPalette.lavender,
                      onTap: () => onNavigateTab(2),
                    ),
                    _ShortcutPill(
                      icon: Icons.bar_chart_rounded,
                      label: 'Analysis',
                      accent: AppPalette.skyBlue,
                      onTap: () => onNavigateTab(3),
                    ),
                    _ShortcutPill(
                      icon: Icons.fitness_center_rounded,
                      label: 'Log workout',
                      accent: AppPalette.coral,
                      onTap: () => onNavigateTab(4),
                    ),
                    _ShortcutPill(
                      icon: Icons.tune_rounded,
                      label: 'Appearance',
                      accent: AppPalette.pink,
                      onTap: onOpenSettings,
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                // Recent journal entries section
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Recent entries',
                        style: theme.textTheme.titleMedium,
                      ),
                    ),
                    if (entries.isNotEmpty)
                      TextButton(
                        onPressed: () => onNavigateTab(2),
                        child: const Text('See all'),
                      ),
                  ],
                ),
                const SizedBox(height: 8),

                if (!hasAnyData)
                  PlayfulCard(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 26,
                    ),
                    child: Column(
                      children: [
                        const CharacterCluster(scale: 0.72),
                        const SizedBox(height: 12),
                        Text(
                          'Your space is ready',
                          style: theme.textTheme.titleMedium,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Save your first thought or log a workout to see real summaries here.',
                          style: theme.textTheme.bodySmall,
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  )
                else if (recentEntries.isEmpty)
                  PlayfulCard(
                    padding: const EdgeInsets.all(18),
                    child: Text(
                      'No journal entries yet. Tap "Capture a thought" above to add one.',
                      style: theme.textTheme.bodySmall,
                      textAlign: TextAlign.center,
                    ),
                  )
                else
                  for (final entry in recentEntries) ...[
                    _RecentEntryTile(
                      entry: entry,
                      timeLabel: _isSameDay(entry.createdAt, now)
                          ? 'Today · ${_timeFormat.format(entry.createdAt.toLocal())}'
                          : DateFormat('d MMM · h:mm a')
                              .format(entry.createdAt.toLocal()),
                      onTap: () {
                        Navigator.of(context).push(
                          PlayfulPageRoute<void>(
                            builder: (_) => EntryDetailScreen(
                              entry: entry,
                              repository: entriesRepository,
                            ),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 10),
                  ],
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

class _ShortcutPill extends StatelessWidget {
  const _ShortcutPill({
    required this.icon,
    required this.label,
    required this.accent,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = AppColors.of(context);
    return Material(
      color: palette.card,
      shape: StadiumBorder(
        side: BorderSide(color: palette.border, width: 1.2),
      ),
      child: InkWell(
        onTap: onTap,
        customBorder: const StadiumBorder(),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: accent,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 14, color: AppPalette.charcoal),
              ),
              const SizedBox(width: 8),
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: palette.ink,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RecentEntryTile extends StatelessWidget {
  const _RecentEntryTile({
    required this.entry,
    required this.timeLabel,
    required this.onTap,
  });

  final EntryItem entry;
  final String timeLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = AppColors.of(context);
    final primaryTag = entry.tags.isNotEmpty ? entry.tags.first : null;
    final accent = primaryTag != null
        ? AppPalette.colorForTag(primaryTag)
        : AppPalette.lavender;

    return PlayfulCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          MoodCharacter(
            kind: characterForTag(primaryTag),
            size: 36,
            color: accent,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  timeLabel,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: palette.inkMuted,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  entry.transcript,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
