import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'catalog.dart';
import 'services.dart';
import 'state.dart';
import 'title_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle.light);
  final state = await GameState.load();
  final services = Services(state);
  runApp(SnowballApp(services: services));
  // Sounds, ads and shop start after the first screen shows.
  await services.sfx.init();
  services.ads.init();
  services.store.init();
}

class SnowballApp extends StatelessWidget {
  const SnowballApp({super.key, required this.services, this.home});
  final Services services;
  final Widget? home;

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Snowball Smash',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(colorScheme: ColorScheme.fromSeed(seedColor: Palette.blue), fontFamily: 'Inter', useMaterial3: true),
    home: home ?? TitleScreen(services: services),
  );
}
