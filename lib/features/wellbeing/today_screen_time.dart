import 'dart:async';

import 'package:intl/intl.dart';
import 'package:drift/drift.dart' show Variable;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/database/app_database.dart';
import '../../core/database/entries_repository.dart';
import '../../core/theme/app_palette.dart';
import '../../core/widgets/playful_widgets.dart';
import 'activities_screen.dart';
import '../capture/entry_detail_screen.dart';
import 'usage_stats_service.dart';
import 'screen_time_screen.dart';

class TodayScreenTime extends StatefulWidget {
  const TodayScreenTime({
    super.key,
    required this.database,
    required this.entries,
    required this.entriesRepository,
  });
  final AppDatabase database;
  final List<EntryItem> entries;
  final EntriesRepository entriesRepository;
  @override
  State<TodayScreenTime> createState() => _TodayScreenTimeState();
}

class _TodayScreenTimeState extends State<TodayScreenTime>
    with WidgetsBindingObserver {
  final _service = UsageStatsService();
  bool _loading = true;
  bool _allowed = false;
  bool _showAll = false;
  String? _error;
  List<AppUsage> _apps = const [];
  String? _expanded;
  DateTime? _updated;
  Timer? _refreshTimer;
  bool _refreshing = false;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refresh();
    _refreshTimer = Timer.periodic(
      const Duration(minutes: 1),
      (_) => _refresh(),
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _refreshTimer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refresh();
  }

  Future<void> _refresh() async {
    if (_refreshing) return;
    _refreshing = true;
    try {
      final access = await _service.hasAccess();
      if (!access) {
        if (mounted) {
          setState(() {
            _allowed = false;
            _loading = false;
            _error = null;
          });
        }
        return;
      }
      final apps = await _service.fetch(days: 7);
      if (mounted) {
        setState(() {
          _allowed = true;
          _apps = apps;
          _updated = DateTime.now();
          _loading = false;
          _error = null;
        });
      }
    } on PlatformException catch (error) {
      if (mounted) {
        setState(() {
          _allowed = true;
          _loading = false;
          _error = error.message ?? 'Android could not read app usage. Try reopening Usage Access settings.';
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _allowed = true;
          _loading = false;
          _error = 'Usage data could not be read: $error';
        });
      }
    } finally {
      _refreshing = false;
    }
  }

  Future<void> _openSettings() async {
    await _service.openSettings();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final total = _apps.fold<Duration>(
      Duration.zero,
      (sum, app) => sum + app.usage,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text('Screen time', style: theme.textTheme.titleMedium),
            ),
            TextButton.icon(
              onPressed: () => Navigator.of(context).push(
                PlayfulPageRoute<void>(
                  builder: (_) => ScreenTimeScreen(database: widget.database),
                ),
              ),
              icon: const Icon(Icons.tune_rounded),
              label: const Text('Limits'),
            ),
          ],
        ),
        const SizedBox(height: 10),
        PlayfulCard(
          color: AppPalette.softTint(AppPalette.skyBlue, theme.brightness),
          padding: const EdgeInsets.all(15),
          child: _loading
              ? const Row(
                  children: [
                    SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                    SizedBox(width: 10),
                    Text('Checking app usage…'),
                  ],
                )
              : !_allowed
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Usage Access is off',
                      style: theme.textTheme.titleSmall,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Android only shares app usage after you enable Usage Access for Personal Phone App. This stays on your device.',
                      style: theme.textTheme.bodySmall,
                    ),
                    const SizedBox(height: 8),
                    TextButton.icon(
                      onPressed: _openSettings,
                      icon: const Icon(Icons.settings_rounded),
                      label: const Text('Open Usage Access settings'),
                    ),
                  ],
                )
              : _error != null
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Usage data unavailable',
                      style: theme.textTheme.titleSmall,
                    ),
                    const SizedBox(height: 4),
                    Text(_error!, style: theme.textTheme.bodySmall),
                    TextButton.icon(
                      onPressed: _refresh,
                      icon: const Icon(Icons.refresh_rounded),
                      label: const Text('Try again'),
                    ),
                  ],
                )
              : _apps.isEmpty
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'No app usage returned by Android',
                      style: theme.textTheme.titleSmall,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Usage Access is enabled, but Android has not returned foreground app time for today yet. It can take a while to appear.',
                      style: theme.textTheme.bodySmall,
                    ),
                    TextButton.icon(
                      onPressed: _refresh,
                      icon: const Icon(Icons.refresh_rounded),
                      label: const Text('Refresh'),
                    ),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            DateFormat('Today · EEE, d MMM')
                                .format(DateTime.now()),
                            style: theme.textTheme.titleSmall,
                          ),
                        ),
                        Text(
                          formatDuration(total),
                          style: theme.textTheme.titleMedium,
                        ),
                      ],
                    ),
                    if (_updated != null)
                      Text(
                        'Updated through ${DateFormat('h:mm a').format(_updated!)}',
                        style: theme.textTheme.labelSmall,
                      ),
                    Text(
                      'Android may report recent use with a short delay.',
                      style: theme.textTheme.labelSmall,
                    ),
                    const SizedBox(height: 7),
                    for (final app in (_showAll ? _apps : _apps.take(5))) ...[
                      _AppUsageTile(
                        app: app,
                        expanded: _expanded == app.packageName,
                        database: widget.database,
                        entries: widget.entries,
                        entriesRepository: widget.entriesRepository,
                        onToggle: () => setState(
                          () => _expanded = _expanded == app.packageName
                              ? null
                              : app.packageName,
                        ),
                      ),
                      const SizedBox(height: 7),
                    ],
                    if (_apps.length > 5)
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: () => setState(() => _showAll = !_showAll),
                          child: Text(
                            _showAll
                                ? 'Show fewer apps'
                                : 'Show all ${_apps.length} apps',
                          ),
                        ),
                      ),
                    TextButton.icon(
                      onPressed: _refresh,
                      icon: const Icon(Icons.refresh_rounded, size: 18),
                      label: const Text('Refresh usage'),
                    ),
                  ],
                ),
        ),
      ],
    );
  }
}

class _AppUsageTile extends StatelessWidget {
  const _AppUsageTile({
    required this.app,
    required this.expanded,
    required this.database,
    required this.entries,
    required this.entriesRepository,
    required this.onToggle,
  });
  final AppUsage app;
  final bool expanded;
  final AppDatabase database;
  final List<EntryItem> entries;
  final EntriesRepository entriesRepository;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: theme.colorScheme.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onToggle,
        child: Padding(
          padding: const EdgeInsets.all(11),
          child: Column(
            children: [
              Row(
                children: [
                  if (app.iconBytes != null)
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Image.memory(
                        app.iconBytes!,
                        width: 36,
                        height: 36,
                        fit: BoxFit.cover,
                      ),
                    )
                  else
                    const CircleAvatar(
                      radius: 18,
                      child: Icon(Icons.apps_rounded, size: 18),
                    ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          app.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleSmall,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    formatDuration(app.usage),
                    style: theme.textTheme.labelLarge,
                  ),
                  Icon(expanded ? Icons.expand_less : Icons.expand_more),
                ],
              ),
              if (expanded)
                _AppUsageDetails(
                  app: app,
                  database: database,
                  entries: entries,
                  entriesRepository: entriesRepository,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AppUsageDetails extends StatefulWidget {
  const _AppUsageDetails({
    required this.app,
    required this.database,
    required this.entries,
    required this.entriesRepository,
  });
  final AppUsage app;
  final AppDatabase database;
  final List<EntryItem> entries;
  final EntriesRepository entriesRepository;
  @override
  State<_AppUsageDetails> createState() => _AppUsageDetailsState();
}

class _AppUsageDetailsState extends State<_AppUsageDetails> {
  List<Map<String, Object?>> _activities = const [];
  String? _mood;
  bool _loaded = false;
  String _graphMode = 'Hourly';
  int? _selectedBar;

  String _durationAxisLabel(Duration value) {
    if (value.inHours > 0) return '${value.inHours}h';
    return '${value.inMinutes}m';
  }

  String _hourLabel(int hour) {
    final normalized = hour % 24;
    final suffix = normalized < 12 ? 'AM' : 'PM';
    final displayHour = normalized % 12 == 0 ? 12 : normalized % 12;
    return '$displayHour $suffix';
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final dayStart = DateTime(
      DateTime.now().year,
      DateTime.now().month,
      DateTime.now().day,
    ).millisecondsSinceEpoch;
    final rows = await widget.database
        .customSelect(
          '''
      SELECT a.id,a.name,a.category,a.target_minutes,a.is_favorite,
        COALESCE(MAX(s.ended_at),0) AS last_done,
        COALESCE(SUM(CASE WHEN s.started_at>=? THEN s.duration_seconds ELSE 0 END),0) AS today_seconds
      FROM personal_activities a LEFT JOIN activity_sessions s ON s.activity_id=a.id
      GROUP BY a.id ORDER BY a.is_favorite DESC,last_done ASC,a.name ASC
      ''',
          variables: [Variable<int>(dayStart)],
        )
        .get();
    final mood = await widget.database
        .customSelect(
          'SELECT mood FROM daily_moods WHERE mood_date=? LIMIT 1',
          variables: [Variable<int>(dayStart)],
        )
        .getSingleOrNull();
    final activities = rows
        .map((r) => Map<String, Object?>.from(r.data))
        .toList();
    final calmMood = const {
      'Stressed',
      'Sad',
      'Anxious',
      'Tired',
      'Frustrated',
    }.contains(mood?.read<String>('mood'));
    final appName = widget.app.name.toLowerCase();
    final usageMinutes = widget.app.usage.inMinutes;
    final isInstagram = appName.contains('instagram');
    final isYouTube = appName.contains('youtube');
    activities.sort((a, b) {
      final aDoneToday = (a['last_done']! as int) >= dayStart;
      final bDoneToday = (b['last_done']! as int) >= dayStart;
      if (aDoneToday != bDoneToday) return aDoneToday ? 1 : -1;
      final aCategory = (a['category']! as String).toLowerCase();
      final bCategory = (b['category']! as String).toLowerCase();
      final aName = (a['name']! as String).toLowerCase();
      final bName = (b['name']! as String).toLowerCase();
      bool matchesUsage(String name, String category) {
        if (usageMinutes < 60) return false;
        if (isInstagram) {
          return name.contains('draw') ||
              name.contains('art') ||
              name.contains('design') ||
              name.contains('instagram') ||
              category.contains('creative');
        }
        if (isYouTube) {
          return name.contains('video') ||
              name.contains('edit') ||
              name.contains('learn') ||
              category.contains('learning');
        }
        return false;
      }

      final aUsageMatch = matchesUsage(aName, aCategory);
      final bUsageMatch = matchesUsage(bName, bCategory);
      if (aUsageMatch != bUsageMatch) return aUsageMatch ? -1 : 1;
      final aFavorite = a['is_favorite'] == 1;
      final bFavorite = b['is_favorite'] == 1;
      if (aFavorite != bFavorite) return aFavorite ? -1 : 1;
      final aPreferred = calmMood
          ? (aCategory.contains('well') || aCategory.contains('creative'))
          : (aCategory.contains('creative') ||
                aCategory.contains('learn') ||
                aCategory.contains('content'));
      final bPreferred = calmMood
          ? (bCategory.contains('well') || bCategory.contains('creative'))
          : (bCategory.contains('creative') ||
                bCategory.contains('learn') ||
                bCategory.contains('content'));
      return aPreferred == bPreferred
          ? ((b['target_minutes']! as int) * 60 - (b['today_seconds']! as int))
                .compareTo(
                  (a['target_minutes']! as int) * 60 -
                      (a['today_seconds']! as int),
                )
          : aPreferred
          ? -1
          : 1;
    });
    if (mounted) {
      setState(() {
        _activities = activities;
        _mood = mood?.read<String>('mood');
        _loaded = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hourly = widget.app.hourly;
    final daily = widget.app.daily;
    final values = _graphMode == 'Hourly'
        ? hourly
        : daily.map((day) => day.usage).toList(growable: false);
    final maxMs = values.fold<int>(
      0,
      (maximum, value) =>
          value.inMilliseconds > maximum ? value.inMilliseconds : maximum,
    );
    final capture = widget.entries.isEmpty ? null : widget.entries.first;
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Usage details: ${formatDuration(widget.app.usage)} total',
            style: theme.textTheme.labelLarge,
          ),
          const SizedBox(height: 10),
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'Hourly', label: Text('Hourly')),
              ButtonSegment(value: 'Daily', label: Text('Daily')),
            ],
            selected: {_graphMode},
            onSelectionChanged: (selection) => setState(() {
              _graphMode = selection.first;
              _selectedBar = null;
            }),
          ),
          const SizedBox(height: 8),
          Text(
            _graphMode == 'Hourly'
                ? "Today's hourly usage"
                : 'Daily usage · last ${daily.length} days',
            style: theme.textTheme.labelLarge,
          ),
          Text(
            _graphMode == 'Hourly'
                ? 'Shows how much time you spent using this app during each hour today.'
                : 'Total time using this app on each local calendar day.',
            style: theme.textTheme.labelSmall,
          ),
          const SizedBox(height: 8),
          if (maxMs == 0)
            Text(
              'Android has not returned usage intervals for this view yet.',
              style: theme.textTheme.bodySmall,
            )
          else
            Column(
              children: [
                Row(
                  children: [
                    SizedBox(
                      width: 34,
                      child: Text(
                        _durationAxisLabel(Duration(milliseconds: maxMs)),
                        style: theme.textTheme.labelSmall,
                      ),
                    ),
                    Expanded(
                      child: SizedBox(
                        height: 124,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            for (var index = 0; index < values.length; index++)
                              Expanded(
                                child: GestureDetector(
                                  behavior: HitTestBehavior.opaque,
                                  onTap: () =>
                                      setState(() => _selectedBar = index),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 1,
                                    ),
                                    child: Align(
                                      alignment: Alignment.bottomCenter,
                                      child: AnimatedContainer(
                                        duration: const Duration(
                                          milliseconds: 120,
                                        ),
                                        height: values[index] == Duration.zero
                                            ? 2
                                            : 6 +
                                                  96 *
                                                      values[index]
                                                          .inMilliseconds /
                                                      maxMs,
                                        decoration: BoxDecoration(
                                          color: Theme.of(context)
                                              .colorScheme
                                              .primary
                                              .withValues(
                                                alpha:
                                                    values[index] ==
                                                        Duration.zero
                                                    ? 0.18
                                                    : 0.84,
                                              ),
                                          borderRadius: BorderRadius.circular(
                                            4,
                                          ),
                                          border: _selectedBar == index
                                              ? Border.all(
                                                  color: theme
                                                      .colorScheme
                                                      .onSurface,
                                                  width: 1,
                                                )
                                              : null,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Row(
                  children: [
                    const SizedBox(width: 34),
                    Expanded(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: _graphMode == 'Hourly'
                            ? [
                                for (final hour in [0, 6, 9, 12, 15, 18, 21])
                                  Text(
                                    _hourLabel(hour),
                                    style: theme.textTheme.labelSmall,
                                  ),
                              ]
                            : [
                                for (var i = 0; i < daily.length; i++)
                                  Text(
                                    DateFormat('E').format(daily[i].date),
                                    style: theme.textTheme.labelSmall,
                                  ),
                              ],
                      ),
                    ),
                  ],
                ),
                if (_selectedBar != null && _selectedBar! < values.length)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      _graphMode == 'Hourly'
                          ? '${_hourLabel(_selectedBar!)}–${_hourLabel((_selectedBar! + 1) % 24)} · ${formatDuration(values[_selectedBar!])}'
                          : '${DateFormat('EEE, d MMM').format(daily[_selectedBar!].date)} · ${formatDuration(values[_selectedBar!])}',
                      style: theme.textTheme.labelMedium,
                    ),
                  ),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Usage duration',
                    style: theme.textTheme.labelSmall,
                  ),
                ),
              ],
            ),
          const SizedBox(height: 12),
          Text('Ideas for this time', style: theme.textTheme.titleSmall),
          if (_mood != null)
            Text(
              'Mood logged today: $_mood',
              style: theme.textTheme.labelSmall,
            ),
          const SizedBox(height: 4),
          if (_loaded && _activities.isNotEmpty)
            for (final activity in _activities.take(3))
              ListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                leading: const Icon(Icons.play_circle_outline_rounded),
                title: Text(activity['name']! as String),
                subtitle: Text(activity['category']! as String),
                trailing: TextButton(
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
                  child: const Text('Start'),
                ),
              ),
          if (capture != null)
            ListTile(
              contentPadding: EdgeInsets.zero,
              dense: true,
              leading: const Icon(Icons.history_rounded),
              title: const Text('Revisit a recent capture'),
              subtitle: Text(
                capture.transcript,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              trailing: TextButton(
                onPressed: () => Navigator.of(context).push(
                  PlayfulPageRoute<void>(
                    builder: (_) => EntryDetailScreen(
                      entry: capture,
                      repository: widget.entriesRepository,
                    ),
                  ),
                ),
                child: const Text('Open'),
              ),
            ),
          if (_loaded && _activities.isEmpty)
            TextButton.icon(
              onPressed: () => Navigator.of(context).push(
                PlayfulPageRoute<void>(
                  builder: (_) => ActivitiesScreen(database: widget.database),
                ),
              ),
              icon: const Icon(Icons.add_rounded),
              label: const Text('Add an activity to start a timer'),
            ),
        ],
      ),
    );
  }
}
