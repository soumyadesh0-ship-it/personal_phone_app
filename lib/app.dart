import 'package:material_ui/material_ui.dart';

import 'app_shell.dart';
import 'features/capture/audio_storage_migration.dart';
import 'features/capture/voice_journal_service.dart';
import 'core/database/app_database.dart';
import 'core/database/entries_repository.dart';
import 'core/database/workouts_repository.dart';
import 'core/lock/biometric_auth_service.dart';
import 'core/lock/lock_controller.dart';
import 'core/lock/lock_screen.dart';
import 'core/theme/app_palette.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/theme_controller.dart';
import 'core/widgets/mood_character.dart';
import 'core/widgets/playful_widgets.dart';

/// Root widget coordinating theming, lock lifecycle, and encrypted DB startup.
class PersonalPhoneApp extends StatefulWidget {
  const PersonalPhoneApp({
    super.key,
    this.authProvider,
    this.databaseOpener,
    this.themeStore,
  });

  final AuthProvider? authProvider;
  final Future<AppDatabase> Function()? databaseOpener;
  final ThemePreferenceStore? themeStore;

  @override
  State<PersonalPhoneApp> createState() => _PersonalPhoneAppState();
}

class _PersonalPhoneAppState extends State<PersonalPhoneApp>
    with WidgetsBindingObserver {
  late final LockController _lockController;
  late final ThemeController _themeController;
  AppDatabase? _database;
  EntriesRepository? _repository;
  WorkoutsRepository? _workoutsRepository;
  String? _startupError;
  bool _isOpeningDb = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _themeController = ThemeController(store: widget.themeStore)
      ..addListener(_onThemeChanged);
    _themeController.loadPreference();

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
    _themeController
      ..removeListener(_onThemeChanged)
      ..dispose();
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

  void _onThemeChanged() {
    if (!mounted) return;
    setState(() {});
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
      if (widget.databaseOpener == null) {
        await AudioStorageMigration(
          EntriesRepository(db),
          VoiceJournalService(),
        ).migrateLegacyRecordings();
      }
      if (!mounted) {
        await db.close();
        return;
      }
      setState(() {
        _database = db;
        _repository = EntriesRepository(db);
        _workoutsRepository = WorkoutsRepository(db);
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
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: _themeController.themeMode,
      home: _buildHome(),
    );
  }

  Widget _buildHome() {
    if (_lockController.isLocked) {
      return LockScreen(controller: _lockController);
    }

    if (_startupError != null) {
      return _StartupErrorScreen(error: _startupError!, onRetry: _openDatabase);
    }

    final repository = _repository;
    final workoutsRepository = _workoutsRepository;
    if (repository == null || workoutsRepository == null) {
      return const _OpeningStorageScreen();
    }

    return AppShell(
      database: _database!,
      repository: repository,
      workoutsRepository: workoutsRepository,
      themeController: _themeController,
      onLockNow: _lockController.lockNow,
    );
  }
}

class _OpeningStorageScreen extends StatelessWidget {
  const _OpeningStorageScreen();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = AppColors.of(context);

    return Scaffold(
      backgroundColor: palette.canvas,
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const MoodCharacter(kind: CharacterKind.calmSquircle, size: 74),
              const SizedBox(height: 20),
              SizedBox(
                width: 28,
                height: 28,
                child: CircularProgressIndicator(
                  strokeWidth: 3,
                  color: theme.colorScheme.primary,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Opening encrypted storage...',
                style: theme.textTheme.titleMedium,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StartupErrorScreen extends StatelessWidget {
  const _StartupErrorScreen({required this.error, required this.onRetry});

  final String error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = AppColors.of(context);

    return Scaffold(
      backgroundColor: palette.canvas,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: PlayfulCard(
                color: AppPalette.softTint(AppPalette.coral, theme.brightness),
                borderColor: AppPalette.coral,
                padding: const EdgeInsets.all(24),
                radius: 28,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const MoodCharacter(
                      kind: CharacterKind.focusedTriangle,
                      size: 68,
                      color: AppPalette.coral,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Encrypted storage could not be opened',
                      style: theme.textTheme.titleLarge,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      error,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: palette.inkMuted,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 20),
                    PillActionButton(
                      label: 'Try again',
                      icon: Icons.refresh_rounded,
                      onPressed: onRetry,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
