# LabelLight: App Store page (copy and paste)

**App name (30):** LabelLight: Halal Food Scanner
**Subtitle (30):** Is it halal? Is it healthy?
**Bundle ID:** com.imcdigitalstudio.labellight
**SKU:** labellight001
**Category:** Food & Drink (second: Health & Fitness)
**Age rating:** 4+ (answer "None" to every question)
**Price:** Free (with in-app subscription)
**Devices:** iPhone only
**Copyright:** 2026 IMC DIGITAL STUDIO

**Keywords (100):**
haram,ingredients,checker,gelatin,e471,muslim,zabiha,barcode,vegan,vegetarian,nutrition,label,kids

**Promotional text (170):**
Scan any snack and know in seconds: halal, doubtful or not halal, with the reason for every ingredient. Plus sugar, salt and calories.

**Description:**
Is it halal? Is it healthy? Know in seconds.

LabelLight reads the ingredients for you. Scan a barcode, take a photo of the label, or type the ingredients, and see a clear answer:

• Not halal: pork, lard, wine, rum, pork gelatin and more
• Doubtful: gelatin, E471, E120 carmine, L-cysteine, rennet, vanilla extract and other items that can come from haram sources
• No haram ingredients found
• Halal mark found

Every answer shows WHY. Tap any product to see which ingredient caused it and what it means, in simple words.

MORE THAN HALAL
• Vegetarian and vegan check
• Health grade A to E
• Sugar, salt, fat and calories in easy colors
• E-number list with names

WORKS WITHOUT A BARCODE
Imported snacks and bakery items often have no barcode in any database. Just take a photo of the ingredients. The words are read on your phone, and you can fix any word before we check it.

PRIVATE
No account. No ads. Label photos never leave your phone.

FREE AND PRO
Scan 3 products a day for free. LabelLight Pro gives unlimited scans and your full history, with a 3-day free trial.

LabelLight checks ingredients against a list. It is a shopping helper, not a fatwa. When you are unsure, look for a trusted halal mark or ask the maker. Product data comes from Open Food Facts, a free food database.

Terms of Use: https://www.apple.com/legal/internet-services/itunes/dev/stdeula/

**What's new (1.0):** First version.

**Support URL:** https://github.com/imcdigitalstudio/wake-battle/blob/labellight/store/support.md
**Privacy Policy URL:** https://github.com/imcdigitalstudio/wake-battle/blob/labellight/store/privacy.md

## App Privacy (the questions in App Store Connect)
- "Do you or your third-party partners collect data from this app?" **No** (Data Not Collected).
  The app sends only a barcode number to Open Food Facts to look up a product. It sends nothing that identifies a person. No ads, no analytics, no account.

## Subscriptions (App Store Connect > LabelLight > Subscriptions)
Make one subscription group named **LabelLight Pro**, then two subscriptions in it:

| Reference name | Product ID | Length | Price (USA) | Free trial |
|---|---|---|---|---|
| Pro Yearly | labellight_yearly | 1 year | $29.99 | 3 days (Introductory Offer, Free) |
| Pro Monthly | labellight_monthly | 1 month | $4.99 | 3 days (Introductory Offer, Free) |

Display name for both: **LabelLight Pro**. Description: **Unlimited scans and full history.**
Review screenshot: store/screenshots/subscription_review.png

## Notes for the App Review team (App Review Information > Notes)
LabelLight checks food ingredients for halal, vegetarian, vegan and health information.
- No sign-in is needed.
- The home screen has example products. Tap one to see a full result without the camera.
- To test a real barcode, scan any packaged food. Product data comes from the free Open Food Facts database (for example barcode 3017620422003).
- "Photo of label" reads the ingredients on the device with on-device text recognition (Google ML Kit). The user can fix the words before checking.
- Free users get 3 scans a day. After that the subscription screen shows. Subscriptions: labellight_yearly and labellight_monthly, each with a 3-day free trial. "Restore" is on the subscription screen and in Settings.
