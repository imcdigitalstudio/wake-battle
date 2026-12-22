# Pour Café: Pour & Sort

By IMC DIGITAL STUDIO. Pour drinks from cup to cup until every cup holds one drink, then serve it.

- Flutter, Android and iPhone/iPad. Portrait only.
- 1,000 levels made from their number (`lib/levels.dart`). `flutter test` checks that every level can be finished.
- Twists: mystery "?" layers (from level 12), frozen cups (from 25), locked cups (from 40).
- Coins: start 300, +25 per win, +100 for the daily puzzle. Undo (3 free per level, then 50), Hint 100, Add cup 200, or watch a video.
- Shop product IDs: `lib/catalog.dart` and `store/1_store_text.md`.
- Ads: Google AdMob TEST ids in `lib/ads.dart`, `AndroidManifest.xml`, `ios/Runner/Info.plist`. Replace before upload.
- Pictures: user's Gemini art, cut out by `tool/assets.py` and `tool/cups.py`. Sounds made by `tool/make_sounds.py`. Icons by `tool/make_icons.py`. Store screenshots by `integration_test/screens_test.dart` + `tool/make_store_shots.py`.

Tests:
- `flutter test` (levels + 10 game flows at phone and tablet sizes)
- `flutter test integration_test/play_test.dart -d <device>` (plays 2 levels on a real device)
- `.github/workflows/pc-android.yml` and `pc-ios.yml` build the Android APK/Play file and test on Android and iPhone/iPad simulators, on a branch named `pour-cafe`.
