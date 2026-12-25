import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:personal_phone_app/app.dart';
import 'package:personal_phone_app/core/database/app_database.dart';
import 'package:personal_phone_app/core/lock/biometric_auth_service.dart';
import 'package:personal_phone_app/core/theme/theme_controller.dart';

class _AlwaysAllowAuth implements AuthProvider {
  @override
  Future<AuthOutcome> authenticate() async =>
      const AuthOutcome(status: AuthStatus.authenticated);
}

class _MemoryThemeStore implements ThemePreferenceStore {
  ThemeMode mode = ThemeMode.system;

  @override
  Future<ThemeMode> load() async => mode;

  @override
  Future<void> save(ThemeMode mode) async {
    this.mode = mode;
  }
}

void main() {
  testWidgets('unlocks, saves a text entry in Capture, and shows it in Journal',
      (WidgetTester tester) async {
    final themeStore = _MemoryThemeStore();
    await tester.pumpWidget(
      PersonalPhoneApp(
        authProvider: _AlwaysAllowAuth(),
        themeStore: themeStore,
        databaseOpener: () async =>
            AppDatabase.forTesting(NativeDatabase.memory()),
      ),
    );

    // Wait for initial unlock callback + in-memory DB setup.
    await tester.pumpAndSettle();

    // 5-tab navigation shell is visible and defaults to Capture.
    expect(find.text('Write a thought'), findsOneWidget);
    expect(find.text('Today'), findsOneWidget);
    expect(find.text('Capture'), findsWidgets);
    expect(find.text('Journal'), findsOneWidget);
    expect(find.text('Analysis'), findsOneWidget);
    expect(find.text('Workout'), findsOneWidget);

    // Save a text entry with a tag.
    await tester.enterText(
      find.byType(TextField).first,
      'Finished reading the M1 architecture.',
    );
    await tester.tap(find.text('Study'));
    await tester.pump();
    await tester.ensureVisible(find.text('Save Entry'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save Entry'));
    await tester.pumpAndSettle();

    // Switch to Journal tab and confirm the entry is loaded from DB.
    await tester.tap(find.text('Journal'));
    await tester.pumpAndSettle();

    expect(find.text('1 entry saved locally'), findsOneWidget);
    expect(find.text('Finished reading the M1 architecture.'), findsOneWidget);
    expect(find.text('Study'), findsOneWidget);

    // Open Settings and switch theme to Dark, confirming persistence.
    await tester.tap(find.byTooltip('Settings & appearance'));
    await tester.pumpAndSettle();

    expect(find.text('Appearance'), findsOneWidget);
    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();
    expect(themeStore.mode, ThemeMode.dark);

    // Verify MaterialApp switched to dark themeMode.
    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.themeMode, ThemeMode.dark);

    // Unmount widget tree and flush Drift's zero-duration stream cleanup timer.
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
  });

  testWidgets('renders redesigned Lock screen before unlocking',
      (WidgetTester tester) async {
    final controllerStore = _MemoryThemeStore()..mode = ThemeMode.light;
    await tester.pumpWidget(
      PersonalPhoneApp(
        authProvider: _LockedAuth(),
        themeStore: controllerStore,
        databaseOpener: () async =>
            AppDatabase.forTesting(NativeDatabase.memory()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Unlock my space'), findsOneWidget);
    expect(find.text('Private · On-device encrypted'), findsOneWidget);
  });
}

class _LockedAuth implements AuthProvider {
  @override
  Future<AuthOutcome> authenticate() async => const AuthOutcome(
        status: AuthStatus.cancelled,
        message: 'Tap Unlock to try again.',
      );
}
