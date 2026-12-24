import 'package:material_ui/material_ui.dart';

import 'app_shell.dart';
import 'core/database/app_database.dart';
import 'core/database/entries_repository.dart';
import 'core/lock/biometric_auth_service.dart';
import 'core/lock/lock_controller.dart';
import 'core/lock/lock_screen.dart';
import 'core/theme/app_theme.dart';

/// Root widget coordinating theming, lock lifecycle, and encrypted DB startup.
class PersonalPhoneApp extends StatefulWidget {
  const PersonalPhoneApp({
    super.key,
    this.authProvider,
    this.databaseOpener,
  });

  final AuthProvider? authProvider;
  final Future<AppDatabase> Function()? databaseOpener;

  @override
  State<PersonalPhoneApp> createState() => _PersonalPhoneAppState();
}

class _PersonalPhoneAppState extends State<PersonalPhoneApp>
    with WidgetsBindingObserver {
  late final LockController _lockController;
  AppDatabase? _database;
  EntriesRepository? _repository;
  String? _startupError;
  bool _isOpeningDb = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _lockController = LockController(
      authProvider: widget.authProvider ?? BiometricAuthService(),
    )..addListener(_onLockStateChanged);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _lockController.unlock();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _lockController
      ..removeListener(_onLockStateChanged)
      ..dispose();
    _database?.close();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _lockController.handleLifecycleState(state);
  }

  void _onLockStateChanged() {
    if (!mounted) return;
    setState(() {});
    if (!_lockController.isLocked && _database == null && !_isOpeningDb) {
      _openDatabase();
    }
  }

  Future<void> _openDatabase() async {
    setState(() {
      _isOpeningDb = true;
      _startupError = null;
    });

    try {
      final opener = widget.databaseOpener ?? AppDatabase.openEncrypted;
      final db = await opener();
      if (!mounted) {
        await db.close();
        return;
      }
      setState(() {
        _database = db;
        _repository = EntriesRepository(db);
        _isOpeningDb = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _startupError = '$e';
        _isOpeningDb = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Personal Phone App',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: ThemeMode.system,
      home: _buildHome(),
    );
  }

  Widget _buildHome() {
    if (_lockController.isLocked) {
      return LockScreen(controller: _lockController);
    }

    if (_startupError != null) {
      return _StartupErrorScreen(
        error: _startupError!,
        onRetry: _openDatabase,
      );
    }

    final repository = _repository;
    if (repository == null) {
      return const Scaffold(
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 16),
              Text('Opening encrypted storage...'),
            ],
          ),
        ),
      );
    }

    return AppShell(
      repository: repository,
      onLockNow: _lockController.lockNow,
    );
  }
}

class _StartupErrorScreen extends StatelessWidget {
  const _StartupErrorScreen({
    required this.error,
    required this.onRetry,
  });

  final String error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.error_outline_rounded,
                  size: 44,
                  color: theme.colorScheme.error,
                ),
                const SizedBox(height: 14),
                Text(
                  'Encrypted storage could not be opened',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  error,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 20),
                FilledButton(
                  onPressed: onRetry,
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
