import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/database/app_database.dart';
import '../../core/theme/app_palette.dart';
import '../../core/widgets/playful_widgets.dart';
import 'screen_time_limits.dart';
import 'usage_stats_service.dart';

class ScreenTimeScreen extends StatefulWidget {
  const ScreenTimeScreen({super.key, required this.database});
  final AppDatabase database;

  @override
  State<ScreenTimeScreen> createState() => _ScreenTimeScreenState();
}

class _ScreenTimeScreenState extends State<ScreenTimeScreen>
    with WidgetsBindingObserver {
  late final ScreenTimeLimitsRepository _limits;
  final UsageStatsService _service = UsageStatsService();
  bool _loading = true;
  bool _access = false;
  bool _notifications = false;
  bool _requestingNotifications = false;
  List<AppUsage> _apps = const [];
  List<ScreenTimeLimit> _configured = const [];
  DateTime? _updated;
  int _range = 1;
  Timer? _refreshTimer;

  @override
  void initState() {
    super.initState();
    _limits = ScreenTimeLimitsRepository(widget.database);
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
    try {
      final allowed = await _service.hasAccess();
      final configured = await _limits.getAll();
      final notifications =
          await ScreenTimeReminderService.notificationsAllowed();
      final apps = allowed
          ? await _service.fetch(days: 30, includeZeroUsage: true)
          : <AppUsage>[];
      if (allowed && notifications) {
        for (final limit in configured) {
          if (!limit.enabled) {
            await ScreenTimeReminderService.cancel(limit.packageName);
          } else {
            await ScreenTimeReminderService.schedule(
              limit: limit,
              usedToday: usageForPackage(apps, limit.packageName),
            );
          }
        }
      } else {
        for (final limit in configured) {
          await ScreenTimeReminderService.cancel(limit.packageName);
        }
      }
      if (mounted) {
        setState(() {
          _access = allowed;
          _notifications = notifications;
          _configured = configured;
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
    } catch (error) {
      if (mounted) {
        setState(() => _loading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not load Screen Time data: $error')),
        );
      }
    }
  }

  Future<void> _addApp() async {
    if (_configured.length >= 3) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('You can monitor up to three apps.')),
      );
      return;
    }
    try {
      final installed = await _service.installedApps();
      final configuredNames = _configured
          .map((item) => item.packageName)
          .toSet();
      final choices = installed
          .where((item) => !configuredNames.contains(item.packageName))
          .toList();
      if (!mounted) return;
      final selected = await showModalBottomSheet<AppIdentity>(
        context: context,
        isScrollControlled: true,
        builder: (context) => SafeArea(
          child: SizedBox(
            height: MediaQuery.sizeOf(context).height * .7,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  'Choose an app',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 10),
                for (final app in choices)
                  ListTile(
                    leading: const Icon(Icons.apps_rounded),
                    title: Text(app.name),
                    subtitle: Text(app.packageName),
                    onTap: () => Navigator.pop(context, app),
                  ),
              ],
            ),
          ),
        ),
      );
      if (selected == null || !mounted) return;
      await _editLimit(
        ScreenTimeLimit(
          packageName: selected.packageName,
          appName: selected.name,
          dailyLimitMinutes: 60,
          reminderBeforeMinutes: 15,
          remindBefore: true,
          remindAtLimit: true,
          enabled: true,
        ),
      );
    } on PlatformException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(error.message ?? 'Installed apps are unavailable.'),
          ),
        );
      }
    }
  }

  Future<void> _editLimit(ScreenTimeLimit value) async {
    final result = await showDialog<ScreenTimeLimit>(
      context: context,
      builder: (context) => _LimitEditor(limit: value),
    );
    if (result == null) return;
    await _limits.save(result);
    await _refresh();
  }

  Future<void> _deleteLimit(ScreenTimeLimit limit) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove this app limit?'),
        content: Text('${limit.appName} will no longer have a daily reminder.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (yes == true) {
      await _limits.delete(limit.packageName);
      try {
        await ScreenTimeReminderService.cancel(limit.packageName);
      } on PlatformException catch (error) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Could not cancel the app reminder: ${error.message ?? error.code}',
              ),
            ),
          );
        }
      }
      await _refresh();
    }
  }

  Future<void> _requestNotifications() async {
    setState(() => _requestingNotifications = true);
    try {
      final allowed = await ScreenTimeReminderService.requestNotifications();
      if (!allowed && mounted) {
        await ScreenTimeReminderService.openNotificationSettings();
      }
    } on PlatformException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Could not update notification permission: ${error.message ?? error.code}',
            ),
          ),
        );
      }
    }
    if (mounted) setState(() => _requestingNotifications = false);
    await _refresh();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = AppColors.of(context);
    Duration selectedUsage(AppUsage app) => _range == 1
        ? app.usage
        : app.daily
              .where(
                (day) =>
                    _range == 30 ||
                    day.date.isAfter(
                      DateTime.now().subtract(const Duration(days: 7)),
                    ),
              )
              .fold<Duration>(Duration.zero, (sum, day) => sum + day.usage);
    final totalUsage = _apps.fold<Duration>(
      Duration.zero,
      (sum, app) => sum + selectedUsage(app),
    );
    return Scaffold(
      appBar: AppBar(
        title: const Text('Screen time limits'),
        actions: [
          IconButton(
            onPressed: _refresh,
            tooltip: 'Refresh usage',
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(20),
              children: [
                PlayfulCard(
                  color: AppPalette.softTint(
                    AppPalette.skyBlue,
                    theme.brightness,
                  ),
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Daily app reminders',
                        style: theme.textTheme.titleMedium,
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Reminders help you notice usage. They do not block or restrict other apps.',
                      ),
                      if (!_access) ...[
                        const SizedBox(height: 10),
                        const Text(
                          'Usage Access is off. App usage and reminders cannot be calculated.',
                        ),
                        TextButton.icon(
                          onPressed: _service.openSettings,
                          icon: const Icon(Icons.settings_rounded),
                          label: const Text('Open Usage Access settings'),
                        ),
                      ],
                      if (_access && !_notifications) ...[
                        const SizedBox(height: 10),
                        const Text(
                          'Notifications are disabled. Android will not show reminders until permission is allowed.',
                        ),
                        TextButton.icon(
                          onPressed: _requestingNotifications
                              ? null
                              : _requestNotifications,
                          icon: const Icon(Icons.notifications_active_outlined),
                          label: Text(
                            _requestingNotifications
                                ? 'Requesting…'
                                : 'Allow notifications',
                          ),
                        ),
                      ],
                      if (_updated != null)
                        Text(
                          'Usage refreshed ${TimeOfDay.fromDateTime(_updated!).format(context)}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: palette.inkMuted,
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Apps with limits (${_configured.length}/3)',
                        style: theme.textTheme.titleMedium,
                      ),
                    ),
                    IconButton(
                      onPressed: _configured.length < 3 ? _addApp : null,
                      tooltip: 'Add app limit',
                      icon: const Icon(Icons.add_circle_outline_rounded),
                    ),
                  ],
                ),
                if (_configured.isEmpty)
                  PlayfulCard(
                    child: Text(
                      _access
                          ? 'Choose one to three installed apps to monitor.'
                          : 'Enable Usage Access to configure app limits.',
                    ),
                  ),
                for (final limit in _configured) ...[
                  _LimitCard(
                    limit: limit,
                    used: usageForPackage(_apps, limit.packageName),
                    usageAvailable: _access,
                    onEdit: () => _editLimit(limit),
                    onDelete: () => _deleteLimit(limit),
                    onToggle: (enabled) async {
                      await _limits.save(
                        ScreenTimeLimit(
                          packageName: limit.packageName,
                          appName: limit.appName,
                          dailyLimitMinutes: limit.dailyLimitMinutes,
                          reminderBeforeMinutes: limit.reminderBeforeMinutes,
                          remindBefore: limit.remindBefore,
                          remindAtLimit: limit.remindAtLimit,
                          enabled: enabled,
                        ),
                      );
                      await _refresh();
                    },
                  ),
                  const SizedBox(height: 10),
                ],
                if (_access) ...[
                  const SizedBox(height: 20),
                  Text('Usage overview', style: theme.textTheme.titleMedium),
                  const SizedBox(height: 8),
                  SegmentedButton<int>(
                    segments: const [
                      ButtonSegment(value: 1, label: Text('Today')),
                      ButtonSegment(value: 7, label: Text('7 days')),
                      ButtonSegment(value: 30, label: Text('30 days')),
                    ],
                    selected: {_range},
                    onSelectionChanged: (value) =>
                        setState(() => _range = value.first),
                  ),
                  const SizedBox(height: 10),
                  PlayfulCard(
                    color: AppPalette.softTint(
                      AppPalette.lime,
                      theme.brightness,
                    ),
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _range == 1
                              ? 'Today so far'
                              : 'Usage in selected period',
                          style: theme.textTheme.titleSmall,
                        ),
                        Text(
                          formatDuration(totalUsage),
                          style: theme.textTheme.headlineMedium,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  for (final app in _apps.take(15))
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: PlayfulCard(
                        padding: const EdgeInsets.all(13),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(app.name),
                                  const SizedBox(height: 5),
                                  LinearProgressIndicator(
                                    value: totalUsage == Duration.zero
                                        ? 0
                                        : (selectedUsage(app).inMilliseconds /
                                                  totalUsage.inMilliseconds)
                                              .clamp(0.0, 1.0),
                                  ),
                                  Text(
                                    totalUsage == Duration.zero
                                        ? '0% of shown use'
                                        : '${(selectedUsage(app).inMilliseconds * 100 / totalUsage.inMilliseconds).round()}% of shown use',
                                    style: theme.textTheme.labelSmall,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            Text(
                              formatDuration(selectedUsage(app)),
                              style: theme.textTheme.labelLarge,
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ],
            ),
    );
  }
}

class _LimitCard extends StatelessWidget {
  const _LimitCard({
    required this.limit,
    required this.used,
    required this.usageAvailable,
    required this.onEdit,
    required this.onDelete,
    required this.onToggle,
  });
  final ScreenTimeLimit limit;
  final Duration used;
  final bool usageAvailable;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final ValueChanged<bool> onToggle;

  @override
  Widget build(BuildContext context) {
    final minutes = used.inMinutes;
    final remaining = limit.dailyLimitMinutes - minutes;
    final progress = (minutes / limit.dailyLimitMinutes).clamp(0.0, 1.0);
    return PlayfulCard(
      padding: const EdgeInsets.all(15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  limit.appName,
                  style: Theme.of(context).textTheme.titleSmall,
                ),
              ),
              Switch(value: limit.enabled, onChanged: onToggle),
              PopupMenuButton<String>(
                onSelected: (v) => v == 'edit' ? onEdit() : onDelete(),
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'edit', child: Text('Edit')),
                  PopupMenuItem(value: 'delete', child: Text('Delete')),
                ],
              ),
            ],
          ),
          Text(
            usageAvailable
                ? '${formatDuration(used)} of ${limit.dailyLimitMinutes} min today'
                : 'Usage unavailable · check Usage Access',
          ),
          const SizedBox(height: 7),
          LinearProgressIndicator(value: usageAvailable ? progress : null),
          const SizedBox(height: 5),
          Text(
            !usageAvailable
                ? 'Usage Access is required'
                : remaining >= 0
                ? '$remaining min remaining'
                : '${-remaining} min over limit',
          ),
          Text(
            'Reminders: ${limit.remindBefore ? '${limit.reminderBeforeMinutes} min before' : 'before off'} · ${limit.remindAtLimit ? 'at limit' : 'at limit off'}',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

class _LimitEditor extends StatefulWidget {
  const _LimitEditor({required this.limit});
  final ScreenTimeLimit limit;
  @override
  State<_LimitEditor> createState() => _LimitEditorState();
}

class _LimitEditorState extends State<_LimitEditor> {
  late final TextEditingController _limit = TextEditingController(
    text: '${widget.limit.dailyLimitMinutes}',
  );
  late final TextEditingController _before = TextEditingController(
    text: '${widget.limit.reminderBeforeMinutes}',
  );
  late bool _remindBefore = widget.limit.remindBefore;
  late bool _remindLimit = widget.limit.remindAtLimit;
  late bool _enabled = widget.limit.enabled;

  @override
  void dispose() {
    _limit.dispose();
    _before.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text('Limit for ${widget.limit.appName}'),
    content: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _limit,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Daily limit in minutes',
            ),
          ),
          TextField(
            controller: _before,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Reminder minutes before limit',
            ),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Reminder before limit'),
            value: _remindBefore,
            onChanged: (v) => setState(() => _remindBefore = v),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Reminder at limit'),
            value: _remindLimit,
            onChanged: (v) => setState(() => _remindLimit = v),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Limit enabled'),
            value: _enabled,
            onChanged: (v) => setState(() => _enabled = v),
          ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(
        onPressed: () {
          final limit = int.tryParse(_limit.text) ?? 0;
          final before = int.tryParse(_before.text) ?? 0;
          if (limit < 1 || before < 0 || before >= limit) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text(
                  'Enter a positive daily limit and a smaller reminder offset.',
                ),
              ),
            );
            return;
          }
          Navigator.pop(
            context,
            ScreenTimeLimit(
              packageName: widget.limit.packageName,
              appName: widget.limit.appName,
              dailyLimitMinutes: limit,
              reminderBeforeMinutes: before,
              remindBefore: _remindBefore,
              remindAtLimit: _remindLimit,
              enabled: _enabled,
            ),
          );
        },
        child: const Text('Save'),
      ),
    ],
  );
}
