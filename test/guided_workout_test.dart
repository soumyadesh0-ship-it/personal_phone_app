import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:personal_phone_app/core/database/app_database.dart';
import 'package:personal_phone_app/core/database/workouts_repository.dart';
import 'package:personal_phone_app/core/theme/app_theme.dart';
import 'package:personal_phone_app/features/workout/guided_workout_screen.dart';

void main() {
  testWidgets('guided sets log one workout and prevent a duplicate tap', (
    tester,
  ) async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    final workouts = WorkoutsRepository(db);
    addTearDown(db.close);
    await db.customStatement(
      "DELETE FROM routine_exercises WHERE name != 'Bodyweight squats'",
    );
    await db.customStatement(
      "UPDATE routine_exercises SET set_count=1,reps_per_set=8 WHERE name='Bodyweight squats'",
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: GuidedWorkoutsScreen(database: db, workoutsRepository: workouts),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Start').first);
    await tester.pumpAndSettle();
    expect(find.text('Bodyweight squats'), findsOneWidget);
    await tester.tap(find.byType(Checkbox).first);
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 20));
    expect((await workouts.getAllWorkouts()).length, 1);
    expect(find.text('Workout saved for today.').first, findsOneWidget);
    expect((await workouts.getAllWorkouts()).length, 1);
  });

  testWidgets(
    'each set timer pauses, resumes and finishes without completing the set',
    (tester) async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      final workouts = WorkoutsRepository(db);
      addTearDown(db.close);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: GuidedWorkoutsScreen(
            database: db,
            workoutsRepository: workouts,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Start').first);
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Start set timer').first);
      await tester.pump();
      expect(find.byTooltip('Pause set timer'), findsOneWidget);
      await tester.tap(find.byTooltip('Pause set timer').first);
      await tester.pump();
      expect(find.byTooltip('Resume set timer'), findsOneWidget);
      await tester.tap(find.byTooltip('Finish set timer').first);
      await tester.pump();
      expect(find.byTooltip('Timer finished').first, findsOneWidget);
      expect((await workouts.getAllWorkouts()), isEmpty);
      expect(
        tester.widget<Checkbox>(find.byType(Checkbox).first).value,
        isFalse,
      );
    },
  );

  testWidgets('unfinished set progress is restored when reopening a routine', (
    tester,
  ) async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    final workouts = WorkoutsRepository(db);
    addTearDown(db.close);
    await db.customStatement(
      "DELETE FROM routine_exercises WHERE name != 'Bodyweight squats'",
    );
    await db.customStatement(
      "UPDATE routine_exercises SET set_count=2 WHERE name='Bodyweight squats'",
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: GuidedWorkoutsScreen(database: db, workoutsRepository: workouts),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Start').first);
    await tester.pumpAndSettle();
    await tester.tap(find.byType(Checkbox).first);
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Start').first);
    await tester.pumpAndSettle();
    expect(tester.widget<Checkbox>(find.byType(Checkbox).first).value, isTrue);
    expect((await workouts.getAllWorkouts()), isEmpty);
  });
}
