import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/database/entries_repository.dart';
import '../../core/database/workouts_repository.dart';
import '../../core/theme/app_palette.dart';
import '../../core/widgets/mood_character.dart';
import '../../core/widgets/playful_widgets.dart';
import 'analysis_service.dart';

/// On-device personal insights dashboard computing every metric and chart
/// directly from real encrypted database records (zero AI, zero scores).
class AnalysisScreen extends StatefulWidget {
  const AnalysisScreen({
    super.key,
    required this.entriesRepository,
    required this.workoutsRepository,
  });

  final EntriesRepository entriesRepository;
  final WorkoutsRepository workoutsRepository;

  @override
  State<AnalysisScreen> createState() => _AnalysisScreenState();
}

class _AnalysisScreenState extends State<AnalysisScreen> {
  AnalysisPeriod _period = AnalysisPeriod.week;
  AnalysisCategory _category = AnalysisCategory.all;
  String? _tagFilter;
  DateTimeRange? _customRange;

  static final DateFormat _shortDate = DateFormat('d MMM');

  Future<void> _pickCustomRange() async {
    final now = DateTime.now();
    final initial = _customRange ??
        DateTimeRange(
          start: now.subtract(const Duration(days: 6)),
          end: now,
        );
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: now.add(const Duration(days: 1)),
      initialDateRange: initial,
    );
    if (picked != null && mounted) {
      setState(() {
        _customRange = picked;
        _period = AnalysisPeriod.custom;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = AppColors.of(context);
    final brightness = theme.brightness;

    return StreamBuilder<List<EntryItem>>(
      stream: widget.entriesRepository.watchAllEntries(),
      builder: (context, entrySnap) {
        return StreamBuilder<List<WorkoutItem>>(
          stream: widget.workoutsRepository.watchAllWorkouts(),
          builder: (context, workoutSnap) {
            if (entrySnap.hasError || workoutSnap.hasError) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: PlayfulCard(
                    color: AppPalette.softTint(AppPalette.coral, brightness),
                    borderColor: AppPalette.coral,
                    child: Text(
                      'Could not load insights: ${entrySnap.error ?? workoutSnap.error}',
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
              );
            }

            if (!entrySnap.hasData || !workoutSnap.hasData) {
              return Center(
                child: CircularProgressIndicator(
                  color: theme.colorScheme.primary,
                ),
              );
            }

            final summary = AnalysisService.compute(
              entries: entrySnap.data!,
              workouts: workoutSnap.data!,
              period: _period,
              customStart: _customRange?.start,
              customEnd: _customRange?.end,
              tagFilter: _tagFilter,
              categoryFilter: _category,
            );

            final rangeLabel = summary.periodStart == summary.periodEnd
                ? _shortDate.format(summary.periodStart)
                : '${_shortDate.format(summary.periodStart)} – ${_shortDate.format(summary.periodEnd)}';

            return ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
              children: [
                // Period selector
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _FilterChipButton(
                        label: 'Day',
                        selected: _period == AnalysisPeriod.day,
                        onTap: () => setState(() => _period = AnalysisPeriod.day),
                      ),
                      const SizedBox(width: 8),
                      _FilterChipButton(
                        label: 'Week',
                        selected: _period == AnalysisPeriod.week,
                        onTap: () => setState(() => _period = AnalysisPeriod.week),
                      ),
                      const SizedBox(width: 8),
                      _FilterChipButton(
                        label: 'Month',
                        selected: _period == AnalysisPeriod.month,
                        onTap: () => setState(() => _period = AnalysisPeriod.month),
                      ),
                      const SizedBox(width: 8),
                      _FilterChipButton(
                        label: _period == AnalysisPeriod.custom && _customRange != null
                            ? '${_shortDate.format(_customRange!.start)}–${_shortDate.format(_customRange!.end)}'
                            : 'Range',
                        icon: Icons.date_range_rounded,
                        selected: _period == AnalysisPeriod.custom,
                        onTap: _pickCustomRange,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                // Category filter row
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _CategoryPill(
                        label: 'All',
                        selected: _category == AnalysisCategory.all,
                        accent: AppPalette.lime,
                        onTap: () => setState(() => _category = AnalysisCategory.all),
                      ),
                      const SizedBox(width: 8),
                      _CategoryPill(
                        label: 'Journal',
                        selected: _category == AnalysisCategory.journal,
                        accent: AppPalette.lavender,
                        onTap: () => setState(() => _category = AnalysisCategory.journal),
                      ),
                      const SizedBox(width: 8),
                      _CategoryPill(
                        label: 'Workouts',
                        selected: _category == AnalysisCategory.workouts,
                        accent: AppPalette.coral,
                        onTap: () {
                          setState(() {
                            _category = AnalysisCategory.workouts;
                            _tagFilter = null;
                          });
                        },
                      ),
                    ],
                  ),
                ),
                if (_category != AnalysisCategory.workouts) ...[
                  const SizedBox(height: 10),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (final tag in kAllowedEntryTags) ...[
                          TagPill(
                            label: tag,
                            selected: _tagFilter == tag,
                            compact: true,
                            onTap: () {
                              setState(() {
                                _tagFilter = _tagFilter == tag ? null : tag;
                              });
                            },
                          ),
                          const SizedBox(width: 6),
                        ],
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 16),

                // Period header banner
                PlayfulCard(
                  color: AppPalette.skyBlue,
                  borderColor: AppPalette.charcoal.withValues(alpha: 0.16),
                  padding: const EdgeInsets.all(18),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              rangeLabel,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: AppPalette.charcoal,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              summary.isEmpty
                                  ? 'No activity in this range yet'
                                  : '${summary.activeDays} active ${summary.activeDays == 1 ? 'day' : 'days'} recorded',
                              style: theme.textTheme.titleLarge?.copyWith(
                                color: AppPalette.charcoal,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Computed locally from your encrypted records.',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: AppPalette.charcoal.withValues(alpha: 0.78),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      const MoodCharacter(
                        kind: CharacterKind.curiousArch,
                        size: 52,
                        color: AppPalette.yellow,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                if (summary.isEmpty)
                  PlayfulCard(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 30,
                    ),
                    child: Column(
                      children: [
                        const CharacterCluster(scale: 0.76),
                        const SizedBox(height: 14),
                        Text(
                          'Nothing to chart here yet',
                          style: theme.textTheme.titleMedium,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Try a wider date range or record a thought or workout first.',
                          style: theme.textTheme.bodySmall,
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  )
                else ...[
                  // Overview 2x2 metrics grid
                  Row(
                    children: [
                      Expanded(
                        child: _StatCard(
                          label: 'Captures',
                          value: '${summary.entryCount}',
                          accent: AppPalette.lavender,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _StatCard(
                          label: 'Workouts',
                          value: '${summary.workoutCount}',
                          accent: AppPalette.coral,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _StatCard(
                          label: 'Workout mins',
                          value: '${summary.totalWorkoutMinutes}m',
                          accent: AppPalette.lime,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _StatCard(
                          label: 'Avg session',
                          value: '${summary.averageWorkoutMinutes}m',
                          accent: AppPalette.yellow,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),

                  // Journal & Capture frequency bar chart
                  if (_category != AnalysisCategory.workouts) ...[
                    _ChartSectionCard(
                      title: 'Entries & captures over time',
                      subtitle: '${summary.entryCount} total in this period',
                      accent: AppPalette.lavender,
                      buckets: summary.entryBuckets,
                      unit: 'entries',
                    ),
                    const SizedBox(height: 16),
                  ],

                  // Workout minutes trend chart
                  if (_category != AnalysisCategory.journal &&
                      summary.workoutCount > 0) ...[
                    _ChartSectionCard(
                      title: 'Workout minutes over time',
                      subtitle:
                          '${summary.totalWorkoutMinutes} min across ${summary.workoutCount} ${summary.workoutCount == 1 ? 'session' : 'sessions'}',
                      accent: AppPalette.coral,
                      buckets: summary.workoutBuckets,
                      unit: 'min',
                    ),
                    const SizedBox(height: 16),
                  ],

                  // Tag breakdown
                  if (summary.tagCounts.isNotEmpty) ...[
                    PlayfulCard(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Tags breakdown',
                            style: theme.textTheme.titleMedium,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Most used: ${summary.topTag}',
                            style: theme.textTheme.bodySmall,
                          ),
                          const SizedBox(height: 14),
                          for (final pair in summary.tagCounts) ...[
                            _ProgressBarRow(
                              label: pair.key,
                              valueText: '${pair.value}',
                              ratio: pair.value / summary.tagCounts.first.value,
                              color: AppPalette.colorForTag(pair.key),
                            ),
                            const SizedBox(height: 10),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],

                  // Workout activity breakdown
                  if (summary.workoutMinutesByType.isNotEmpty) ...[
                    PlayfulCard(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Workout types (minutes)',
                            style: theme.textTheme.titleMedium,
                          ),
                          const SizedBox(height: 14),
                          for (final pair in summary.workoutMinutesByType) ...[
                            _ProgressBarRow(
                              label: pair.key,
                              valueText: '${pair.value}m',
                              ratio: pair.value /
                                  summary.workoutMinutesByType.first.value,
                              color: AppPalette.colorForWorkoutType(pair.key),
                            ),
                            const SizedBox(height: 10),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],

                  // Top repeated words
                  if (summary.topWords.isNotEmpty)
                    PlayfulCard(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Repeated words',
                            style: theme.textTheme.titleMedium,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Top words from your notes (stop words removed).',
                            style: theme.textTheme.bodySmall,
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              for (final word in summary.topWords)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 5,
                                  ),
                                  decoration: ShapeDecoration(
                                    color: palette.cardSoft,
                                    shape: StadiumBorder(
                                      side: BorderSide(color: palette.border),
                                    ),
                                  ),
                                  child: Text(
                                    '${word.key} · ${word.value}',
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: palette.ink,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                ],
              ],
            );
          },
        );
      },
    );
  }
}

class _FilterChipButton extends StatelessWidget {
  const _FilterChipButton({
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final palette = AppColors.of(context);
    final isLight = Theme.of(context).brightness == Brightness.light;
    final bg = selected
        ? (isLight ? AppPalette.charcoal : AppPalette.lime)
        : palette.card;
    final fg = selected
        ? (isLight ? AppPalette.cream : AppPalette.charcoal)
        : palette.ink;

    return Material(
      color: bg,
      shape: StadiumBorder(
        side: BorderSide(
          color: selected ? Colors.transparent : palette.border,
          width: 1.2,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        customBorder: const StadiumBorder(),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 14, color: fg),
                const SizedBox(width: 5),
              ],
              Text(
                label,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: fg,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CategoryPill extends StatelessWidget {
  const _CategoryPill({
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
    return Material(
      color: selected ? accent : palette.cardSoft,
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
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: selected ? AppPalette.charcoal : palette.ink,
            ),
          ),
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.value,
    required this.accent,
  });

  final String label;
  final String value;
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
          const SizedBox(height: 8),
          Text(value, style: theme.textTheme.headlineMedium),
        ],
      ),
    );
  }
}

class _ChartSectionCard extends StatelessWidget {
  const _ChartSectionCard({
    required this.title,
    required this.subtitle,
    required this.accent,
    required this.buckets,
    required this.unit,
  });

  final String title;
  final String subtitle;
  final Color accent;
  final List<TimeBucket> buckets;
  final String unit;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = AppColors.of(context);
    final maxVal = buckets.fold<int>(
      1,
      (prev, b) => b.value > prev ? b.value : prev,
    );
    final chartMaxY = (maxVal * 1.25).ceilToDouble();

    return PlayfulCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: theme.textTheme.titleMedium),
          const SizedBox(height: 2),
          Text(subtitle, style: theme.textTheme.bodySmall),
          const SizedBox(height: 18),
          SizedBox(
            height: 180,
            child: BarChart(
              BarChartData(
                alignment: BarChartAlignment.spaceAround,
                maxY: chartMaxY < 2 ? 2 : chartMaxY,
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
                    getTooltipItem: (group, groupIndex, rod, rodIndex) {
                      final b = buckets[groupIndex];
                      return BarTooltipItem(
                        '${b.label}\n${b.value} $unit',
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
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 28,
                      interval: (chartMaxY / 2).ceilToDouble().clamp(1, 9999),
                      getTitlesWidget: (value, meta) => Text(
                        value.toInt().toString(),
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: palette.inkMuted,
                        ),
                      ),
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (value, meta) {
                        final idx = value.toInt();
                        if (idx < 0 || idx >= buckets.length) {
                          return const SizedBox.shrink();
                        }
                        return Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(
                            buckets[idx].label,
                            style: TextStyle(
                              fontSize: 10.5,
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
                  for (var i = 0; i < buckets.length; i++)
                    BarChartGroupData(
                      x: i,
                      barRods: [
                        BarChartRodData(
                          toY: buckets[i].value.toDouble(),
                          width: buckets.length <= 5 ? 28 : 18,
                          color: accent,
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(10),
                          ),
                          backDrawRodData: BackgroundBarChartRodData(
                            show: true,
                            toY: chartMaxY < 2 ? 2 : chartMaxY,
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

class _ProgressBarRow extends StatelessWidget {
  const _ProgressBarRow({
    required this.label,
    required this.valueText,
    required this.ratio,
    required this.color,
  });

  final String label;
  final String valueText;
  final double ratio;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final palette = AppColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: palette.ink,
                ),
              ),
            ),
            Text(
              valueText,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w800,
                color: palette.inkMuted,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(99),
          child: LinearProgressIndicator(
            value: ratio.clamp(0.05, 1.0),
            minHeight: 10,
            backgroundColor: palette.cardSoft,
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
        ),
      ],
    );
  }
}
