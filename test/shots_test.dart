@Tags(['shots'])
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:label_light/analyzer.dart';
import 'package:label_light/demo.dart';
import 'package:label_light/screens/paywall_screen.dart';
import 'package:label_light/screens/photo_screen.dart';
import 'package:label_light/screens/result_screen.dart';
import 'package:label_light/screens/scan_screen.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers.dart';

/// Pictures of every screen, for checking and for the store.
/// flutter test --tags shots test/shots_test.dart   (SHOT_SIZE=se|63|69)
void main() {
  final sizes = {
    '63': (const Size(1206, 2622), 3.0),
    '69': (const Size(1320, 2868), 3.0),
    'se': (const Size(750, 1334), 2.0),
  };
  final pick = Platform.environment['SHOT_SIZE'];
  for (final e in sizes.entries) {
    if (pick != null && pick != e.key) continue;
    final tag = e.key;
    testWidgets('screens $tag', (t) async {
      final app = await startApp(t);
      t.view.physicalSize = e.value.$1;
      t.view.devicePixelRatio = e.value.$2;
      await settle(t);
      await shot(t, '${tag}_01_welcome');
      await t.tap(find.byKey(const Key('welcome_next')));
      await settle(t);
      await shot(t, '${tag}_02_welcome_health');
      await t.tap(find.byKey(const Key('welcome_next')));
      await settle(t);
      await t.tap(find.byKey(const Key('choose_vegetarian')));
      await settle(t, 400);
      await shot(t, '${tag}_03_choose');
      await t.tap(find.byKey(const Key('welcome_next')));
      await settle(t);
      await shot(t, '${tag}_04_paywall');
      await t.tap(find.byKey(const Key('paywall_close')));
      await settle(t);
      await shot(t, '${tag}_05_home');
      final nav = Navigator.of(t.element(find.text('Scan barcode')));
      nav.push(MaterialPageRoute(builder: (_) => const ScanScreen(demoBarcode: '0000000000017')));
      await settle(t, 900);
      await shot(t, '${tag}_06_scan');
      await settle(t, 2500);
      await shot(t, '${tag}_07_result_gummies');
      for (final (i, code) in ['0000000000079', '0000000000031', '0000000000116', '0000000000024'].indexed) {
        nav.popUntil((r) => r.isFirst);
        await settle(t, 400);
        nav.push(MaterialPageRoute(builder: (_) => ResultScreen(report: Analyzer.check(demoByBarcode(code)!))));
        await settle(t, 1200);
        await shot(t, '${tag}_${(8 + i).toString().padLeft(2, '0')}_result_$code');
      }
      nav.popUntil((r) => r.isFirst);
      nav.push(MaterialPageRoute(builder: (_) => PhotoScreen(demoText: demoProducts.first.ingredients.toUpperCase())));
      await settle(t);
      await shot(t, '${tag}_12_photo_check');
      nav.popUntil((r) => r.isFirst);
      app.store.addHistory(demoProducts[0]);
      app.store.addHistory(demoProducts[6]);
      app.store.addHistory(demoProducts[2]);
      app.changed();
      nav.push(MaterialPageRoute(builder: (_) => const PaywallScreen(reason: PaywallReason.limit)));
      await settle(t);
      await shot(t, '${tag}_13_paywall_limit');
      nav.popUntil((r) => r.isFirst);
      await settle(t);
      await shot(t, '${tag}_14_home_history');
    });
  }
}
