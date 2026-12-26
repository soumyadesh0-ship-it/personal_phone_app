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
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_channel, (call) async {
          if (call.method == 'hasUsageAccess') return true;
          if (call.method == 'getDailyUsage') {
            return [
              {
                'packageName': 'com.instagram.android',
                'name': 'Instagram',
                'usageMs': 7200000,
                'iconBase64': '',
                'hourlyMs': List<int>.generate(
                  24,
                  (i) => i == 15 ? 1800000 : 0,
                ),
                'timeline': [
                  {'at': 1798282800000, 'label': 'App opened'},
                  {'at': 1798286400000, 'label': 'App left foreground'},
                ],
              },
              {
                'packageName': 'com.google.android.youtube',
                'name': 'YouTube',
                'usageMs': 3600000,
                'iconBase64': '',
                'hourlyMs': List<int>.generate(
                  24,
                  (i) => i == 18 ? 2400000 : 0,
                ),
              },
            ];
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
    expect(find.text('Hourly usage'), findsOneWidget);
    expect(find.text('Available usage events'), findsOneWidget);
    expect(find.textContaining('App opened'), findsOneWidget);
    expect(find.textContaining('Daily comparison unavailable'), findsOneWidget);
    await tester.tap(find.text('Instagram'));
    await tester.pumpAndSettle();
    expect(find.text('Hourly usage'), findsNothing);
  });
}
