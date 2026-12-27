import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:drift/native.dart';
import 'package:material_ui/material_ui.dart';
import 'package:personal_phone_app/core/database/app_database.dart';
import 'package:personal_phone_app/core/database/entries_repository.dart';
import 'package:personal_phone_app/features/wellbeing/today_screen_time.dart';

const _channel = MethodChannel('personal_phone_app/usage_stats');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'shows permission setup and opens Android Usage Access settings',
    (tester) async {
      var settingsOpened = false;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(_channel, (call) async {
            if (call.method == 'hasUsageAccess') return false;
            if (call.method == 'openUsageAccessSettings') {
              settingsOpened = true;
              return null;
            }
            return null;
          });
      addTearDown(
        () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(_channel, null),
      );
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);
      await tester.pumpWidget(
        MaterialApp(
          home: TodayScreenTime(
            database: db,
            entries: const [],
            entriesRepository: EntriesRepository(db),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Usage Access is off'), findsOneWidget);
      await tester.tap(find.text('Open Usage Access settings'));
      await tester.pump();
      expect(settingsOpened, isTrue);
    },
  );

  testWidgets('shows real channel results and expands app usage inline', (
    tester,
  ) async {
    final start = DateTime.now().subtract(const Duration(hours: 3));
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_channel, (call) async {
          if (call.method == 'hasUsageAccess') return true;
          if (call.method == 'getDailyUsage') {
            return {
              'apps': [
                {
                  'packageName': 'com.instagram.android',
                  'name': 'Instagram',
                  'iconBase64': '',
                },
                {
                  'packageName': 'com.google.android.youtube',
                  'name': 'YouTube',
                  'iconBase64': '',
                },
              ],
              'events': [
                {
                  'at': start.millisecondsSinceEpoch,
                  'packageName': 'com.instagram.android',
                  'type': 1,
                },
                {
                  'at': start
                      .add(const Duration(hours: 2))
                      .millisecondsSinceEpoch,
                  'packageName': 'com.instagram.android',
                  'type': 2,
                },
                {
                  'at': start
                      .add(const Duration(hours: 2))
                      .millisecondsSinceEpoch,
                  'packageName': 'com.google.android.youtube',
                  'type': 1,
                },
                {
                  'at': start
                      .add(const Duration(hours: 3))
                      .millisecondsSinceEpoch,
                  'packageName': 'com.google.android.youtube',
                  'type': 2,
                },
              ],
            };
          }
          return null;
        });
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(_channel, null),
    );
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: TodayScreenTime(
              database: db,
              entries: const [],
              entriesRepository: EntriesRepository(db),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('3h 0m'), findsOneWidget);
    expect(find.text('Instagram'), findsOneWidget);
    expect(find.text('YouTube'), findsOneWidget);
    await tester.tap(find.text('Instagram'));
    await tester.pumpAndSettle();
    expect(find.text('Usage details: 2h 0m total'), findsOneWidget);
    expect(find.text("Today's hourly usage"), findsOneWidget);
    expect(
      find.textContaining('Shows how much time you spent using this app'),
      findsOneWidget,
    );
    await tester.tap(find.text('Daily'));
    await tester.pumpAndSettle();
    expect(find.text('Daily usage · last 7 days'), findsOneWidget);
    await tester.tap(find.text('Hourly'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Refresh usage'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Refresh usage'));
    await tester.pumpAndSettle();
    expect(find.text('3h 0m'), findsOneWidget);
    expect(find.text('Usage details: 2h 0m total'), findsOneWidget);
    await tester.ensureVisible(find.text('Instagram'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Instagram'));
    await tester.pumpAndSettle();
    expect(find.text("Today's hourly usage"), findsNothing);
  });
}
