#!/bin/bash
# Installs the app on the emulator, opens it, taps through, and saves screenshots and the log.
set -x
mkdir -p phone-test
APK=build/app/outputs/flutter-apk/app-x86_64-release.apk
PKG=com.imcdigitalstudio.wakebattle
adb install -r "$APK"
adb shell pm grant $PKG android.permission.CAMERA || true
adb shell pm grant $PKG android.permission.POST_NOTIFICATIONS || true
adb shell pm grant $PKG android.permission.ACTIVITY_RECOGNITION || true
adb logcat -c
adb shell monkey -p "$PKG" -c android.intent.category.LAUNCHER 1
sleep 20
adb exec-out screencap -p > phone-test/1_open.png
# Scroll down the home screen
adb shell input swipe 540 1800 540 600 400
sleep 3
adb exec-out screencap -p > phone-test/2_scrolled.png
# Extra screens, if the app shows any test buttons via deep test mode
for f in tool/taps_*.sh; do [ -f "$f" ] && bash "$f"; done
adb shell pidof "$PKG" > phone-test/pid.txt || echo "NOT RUNNING" > phone-test/pid.txt
adb logcat -d > phone-test/logcat.txt
grep -E "FATAL|AndroidRuntime|flutter|Exception" phone-test/logcat.txt | head -200 > phone-test/errors.txt
echo "===== RESULT ====="
cat phone-test/pid.txt
grep -q "NOT RUNNING" phone-test/pid.txt && echo "APP CRASHED"
echo "===== ERRORS ====="
cat phone-test/errors.txt
exit 0
