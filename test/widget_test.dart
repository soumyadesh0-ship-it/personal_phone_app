import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/services.dart';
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

class _LockedAuth implements AuthProvider {
  @override
  Future<AuthOutcome> authenticate() async => const AuthOutcome(
    status: AuthStatus.cancelled,
    message: 'Tap Unlock to try again.',
  );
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
  testWidgets(
    'full M1–M3 flow: Today, Capture, Journal, Analysis, Workout, Settings',
    (WidgetTester tester) async {
      const usageChannel = MethodChannel('personal_phone_app/usage_stats');
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(usageChannel, (call) async => false);
      addTearDown(
        () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(usageChannel, null),
      );
      final themeStore = _MemoryThemeStore();
      await tester.pumpWidget(
        PersonalPhoneApp(
          authProvider: _AlwaysAllowAuth(),
          themeStore: themeStore,
          databaseOpener: () async =>
              AppDatabase.forTesting(NativeDatabase.memory()),
        ),
      );
      await tester.pumpAndSettle();

      // Opens on Today dashboard with all 5 tabs visible.
      expect(find.text('Capture a thought'), findsNothing);
      await tester.scrollUntilVisible(
        find.text('Screen time'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Screen time'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('How was your day?'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('How was your day?'), findsOneWidget);
      expect(find.text('Today'), findsWidgets);
      expect(find.text('Capture'), findsOneWidget);
      expect(find.text('Journal'), findsWidgets);
      expect(find.text('Analysis'), findsWidgets);
      expect(find.text('Workout'), findsOneWidget);

      // Go to Capture and save an entry with tag "Study".
      await tester.tap(find.text('Capture'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byType(TextField).first,
        'Finished reading the M2 and M3 architecture.',
      );
      await tester.tap(find.text('Study'));
      await tester.pump();
      await tester.ensureVisible(find.text('Save Entry'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save Entry'));
      await tester.pumpAndSettle();

      // Verify entry appears in Journal.
      await tester.tap(find.text('Journal'));
      await tester.pumpAndSettle();
      expect(find.text('1 entry saved locally'), findsOneWidget);
      expect(
        find.text('Finished reading the M2 and M3 architecture.'),
        findsOneWidget,
      );

      // Verify Analysis reflects the saved entry.
      await tester.tap(find.text('Analysis'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Entries & captures over time'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Entries & captures over time'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Most used: Study'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Most used: Study'), findsOneWidget);

      // Verify Workout logs a session and displays it in history.
      await tester.tap(find.text('Workout'));
      await tester.pumpAndSettle();
      expect(find.text('Log a workout'), findsOneWidget);
      await tester.tap(find.text('Log a workout'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, 'Push-up ladder');
      await tester.drag(
        find.byType(SingleChildScrollView),
        const Offset(0, -500),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Save Workout'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save Workout'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Push-up ladder'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Push-up ladder'), findsOneWidget);

      // Open Settings and switch theme to Dark, confirming persistence.
      await tester.tap(find.byTooltip('Settings & appearance'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Dark'));
      await tester.pumpAndSettle();
      expect(themeStore.mode, ThemeMode.dark);
      final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
      expect(app.themeMode, ThemeMode.dark);

      // Flush Drift's zero-duration stream cleanup timer.
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
    },
  );

  testWidgets('renders redesigned Lock screen before unlocking', (
    WidgetTester tester,
  ) async {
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
