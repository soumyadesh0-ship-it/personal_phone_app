import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:personal_phone_app/app.dart';
import 'package:personal_phone_app/core/database/app_database.dart';
import 'package:personal_phone_app/core/lock/biometric_auth_service.dart';

class _AlwaysAllowAuth implements AuthProvider {
  @override
  Future<AuthOutcome> authenticate() async =>
      const AuthOutcome(status: AuthStatus.authenticated);
}

void main() {
  testWidgets('unlocks, saves a text entry in Capture, and shows it in Journal',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      PersonalPhoneApp(
        authProvider: _AlwaysAllowAuth(),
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

    // Unmount widget tree and flush Drift's zero-duration stream cleanup timer.
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
  });
}
