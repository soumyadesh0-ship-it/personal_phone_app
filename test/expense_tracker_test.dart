import 'package:flutter_test/flutter_test.dart';
import 'package:drift/drift.dart' show Variable;
import 'package:drift/native.dart';
import 'package:personal_phone_app/core/database/app_database.dart';

void main() {
  test('expense totals and categories use local calendar boundaries', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day).millisecondsSinceEpoch;
    final tomorrow = DateTime(
      now.year,
      now.month,
      now.day + 1,
    ).millisecondsSinceEpoch;
    final yesterday = DateTime(
      now.year,
      now.month,
      now.day - 1,
    ).millisecondsSinceEpoch;
    final month = DateTime(now.year, now.month, 1).millisecondsSinceEpoch;
    final nextMonth = DateTime(
      now.year,
      now.month + 1,
      1,
    ).millisecondsSinceEpoch;
    await db.customStatement(
      'INSERT INTO expenses(id,expense_date,amount_minor,description,category,kind,created_at) VALUES(?,?,?,?,?,?,?)',
      ['e1', today, 1250, 'Lunch', 'Food and groceries', 'Needs', today],
    );
    await db.customStatement(
      'INSERT INTO expenses(id,expense_date,amount_minor,description,category,kind,created_at) VALUES(?,?,?,?,?,?,?)',
      ['e2', today, 2000, 'Movie', 'Entertainment', 'Wants', today],
    );
    await db.customStatement(
      'INSERT INTO expenses(id,expense_date,amount_minor,description,category,kind,created_at) VALUES(?,?,?,?,?,?,?)',
      ['e3', yesterday, 1000, 'Bus', 'Transport', 'Needs', yesterday],
    );
    final totals = await db
        .customSelect(
          'SELECT COALESCE(SUM(CASE WHEN expense_date >= ? AND expense_date < ? THEN amount_minor ELSE 0 END),0) AS today, COALESCE(SUM(CASE WHEN expense_date >= ? AND expense_date < ? THEN amount_minor ELSE 0 END),0) AS month FROM expenses',
          variables: [
            Variable<int>(today),
            Variable<int>(tomorrow),
            Variable<int>(month),
            Variable<int>(nextMonth),
          ],
        )
        .getSingle();
    expect(totals.read<int>('today'), 3250);
    expect(totals.read<int>('month'), 4250);
    final needs = await db
        .customSelect(
          "SELECT SUM(amount_minor) AS total FROM expenses WHERE kind='Needs' AND expense_date >= ? AND expense_date < ?",
          variables: [Variable<int>(today), Variable<int>(tomorrow)],
        )
        .getSingle();
    expect(needs.read<int>('total'), 1250);
    final category = await db
        .customSelect(
          'SELECT SUM(amount_minor) AS total FROM expenses WHERE category=? AND expense_date >= ? AND expense_date < ?',
          variables: [
            Variable<String>('Food and groceries'),
            Variable<int>(today),
            Variable<int>(tomorrow),
          ],
        )
        .getSingle();
    expect(category.read<int>('total'), 1250);
  });
}
