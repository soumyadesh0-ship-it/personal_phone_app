import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:personal_phone_app/core/database/app_database.dart';
import 'package:personal_phone_app/core/database/entries_repository.dart';
import 'package:personal_phone_app/core/database/workouts_repository.dart';
import 'package:personal_phone_app/core/theme/app_theme.dart';
import 'package:personal_phone_app/features/search/global_search_screen.dart';

void main() {
  testWidgets('local search finds journal entries and expenses', (
    tester,
  ) async {
    final database = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(database.close);
    final entries = EntriesRepository(database);
    final workouts = WorkoutsRepository(database);
    await entries.addTextEntry(transcript: 'Needle journal phrase');
    await database.customStatement(
      'INSERT INTO expenses(id,expense_date,amount_minor,description,category,kind,notes,created_at) VALUES(?,?,?,?,?,?,?,?)',
      [
        'expense-search',
        DateTime.now().millisecondsSinceEpoch,
        925,
        'Market basket',
        'Groceries',
        'Needs',
        'needle receipt note',
        DateTime.now().millisecondsSinceEpoch,
      ],
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: GlobalSearchScreen(
          database: database,
          entriesRepository: entries,
          workoutsRepository: workouts,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'needle');
    await tester.pumpAndSettle();
    expect(find.text('Needle journal phrase'), findsOneWidget);
    expect(find.text('Market basket'), findsOneWidget);
    expect(find.text('Journal entry'), findsOneWidget);
    expect(find.text('Expense'), findsOneWidget);
  });
}
