import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../features/diet/diet_pages.dart';
import '../features/me/me_page.dart';
import '../features/today/today_page.dart';
import '../features/workout/workout_pages.dart';
import 'app_state.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      context.read<AppState>().resyncReminders();
      context.read<AppState>().bump();
    }
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    return Scaffold(
      body: IndexedStack(
        index: appState.tabIndex,
        children: const [
          TodayPage(),
          WorkoutHomePage(),
          DietHomePage(),
          MePage(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: appState.tabIndex,
        onDestinationSelected: appState.setTab,
        destinations: const [
          NavigationDestination(icon: Icon(Icons.today_outlined), label: '今日'),
          NavigationDestination(icon: Icon(Icons.fitness_center), label: '锻炼'),
          NavigationDestination(icon: Icon(Icons.restaurant_outlined), label: '饮食'),
          NavigationDestination(icon: Icon(Icons.person_outline), label: '我的'),
        ],
      ),
    );
  }
}
