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
    await tester.tap(find.text('Set 1').first);
    await tester.pumpAndSettle();
    expect(find.textContaining('1 sets ·'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Log Workout for Today'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Log Workout for Today'));
    await tester.pumpAndSettle();
    expect((await workouts.getAllWorkouts()).length, 1);
    expect(find.text('Workout logged'), findsOneWidget);
    await tester.pump();
    expect((await workouts.getAllWorkouts()).length, 1);
  });
}
