import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'catalog.dart';
import 'home_screen.dart';
import 'services.dart';
import 'state.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle.dark);
  final state = await GameState.load();
  final services = Services(state);
  runApp(FridgeApp(services: services));
  await services.sfx.init();
  services.ads.init();
  services.store.init();
}

class FridgeApp extends StatelessWidget {
  const FridgeApp({super.key, required this.services, this.home});
  final Services services;
  final Widget? home;

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Fridge Restock',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(colorScheme: ColorScheme.fromSeed(seedColor: Palette.blue), fontFamily: 'Inter', useMaterial3: true),
    home: home ?? HomeScreen(services: services),
  );
}
