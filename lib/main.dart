import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'catalog.dart';
import 'game_screen.dart';
import 'home_screen.dart';
import 'services.dart';
import 'state.dart';

/// Starts straight in a level, for test phones and screenshots.
const int startLevel = int.fromEnvironment('START_LEVEL');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle.light);
  final state = await GameState.load();
  final services = Services(state);
  runApp(PourCafeApp(services: services));
  // Sounds, ads and shop start after the first screen shows.
  await services.sfx.init();
  services.ads.init();
  services.store.init();
}

class PourCafeApp extends StatelessWidget {
  const PourCafeApp({super.key, required this.services, this.home});
  final Services services;
  final Widget? home;

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Pour Café',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: Palette.brown),
          fontFamily: 'Inter',
          useMaterial3: true,
        ),
        home: home ?? (startLevel > 0 ? GameScreen(services: services, levelNumber: startLevel) : HomeScreen(services: services)),
      );
}
