import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'app_state.dart';
import 'screens/home_screen.dart';
import 'screens/onboarding_screen.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle.dark);
  final app = await AppState.load();
  runApp(SpoonlyApp(app: app));
  app.startStore();
}

class SpoonlyApp extends StatelessWidget {
  const SpoonlyApp({super.key, required this.app, this.home});
  final AppState app;

  /// Tests and store pictures can open a screen directly.
  final Widget? home;

  @override
  Widget build(BuildContext context) {
    return AppScope(
      app: app,
      child: MaterialApp(
        title: 'Spoonly',
        debugShowCheckedModeBanner: false,
        theme: SP.theme(),
        home: home ??
            ListenableBuilder(
              listenable: app,
              builder: (context, _) => app.store.onboarded ? const HomeScreen() : const OnboardingScreen(),
            ),
      ),
    );
  }
}
