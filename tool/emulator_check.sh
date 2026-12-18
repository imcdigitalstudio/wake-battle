#!/bin/bash
# Installs the app on the emulator, opens it, and saves a screenshot and the log.
set -x
mkdir -p phone-test
APK=build/app/outputs/flutter-apk/app-x86_64-release.apk
PKG=com.imcdigitalstudio.wakebattle
adb install -r "$APK"
adb logcat -c
adb shell monkey -p "$PKG" -c android.intent.category.LAUNCHER 1
sleep 25
adb exec-out screencap -p > phone-test/screen1.png
adb shell pidof "$PKG" > phone-test/pid.txt || echo "NOT RUNNING" > phone-test/pid.txt
adb logcat -d > phone-test/logcat.txt
grep -E "FATAL|AndroidRuntime|flutter|E/|Exception" phone-test/logcat.txt | head -200 > phone-test/errors.txt
cat phone-test/pid.txt
if grep -q "NOT RUNNING" phone-test/pid.txt; then echo "APP CRASHED"; fi
exit 0
