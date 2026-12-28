import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'app/app_state.dart';
import 'app/shell.dart';
import 'app/theme.dart';
import 'features/onboarding/onboarding_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final state = await AppState.bootstrap();
  runApp(MyFitApp(state: state));
}

class MyFitApp extends StatelessWidget {
  const MyFitApp({super.key, required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider.value(
      value: state,
      child: MaterialApp(
        title: 'myfit',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        locale: const Locale('zh', 'CN'),
        supportedLocales: const [Locale('zh', 'CN')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: Consumer<AppState>(
          builder: (context, appState, _) {
            if (!appState.currentSettings.hasCompletedOnboarding) {
              return const OnboardingPage();
            }
            return const AppShell();
          },
        ),
      ),
    );
  }
}
