import 'dart:io';

import 'package:integration_test/integration_test_driver_extended.dart';

/// Saves each screenshot the app test takes into the phone-test folder.
Future<void> main() => integrationDriver(
      onScreenshot: (name, bytes, [args]) async {
        final f = File('phone-test/$name.png');
        f.createSync(recursive: true);
        f.writeAsBytesSync(bytes);
        return true;
      },
    );
