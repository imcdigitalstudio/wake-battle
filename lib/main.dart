import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'app_state.dart';
import 'screens/home_screen.dart';
import 'screens/welcome_screen.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle.dark);
  final app = await AppState.load();
  runApp(LabelLightApp(app: app));
  app.startStore();
}

class LabelLightApp extends StatelessWidget {
  const LabelLightApp({super.key, required this.app});
  final AppState app;

  @override
  Widget build(BuildContext context) {
    return AppScope(
      app: app,
      child: MaterialApp(
        title: 'LabelLight',
        debugShowCheckedModeBanner: false,
        theme: PP.theme(),
        home: ListenableBuilder(
          listenable: app,
          builder: (context, _) => app.store.onboarded ? const HomeScreen() : const WelcomeScreen(),
        ),
      ),
    );
  }
}
