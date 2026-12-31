import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:personal_phone_app/core/database/app_database.dart';
import 'package:personal_phone_app/core/database/entries_repository.dart';
import 'package:personal_phone_app/core/database/workouts_repository.dart';
import 'package:personal_phone_app/features/capture/journal_screen.dart';
import 'package:personal_phone_app/features/tasks/today_screen.dart';
import 'package:personal_phone_app/features/workout/exercise_plan_service.dart';

void main() {
  setUp(() {
    const usageChannel = MethodChannel('personal_phone_app/usage_stats');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(usageChannel, (call) async => false);
  });

  tearDown(() {
    const usageChannel = MethodChannel('personal_phone_app/usage_stats');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(usageChannel, null);
  });

  testWidgets('Journal composer displays text, voice, camera, and gallery controls',
      (tester) async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: JournalScreen(
            repository: EntriesRepository(db),
            database: db,
            workoutsRepository: WorkoutsRepository(db),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byHintText('Write a note...'), findsOneWidget);
    expect(find.byTooltip('Hold to record voice note'), findsOneWidget);
    expect(find.byTooltip('Take photo'), findsOneWidget);
    expect(find.byTooltip('Pick photo from gallery'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
  });

  testWidgets('Today screen shows the day\'s exercise blocks with exact times',
      (tester) async {
    final raw = File('assets/exercise_week.json').readAsStringSync();
    final plan = ExerciseWeekPlan.parse(raw);
    final todayPlan = plan.forDate(DateTime.now());
    final db = AppDatabase.forTesting(NativeDatabase.memory());

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TodayScreen(
            database: db,
            entriesRepository: EntriesRepository(db),
            workoutsRepository: WorkoutsRepository(db),
            onNavigateTab: (_) {},
            exercisePlanLoader: () async => plan,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text("Today's exercise: ${todayPlan.title}"),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text("Today's exercise: ${todayPlan.title}"), findsOneWidget);
    for (final block in todayPlan.blocks) {
      expect(find.text(block.title), findsOneWidget);
      if (block.minutes > 0) {
        expect(find.text('${block.minutes} min'), findsWidgets);
      }
    }

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
  });
}

extension _FinderExt on CommonFinders {
  Finder byHintText(String hint) => find.byWidgetPredicate(
        (w) => w is TextField && w.decoration?.hintText == hint,
      );
}
