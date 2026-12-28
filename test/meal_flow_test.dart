import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:myfit/app/app_state.dart';
import 'package:myfit/data/db/app_database.dart';
import 'package:myfit/data/models/enums.dart';
import 'package:myfit/main.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('logging lunch updates today intake', (tester) async {
    final db = AppDatabase(NativeDatabase.memory());
    final state = await AppState.bootstrap(
      database: db,
      enableNotifications: false,
    );
    await state.saveSettings(
      state.currentSettings.copyWith(hasCompletedOnboarding: true),
    );

    await tester.pumpWidget(MyFitApp(state: state));
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(NavigationDestination, '饮食'));
    await tester.pumpAndSettle();
    final lunchRow = find.ancestor(
      of: find.text('午餐'),
      matching: find.byType(Row),
    );
    await tester.tap(find.descendant(of: lunchRow, matching: find.text('记录')));
    await tester.pumpAndSettle();

    await tester.tap(find.text('米饭').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('加入本餐'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('保存'));
    await tester.pumpAndSettle();

    expect(find.textContaining('米饭'), findsWidgets);

    await tester.tap(find.widgetWithText(NavigationDestination, '今日'));
    await tester.pumpAndSettle();
    final summary = await state.today.load(DateTime.now());
    expect(summary.intakeKcal, greaterThan(0));
    expect(
      summary.meals.firstWhere((meal) => meal.mealType == MealType.lunch).items,
      isNotEmpty,
    );

    await db.close();
  });
}
