# Spoonly: AI Calorie Counter

iPhone app by IMC DIGITAL STUDIO. Snap a meal and see calories, protein, carbs and fat.

- **Photo:** Apple Vision on the iPhone names the food (`ios/Runner/AppDelegate.swift`, `lib/vision.dart`); the built-in food list gives one normal serving. Free, offline, photo never leaves the phone. The optional Gemini server in `server/` is off unless the app is built with AI_URL.
- **Fix it:** type a correction like "it was 2 eggs" or "no toast" (worked out on the phone). Tap any food to change the amount.
- **Describe:** type what you ate. Works without the AI too, using the built-in food list (`lib/foods.dart`).
- **Barcode:** Open Food Facts, with the pack's serving size. Optional halal check on the ingredients.
- **Plan:** Mifflin-St Jeor calories, activity, goal pace, protein target; weight chart and streak.
- Free: manual logging, search, barcode, 3 AI scans a day. Pro: `spoonly_yearly` ($29.99/yr) and `spoonly_monthly` ($4.99/mo), each with a 3-day free trial.

## Build

- `flutter test` runs the checks. `flutter test --tags shots test/shots_test.dart` saves screen pictures to build/shots.
- Demo build for pictures and Reels: `--dart-define=DEMO=true` (sample meals, no camera, no server).
- Real build: `--dart-define=AI_URL=https://YOUR-SITE.netlify.app/api --dart-define=APP_KEY=SAME_TEXT_AS_SERVER`.
- `.github/workflows/sp-ios.yml` builds and tests on an iPhone simulator (results on branch `spoonly-ios-test`).
- `.github/workflows/sp-ios-release.yml` (run by hand) signs and sends a build to App Store Connect. Add the AI_URL and APP_KEY to it before a real release.

## Optional AI server (not used now)

`server/` is a small Netlify site. Set `GEMINI_API_KEY` and `APP_KEY` in the site's environment variables. Each photo costs well under a cent with Gemini 2.5 Flash.
