import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_palette.dart';
import '../../core/widgets/playful_widgets.dart';
import 'usage_stats_service.dart';

class ScreenTimeScreen extends StatefulWidget {
  const ScreenTimeScreen({super.key});
  @override
  State<ScreenTimeScreen> createState() => _ScreenTimeScreenState();
}

class _ScreenTimeScreenState extends State<ScreenTimeScreen>
    with WidgetsBindingObserver {
  final _service = UsageStatsService();
  bool? _access;
  bool _loading = true;
  List<AppUsage> _apps = const [];
  int _range = 1;
  DateTime? _updated;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refresh();
  }

  Future<void> _refresh() async {
    setState(() => _loading = true);
    try {
      final allowed = await _service.hasAccess();
      final apps = allowed ? await _service.fetch(days: _range) : <AppUsage>[];
      if (mounted) {
        setState(() {
          _access = allowed;
          _apps = apps;
          _updated = DateTime.now();
          _loading = false;
        });
      }
    } on PlatformException {
      if (mounted) {
        setState(() {
          _access = false;
          _loading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = AppColors.of(context);
    Duration usageFor(AppUsage app) => _range == 1
        ? app.usage
        : app.daily.fold<Duration>(
            Duration.zero,
            (sum, day) => sum + day.usage,
          );
    final total = _apps.fold<Duration>(
      Duration.zero,
      (sum, app) => sum + usageFor(app),
    );
    return Scaffold(
      appBar: AppBar(
        title: const Text('Screen time'),
        actions: [
          IconButton(
            onPressed: _refresh,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(20),
              children: [
                if (_access != true)
                  PlayfulCard(
                    color: AppPalette.softTint(
                      AppPalette.skyBlue,
                      theme.brightness,
                    ),
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'See your app usage',
                          style: theme.textTheme.titleLarge,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Usage Access lets Android share foreground time by app with this private, on-device dashboard. It is not a real-time monitoring stream.',
                          style: theme.textTheme.bodyMedium,
                        ),
                        const SizedBox(height: 16),
                        PillActionButton(
                          label: 'Open Usage Access settings',
                          icon: Icons.settings_rounded,
                          onPressed: _service.openSettings,
                        ),
                      ],
                    ),
                  )
                else ...[
                  PlayfulCard(
                    color: AppPalette.softTint(
                      AppPalette.lime,
                      theme.brightness,
                    ),
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _range == 1
                              ? 'Today so far'
                              : 'Usage in selected period',
                          style: theme.textTheme.titleSmall,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          formatDuration(total),
                          style: theme.textTheme.displayMedium,
                        ),
                        if (_updated != null)
                          Text(
                            'Updated ${TimeOfDay.fromDateTime(_updated!).format(context)}',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: palette.inkMuted,
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  SegmentedButton<int>(
                    segments: const [
                      ButtonSegment(value: 1, label: Text('Today')),
                      ButtonSegment(value: 7, label: Text('7 days')),
                      ButtonSegment(value: 30, label: Text('30 days')),
                    ],
                    selected: {_range},
                    onSelectionChanged: (v) {
                      setState(() => _range = v.first);
                      _refresh();
                    },
                  ),
                  const SizedBox(height: 18),
                  if (_apps.isEmpty)
                    PlayfulCard(
                      child: Text(
                        'Android has no app usage to show for this period yet.',
                        style: theme.textTheme.bodyMedium,
                      ),
                    )
                  else
                    for (final app in _apps) ...[
                      PlayfulCard(
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          children: [
                            CircleAvatar(
                              backgroundColor: AppPalette.softTint(
                                AppPalette.lavender,
                                theme.brightness,
                              ),
                              child: const Icon(Icons.apps_rounded),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    app.name,
                                    style: theme.textTheme.titleSmall,
                                  ),
                                  const SizedBox(height: 7),
                                  LinearProgressIndicator(
                                    value: total.inMilliseconds == 0
                                        ? 0
                                        : (usageFor(app).inMilliseconds /
                                                  total.inMilliseconds)
                                              .clamp(0, 1),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${(usageFor(app).inMilliseconds * 100 / total.inMilliseconds).round()}% of shown use',
                                    style: theme.textTheme.labelSmall,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 10),
                            Text(
                              formatDuration(usageFor(app)),
                              style: theme.textTheme.labelLarge,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                    ],
                ],
              ],
            ),
    );
  }
}
