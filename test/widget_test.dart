import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:myfit/app/app_state.dart';
import 'package:myfit/data/db/app_database.dart';
import 'package:myfit/main.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('opens four tabs after skipping onboarding', (tester) async {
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

    expect(find.text('今日'), findsWidgets);
    expect(find.text('锻炼'), findsWidgets);
    expect(find.text('饮食'), findsWidgets);
    expect(find.text('我的'), findsWidgets);
    expect(find.text('记一餐'), findsOneWidget);

    await tester.tap(find.widgetWithText(NavigationDestination, '饮食'));
    await tester.pumpAndSettle();
    expect(find.text('今日摄入'), findsOneWidget);
    expect(find.text('早餐'), findsWidgets);

    await tester.tap(find.widgetWithText(NavigationDestination, '锻炼'));
    await tester.pumpAndSettle();
    expect(find.text('开始锻炼'), findsOneWidget);

    await tester.tap(find.widgetWithText(NavigationDestination, '我的'));
    await tester.pumpAndSettle();
    expect(find.text('记体重'), findsWidgets);

    await db.close();
  });
}
