import 'package:material_ui/material_ui.dart';

import '../../core/database/app_database.dart';
import '../../core/theme/app_palette.dart';
import '../../core/widgets/playful_widgets.dart';
import '../../core/database/local_backup_service.dart';

class BackupRestoreScreen extends StatefulWidget {
  const BackupRestoreScreen({super.key, required this.database});
  final AppDatabase database;

  @override
  State<BackupRestoreScreen> createState() => _BackupRestoreScreenState();
}

class _BackupRestoreScreenState extends State<BackupRestoreScreen> {
  late final LocalBackupService _backup = LocalBackupService(widget.database);
  final TextEditingController _password = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    final password = _password.text;
    if (password.length < 10) {
      _message('Use a backup password of at least 10 characters.');
      return;
    }
    setState(() => _busy = true);
    try {
      await _backup.createBackup(password);
      _message('Encrypted backup saved to the location you selected.');
    } catch (error) {
      _message('Backup was not created: $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _restore() async {
    if (_password.text.length < 10) {
      _message('Enter the backup password (at least 10 characters).');
      return;
    }
    setState(() => _busy = true);
    PreparedBackupRestore? prepared;
    try {
      prepared = await _backup.prepareRestore(_password.text);
      if (!mounted) return;
      final audioCount = prepared.audio.length;
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Replace current app data?'),
          content: Text(
            'The backup passed its password and integrity checks and contains $audioCount voice recording(s). Restoring replaces the app database. Continue only if this is the data you want to keep.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Replace data'),
            ),
          ],
        ),
      );
      if (confirmed != true) return;
      await _backup.restore(prepared);
      if (mounted) _message('Backup restored successfully.');
    } catch (error) {
      if (mounted) {
        _message('Restore failed. Current database data was preserved: $error');
      }
    } finally {
      if (prepared != null) await _backup.cleanup(prepared);
      if (mounted) setState(() => _busy = false);
    }
  }

  void _message(String value) {
    if (mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(value)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Encrypted backup')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          PlayfulCard(
            color: AppPalette.softTint(AppPalette.lavender, theme.brightness),
            padding: const EdgeInsets.all(18),
            child: const Text(
              'Backups are created only when you ask. They are encrypted with a password before being saved to the file location you choose. Keep the password safe; it cannot be recovered.',
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _password,
            obscureText: true,
            autocorrect: false,
            enableSuggestions: false,
            decoration: const InputDecoration(
              labelText: 'Backup password',
              helperText: 'At least 10 characters. Never saved by this app.',
            ),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _busy ? null : _create,
            icon: const Icon(Icons.lock_outline_rounded),
            label: const Text('Create encrypted backup'),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: _busy ? null : _restore,
            icon: const Icon(Icons.restore_rounded),
            label: const Text('Choose and restore backup'),
          ),
          if (_busy)
            const Padding(
              padding: EdgeInsets.only(top: 18),
              child: LinearProgressIndicator(),
            ),
          const SizedBox(height: 18),
          Text(
            'A backup contains the current database and associated voice recordings. Restore first validates the password, archive, app schema and audio files. Current data changes only after you confirm and the replacement transaction begins.',
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}
