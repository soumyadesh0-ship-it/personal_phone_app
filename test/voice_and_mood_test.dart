import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:personal_phone_app/core/database/app_database.dart';
import 'package:personal_phone_app/core/database/entries_repository.dart';
import 'package:personal_phone_app/core/theme/app_theme.dart';
import 'package:personal_phone_app/features/wellbeing/mood_tracker.dart';

void main() {
  test(
    'voice capture entry keeps its audio reference and transcript',
    () async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);
      final repository = EntriesRepository(db);

      final saved = await repository.addAudioEntry(
        transcript: '  A thought to revisit  ',
        mediaPath: '/private/voice/example.m4a',
        tags: ['creative'],
      );

      expect(saved.type, 'audio');
      expect(saved.transcript, 'A thought to revisit');
      expect(saved.mediaPath, '/private/voice/example.m4a');
      expect((await repository.getAllEntries()).single.id, saved.id);
      await repository.setAudioTranscriptionStatus(saved.id, 'unavailable');
      expect(
        await repository.getAudioTranscriptionStatus(saved.id),
        'unavailable',
      );
      await repository.setAudioTranscriptionStatus(saved.id, 'no_speech');
      expect(
        await repository.getAudioTranscriptionStatus(saved.id),
        'no_speech',
      );
    },
  );

  testWidgets('mood history displays saved records from earlier dates', (
    tester,
  ) async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final date = DateTime(2026, 12, 20);
    await db.customStatement(
      'INSERT INTO daily_moods(id,mood_date,mood,notes,updated_at) VALUES(?,?,?,?,?)',
      [
        'mood-history-1',
        date.millisecondsSinceEpoch,
        'Calm',
        'Walked outside',
        date.millisecondsSinceEpoch,
      ],
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: MoodHistoryScreen(database: db),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Mood history'), findsOneWidget);
    expect(find.text('Calm'), findsOneWidget);
    expect(find.text('Walked outside'), findsOneWidget);
  });
}
