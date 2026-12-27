import 'package:drift/native.dart';
import 'package:drift/drift.dart' show Variable;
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

  testWidgets('routine and exercise ordering persist after reopening', (
    tester,
  ) async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    final workouts = WorkoutsRepository(db);
    addTearDown(db.close);
    await db.customStatement(
      'INSERT INTO workout_routines(id,name,activity_type,created_at,sort_order) VALUES(?,?,?,?,?)',
      ['routine-second', 'Mobility', 'Mobility', 2, 1],
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: GuidedWorkoutsScreen(database: db, workoutsRepository: workouts),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Move routine up').last);
    await tester.pumpAndSettle();
    var routines = await db
        .customSelect('SELECT name FROM workout_routines ORDER BY sort_order')
        .get();
    expect(routines.first.read<String>('name'), 'Mobility');

    final routineId = await db
        .customSelect(
          "SELECT id FROM workout_routines WHERE name='Quick strength'",
        )
        .getSingle();
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: RoutineExercisesScreen(
          database: db,
          routineId: routineId.read<String>('id'),
          routineName: 'Quick strength',
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Move exercise down').first);
    await tester.pumpAndSettle();
    final exercises = await db
        .customSelect(
          'SELECT name FROM routine_exercises WHERE routine_id=? ORDER BY position',
          variables: [Variable<String>(routineId.read<String>('id'))],
        )
        .get();
    expect(exercises.first.read<String>('name'), 'Incline push-ups');
  });
}
