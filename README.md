# LabelLight: Halal Food Scanner

iPhone app by IMC DIGITAL STUDIO. Scan a barcode, snap the ingredients, or type them, and see:

- **Halal check:** Not halal / Doubtful / No haram ingredients / Halal mark found, with the reason for each ingredient.
- **Vegetarian and vegan** check.
- **Health:** A to E grade, sugar, salt, fat and calories (barcode scans).

Barcode data: Open Food Facts (ODbL). Label photos are read on the phone with ML Kit.
Free: 3 scans a day. Pro: `labellight_yearly` ($29.99/yr) and `labellight_monthly` ($4.99/mo), each with a 3-day free trial.

- `flutter test` runs the checks; `flutter test --tags shots test/shots_test.dart` saves screen pictures to build/shots.
- `.github/workflows/ll-ios.yml` builds and tests on an iPhone simulator (results on branch `labellight-ios-test`).
- `.github/workflows/ll-ios-release.yml` (run by hand) signs and sends a build to App Store Connect.
