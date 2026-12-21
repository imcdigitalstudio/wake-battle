import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'catalog.dart';
import 'game_screen.dart';
import 'home_screen.dart';
import 'services.dart';
import 'state.dart';

/// Starts straight in a level, for Reels and test phones.
const int startLevel = int.fromEnvironment('START_LEVEL');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle.light);
  final state = await GameState.load();
  final services = Services(state);
  runApp(LaunchAwayApp(services: services));
  // Sounds, ads and shop start after the first screen shows.
  await services.sfx.init();
  services.ads.init();
  services.store.init();
}

class LaunchAwayApp extends StatelessWidget {
  const LaunchAwayApp({super.key, required this.services});
  final Services services;

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Launch Away',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: Palette.purple),
          fontFamily: 'Inter',
          useMaterial3: true,
        ),
        home: startLevel > 0 ? GameScreen(services: services, levelNumber: startLevel) : HomeScreen(services: services),
      );
}
