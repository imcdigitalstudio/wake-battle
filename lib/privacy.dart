import 'package:material_ui/material_ui.dart';

import 'catalog.dart';

const privacyText = '''
Pour Café: Pour & Sort
Privacy Policy
Made by IMC DIGITAL STUDIO

We do not ask for your name, email or phone number. You do not need an account to play.

What is saved on your phone
Your level, your coins, your settings and the cups you own are saved only on your phone.

Ads
The free game shows ads from Google AdMob. Google may use your device's advertising ID, rough location and app use to show and measure ads. Ads in this game are set to family-safe content. In some countries you will be asked for consent first. You can turn off personalized ads in your phone settings. Google's privacy policy: https://policies.google.com/privacy

Purchases
Purchases are handled by the Google Play Store or the Apple App Store. We never see your card or payment details.

Children
This game is not made for children under 13, and we do not knowingly collect data from them.

Contact
IMC DIGITAL STUDIO
If you have a question, please contact us through the store page of this game.
''';

class PrivacyScreen extends StatelessWidget {
  const PrivacyScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Palette.cream,
        appBar: AppBar(backgroundColor: Palette.brown, foregroundColor: Colors.white, title: const Text('Privacy policy')),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: SelectableText(privacyText, style: const TextStyle(fontSize: 16, height: 1.45, color: Palette.deep)),
        ),
      );
}
