import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:personal_phone_app/core/database/app_database.dart';
import 'package:personal_phone_app/features/expenses/expenses_screen.dart';

void main() {
  testWidgets('amount and description fields remain readable on a phone viewport', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    await tester.pumpWidget(MaterialApp(home: ExpensesScreen(database: db)));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Add expense'));
    await tester.pumpAndSettle();
    final amount = find.byType(TextField).first;
    final description = find.byType(TextField).at(1);
    expect(tester.getSize(amount).height, greaterThanOrEqualTo(48));
    expect(tester.getSize(amount).width, greaterThan(250));
    expect(tester.getTopLeft(description).dy - tester.getBottomLeft(amount).dy, greaterThanOrEqualTo(10));
  });
}
