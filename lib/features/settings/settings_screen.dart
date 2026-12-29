import 'dart:convert';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../core/ai_client.dart';
import '../../core/database/app_database.dart';
import '../../core/theme/app_palette.dart';
import '../../core/theme/theme_controller.dart';
import '../../core/widgets/mood_character.dart';
import '../../core/widgets/playful_widgets.dart';
import '../plan/setup_wizard_screen.dart';
import 'backup_restore_screen.dart';
import 'privacy_permissions_service.dart';

/// M1 Settings screen focused on Appearance (Light / Dark / System Default)
/// and read-only privacy facts.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({
    super.key,
    required this.themeController,
    required this.database,
  });

  final ThemeController themeController;
  final AppDatabase database;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = AppColors.of(context);
    final brightness = theme.brightness;

    return ListenableBuilder(
      listenable: themeController,
      builder: (context, _) {
        final active = themeController.themeMode;

        return Scaffold(
          appBar: AppBar(
            title: const Text('Settings'),
            leading: IconButton(
              onPressed: () => Navigator.of(context).pop(),
              tooltip: 'Back',
              icon: const Icon(Icons.arrow_back_rounded),
            ),
          ),
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
              children: [
                // Header card with peeking expressive buddy
                PlayfulCard(
                  color: AppPalette.lavender,
                  borderColor: AppPalette.charcoal.withValues(alpha: 0.2),
                  padding: const EdgeInsets.all(20),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Make it yours',
                              style: theme.textTheme.titleLarge?.copyWith(
                                color: AppPalette.charcoal,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Pick a look that feels right. Your choice saves automatically.',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: AppPalette.charcoal.withValues(
                                  alpha: 0.8,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      const MoodCharacter(
                        kind: CharacterKind.energizedCrown,
                        size: 56,
                        color: AppPalette.yellow,
                        tilt: 0.1,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                Text('Appearance', style: theme.textTheme.titleMedium),
                const SizedBox(height: 12),
                _AppearanceOptionCard(
                  title: 'Light',
                  subtitle: 'Warm cream canvas & bright pastel cards',
                  selected: active == ThemeMode.light,
                  previewLeft: AppPalette.cream,
                  previewRight: AppPalette.lime,
                  character: CharacterKind.happyCircle,
                  characterColor: AppPalette.yellow,
                  onTap: () => themeController.setThemeMode(ThemeMode.light),
                ),
                const SizedBox(height: 12),
                _AppearanceOptionCard(
                  title: 'Dark',
                  subtitle:
                      'Deep charcoal canvas & crisp high-contrast accents',
                  selected: active == ThemeMode.dark,
                  previewLeft: AppPalette.darkBackground,
                  previewRight: AppPalette.darkCard,
                  character: CharacterKind.calmSquircle,
                  characterColor: AppPalette.lavender,
                  onTap: () => themeController.setThemeMode(ThemeMode.dark),
                ),
                const SizedBox(height: 12),
                _AppearanceOptionCard(
                  title: 'System Default',
                  subtitle: 'Follow your phone\'s light or dark setting',
                  selected: active == ThemeMode.system,
                  previewLeft: AppPalette.cream,
                  previewRight: AppPalette.darkBackground,
                  character: CharacterKind.curiousArch,
                  characterColor: AppPalette.skyBlue,
                  onTap: () => themeController.setThemeMode(ThemeMode.system),
                ),
                const SizedBox(height: 28),
                Text('Privacy & Security', style: theme.textTheme.titleMedium),
                const SizedBox(height: 12),
                const _PermissionStatusCard(),
                const SizedBox(height: 12),
                PlayfulCard(
                  color: AppPalette.softTint(AppPalette.skyBlue, brightness),
                  borderColor: AppPalette.skyBlue.withValues(alpha: 0.45),
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    children: [
                      _PrivacyRow(
                        icon: Icons.enhanced_encryption_rounded,
                        label: 'Database encryption',
                        value: 'SQLite3MultipleCiphers (active)',
                        iconColor: palette.ink,
                      ),
                      const SizedBox(height: 12),
                      _PrivacyRow(
                        icon: Icons.key_rounded,
                        label: 'Key storage',
                        value: 'Android Keystore-backed',
                        iconColor: palette.ink,
                      ),
                      const SizedBox(height: 12),
                      _PrivacyRow(
                        icon: Icons.timer_outlined,
                        label: 'Auto-lock',
                        value: 'After 60s in background',
                        iconColor: palette.ink,
                      ),
                      const SizedBox(height: 12),
                      _PrivacyRow(
                        icon: Icons.cloud_off_rounded,
                        label: 'Android auto-backup',
                        value: 'Disabled by default',
                        iconColor: palette.ink,
                      ),
                      const SizedBox(height: 12),
                      _PrivacyRow(
                        icon: Icons.palette_outlined,
                        label: 'Theme storage',
                        value: 'Saved separately from journal data',
                        iconColor: palette.ink,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                Text('Backup & Restore', style: theme.textTheme.titleMedium),
                const SizedBox(height: 12),
                PlayfulCard(
                  onTap: () => Navigator.of(context).push(
                    PlayfulPageRoute<void>(
                      builder: (_) => BackupRestoreScreen(database: database),
                    ),
                  ),
                  padding: const EdgeInsets.all(16),
                  child: const Row(
                    children: [
                      Icon(Icons.enhanced_encryption_rounded),
                      SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Create or restore a password-protected local backup',
                        ),
                      ),
                      Icon(Icons.chevron_right_rounded),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                _OneButtonExportCard(database: database),
                const SizedBox(height: 24),
                Text('AI Provider (optional)', style: theme.textTheme.titleMedium),
                const SizedBox(height: 10),
                const _AiKeySettingsCard(),
                const SizedBox(height: 24),
                Text('Semester Setup', style: theme.textTheme.titleMedium),
                const SizedBox(height: 10),
                PlayfulCard(
                  onTap: () => Navigator.of(context).push(
                    PlayfulPageRoute<void>(
                      builder: (_) => SetupWizardScreen(database: database),
                    ),
                  ),
                  padding: const EdgeInsets.all(16),
                  child: const Row(
                    children: [
                      Icon(Icons.auto_fix_high_outlined),
                      SizedBox(width: 12),
                      Expanded(
                        child: Text('Edit targets, CGPA & weekly track hours'),
                      ),
                      Icon(Icons.chevron_right_rounded),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                Text('App Info', style: theme.textTheme.titleMedium),
                const SizedBox(height: 12),
                PlayfulCard(
                  color: palette.card,
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    children: [
                      _PrivacyRow(
                        icon: Icons.apps_rounded,
                        label: 'App',
                        value: 'Personal Phone App v1.0.0',
                        iconColor: palette.ink,
                      ),
                      const SizedBox(height: 12),
                      _PrivacyRow(
                        icon: Icons.offline_pin_outlined,
                        label: 'Mode',
                        value: 'Offline-first · No cloud accounts',
                        iconColor: palette.ink,
                      ),
                      const SizedBox(height: 12),
                      _PrivacyRow(
                        icon: Icons.layers_outlined,
                        label: 'Milestones',
                        value: 'M1 + M2 + M3 active',
                        iconColor: palette.ink,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                Center(
                  child: Text(
                    'Personal Phone App · Private & Local',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: palette.inkMuted,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _PermissionStatusCard extends StatefulWidget {
  const _PermissionStatusCard();

  @override
  State<_PermissionStatusCard> createState() => _PermissionStatusCardState();
}

class _PermissionStatusCardState extends State<_PermissionStatusCard>
    with WidgetsBindingObserver {
  final PrivacyPermissionsService _service = PrivacyPermissionsService();
  late Future<Map<String, bool>> _statuses;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _statuses = _service.readStatuses();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      setState(() => _statuses = _service.readStatuses());
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppColors.of(context);
    return PlayfulCard(
      padding: const EdgeInsets.all(16),
      child: FutureBuilder<Map<String, bool>>(
        future: _statuses,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const LinearProgressIndicator();
          }
          if (snapshot.hasError || snapshot.data == null) {
            return const Text('Permission status is unavailable right now.');
          }
          final values = snapshot.data!;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Permissions',
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(height: 8),
              _permissionRow(
                context,
                title: 'Microphone',
                reason: 'Used only when you record a voice entry.',
                granted: values['microphone'] ?? false,
                settingsKey: 'Microphone',
              ),
              _permissionRow(
                context,
                title: 'Usage Access',
                reason: 'Lets Android report foreground time by app.',
                granted: values['usageAccess'] ?? false,
                settingsKey: 'UsageAccess',
              ),
              _permissionRow(
                context,
                title: 'Notifications',
                reason: 'Screen time reminders are not available yet.',
                granted: values['notifications'] ?? false,
                settingsKey: 'Notification',
              ),
              const SizedBox(height: 6),
              Text(
                'You can revoke access in Android Settings → Apps → Personal Phone App → Permissions. Usage Access is managed in Special app access.',
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: palette.inkMuted),
              ),
              const SizedBox(height: 8),
              Text(
                'Journal and activity records stay on this device. The database is encrypted with a key protected by Android Keystore. Saved recordings use authenticated AES-GCM encryption with a separate Keystore key. Older recordings are migrated when the app opens; an original file is kept if verification or migration fails.',
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: palette.inkMuted),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _permissionRow(
    BuildContext context, {
    required String title,
    required String reason,
    required bool granted,
    required String settingsKey,
  }) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 7),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: Theme.of(context).textTheme.labelLarge),
              Text(reason, style: Theme.of(context).textTheme.bodySmall),
              Text(
                granted ? 'Allowed' : 'Not allowed',
                style: Theme.of(context).textTheme.labelSmall
                    ?.copyWith(color: granted ? Colors.green : Colors.orange),
              ),
            ],
          ),
        ),
        TextButton(
          onPressed: () => _service.openSettings(settingsKey),
          child: const Text('Settings'),
        ),
      ],
    ),
  );
}

class _AppearanceOptionCard extends StatelessWidget {
  const _AppearanceOptionCard({
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.previewLeft,
    required this.previewRight,
    required this.character,
    required this.characterColor,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final bool selected;
  final Color previewLeft;
  final Color previewRight;
  final CharacterKind character;
  final Color characterColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = AppColors.of(context);

    return PlayfulCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      borderColor: selected ? AppPalette.lime : palette.border,
      color: selected
          ? AppPalette.softTint(AppPalette.lime, theme.brightness)
          : palette.card,
      child: Row(
        children: [
          // Mini dual-swatch theme preview tile
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: palette.border, width: 1.2),
            ),
            clipBehavior: Clip.antiAlias,
            child: Stack(
              children: [
                Row(
                  children: [
                    Expanded(child: ColoredBox(color: previewLeft)),
                    Expanded(child: ColoredBox(color: previewRight)),
                  ],
                ),
                Center(
                  child: MoodCharacter(
                    kind: character,
                    size: 32,
                    color: characterColor,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: theme.textTheme.titleMedium),
                const SizedBox(height: 2),
                Text(subtitle, style: theme.textTheme.bodySmall),
              ],
            ),
          ),
          const SizedBox(width: 8),
          AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            width: 26,
            height: 26,
            decoration: BoxDecoration(
              color: selected ? AppPalette.lime : Colors.transparent,
              shape: BoxShape.circle,
              border: Border.all(
                color: selected ? AppPalette.charcoal : palette.border,
                width: 1.8,
              ),
            ),
            child: selected
                ? const Icon(
                    Icons.check_rounded,
                    size: 16,
                    color: AppPalette.charcoal,
                  )
                : null,
          ),
        ],
      ),
    );
  }
}

class _PrivacyRow extends StatelessWidget {
  const _PrivacyRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.iconColor,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = AppColors.of(context);

    return Row(
      children: [
        Icon(icon, size: 18, color: iconColor),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(color: palette.inkMuted),
          ),
        ),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: theme.textTheme.labelMedium?.copyWith(color: palette.ink),
          ),
        ),
      ],
    );
  }
}

class _OneButtonExportCard extends StatefulWidget {
  const _OneButtonExportCard({required this.database});
  final AppDatabase database;

  @override
  State<_OneButtonExportCard> createState() => _OneButtonExportCardState();
}

class _OneButtonExportCardState extends State<_OneButtonExportCard> {
  bool _exporting = false;

  Future<void> _exportAll() async {
    setState(() => _exporting = true);
    try {
      final tableRows = await widget.database
          .customSelect(
            "SELECT name FROM sqlite_master WHERE type='table' AND name NOT LIKE 'sqlite_%' ORDER BY name",
          )
          .get();
      final dump = <String, dynamic>{
        'exportedAt': DateTime.now().toIso8601String(),
        'schemaVersion': widget.database.schemaVersion,
        'tables': <String, dynamic>{},
      };
      for (final row in tableRows) {
        final name = row.read<String>('name');
        final data = await widget.database
            .customSelect('SELECT * FROM "$name"')
            .get();
        (dump['tables'] as Map<String, dynamic>)[name] =
            data.map((r) => r.data).toList();
      }
      final docs = await getApplicationDocumentsDirectory();
      final outDir = Directory(p.join(docs.path, 'exports'));
      await outDir.create(recursive: true);
      final file = File(
        p.join(
          outDir.path,
          'personal_phone_app_export_${DateTime.now().millisecondsSinceEpoch}.json',
        ),
      );
      await file.writeAsString(const JsonEncoder.withIndent('  ').convert(dump));
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Exported to ${file.path}')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Export failed: $e')),
      );
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PlayfulCard(
      onTap: _exporting ? null : _exportAll,
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          const Icon(Icons.file_download_outlined),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              _exporting
                  ? 'Exporting all data...'
                  : 'One-button export of all data (JSON file)',
            ),
          ),
          const Icon(Icons.chevron_right_rounded),
        ],
      ),
    );
  }
}

class _AiKeySettingsCard extends StatefulWidget {
  const _AiKeySettingsCard();

  @override
  State<_AiKeySettingsCard> createState() => _AiKeySettingsCardState();
}

class _AiKeySettingsCardState extends State<_AiKeySettingsCard> {
  final AiClient _aiClient = AiClient();
  bool _hasKey = false;

  @override
  void initState() {
    super.initState();
    _aiClient.hasApiKey().then((v) {
      if (mounted) setState(() => _hasKey = v);
    });
  }

  Future<void> _editKey() async {
    final ctrl = TextEditingController();
    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('AI API Key'),
        content: TextField(
          controller: ctrl,
          obscureText: true,
          decoration: const InputDecoration(
            labelText: 'Gemini API key (stored in Keystore)',
            hintText: 'Leave empty to clear',
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Save')),
        ],
      ),
    );
    if (saved == true) {
      await _aiClient.saveApiKey(ctrl.text);
      final has = await _aiClient.hasApiKey();
      if (mounted) setState(() => _hasKey = has);
    }
    ctrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PlayfulCard(
      onTap: _editKey,
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          const Icon(Icons.vpn_key_outlined),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('API key (flutter_secure_storage)'),
                Text(
                  _hasKey
                      ? 'Configured · Crisis check always runs first'
                      : 'Not set · All AI calls stay disabled',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded),
        ],
      ),
    );
  }
}
