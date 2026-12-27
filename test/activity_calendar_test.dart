import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:personal_phone_app/core/database/app_database.dart';
import 'package:personal_phone_app/core/database/entries_repository.dart';
import 'package:personal_phone_app/core/database/workouts_repository.dart';
import 'package:personal_phone_app/core/theme/app_theme.dart';
import 'package:personal_phone_app/features/calendar/activity_calendar_screen.dart';

void main() {
  testWidgets(
    'calendar aggregates existing entries, workouts, activities, mood and expenses',
    (tester) async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);
      final entries = EntriesRepository(db);
      final workouts = WorkoutsRepository(db);
      final now = DateTime.now();
      final start = DateTime(now.year, now.month, now.day, 9);
      await entries.addTextEntry(
        transcript: 'Saved thought for today',
        createdAt: start,
      );
      await workouts.addWorkout(
        name: 'Strength',
        activityType: 'Strength',
        workoutDate: start,
        durationMinutes: 20,
      );
      await db.customStatement(
        'INSERT INTO activity_sessions(id,activity_id,started_at,ended_at,duration_seconds,notes) VALUES(?,?,?,?,?,?)',
        [
          'session-1',
          '11111111-1111-4111-8111-111111111111',
          start.millisecondsSinceEpoch,
          start.add(const Duration(minutes: 20)).millisecondsSinceEpoch,
          1200,
          '',
        ],
      );
      final day = DateTime(now.year, now.month, now.day).millisecondsSinceEpoch;
      await db.customStatement(
        'INSERT INTO daily_moods(id,mood_date,mood,notes,updated_at) VALUES(?,?,?,?,?)',
        ['mood-1', day, 'Calm', 'Walked outside', start.millisecondsSinceEpoch],
      );
      await db.customStatement(
        'INSERT INTO expenses(id,expense_date,amount_minor,description,category,kind,created_at) VALUES(?,?,?,?,?,?,?)',
        [
          'expense-1',
          day,
          1250,
          'Lunch',
          'Food and groceries',
          'Needs',
          start.millisecondsSinceEpoch,
        ],
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: ActivityCalendarScreen(
            database: db,
            entriesRepository: entries,
            workoutsRepository: workouts,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Saved thought for today'), findsOneWidget);
      expect(find.text('Strength'), findsOneWidget);
      expect(find.text('Drawing and sketching'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Calm'),
        120,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Calm'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Lunch'),
        120,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Lunch'), findsOneWidget);
    },
  );
}
