#!/bin/bash
# Installs the app on the test phone, goes through every screen,
# makes the alarm ring, and saves screenshots and the log.
set -x
mkdir -p phone-test
APK=build/app/outputs/flutter-apk/app-x86_64-release.apk
PKG=com.imcdigitalstudio.wakebattle
shot() { sleep "${2:-3}"; adb exec-out screencap -p > "phone-test/$1.png"; }
tap() { python3 tool/tap.py "$1"; }
alive() { adb shell pidof "$PKG" >/dev/null || echo "$1" >> phone-test/crashed.txt; }

adb install -r "$APK"
for p in CAMERA POST_NOTIFICATIONS ACTIVITY_RECOGNITION; do
  adb shell pm grant $PKG android.permission.$p || true
done
adb logcat -c

# 1. First open: start screen, paywall, tabs
adb shell monkey -p "$PKG" -c android.intent.category.LAUNCHER 1
shot 01_welcome 15; alive welcome
tap "let's start"
shot 02_paywall; alive paywall
tap "monthly"
shot 03_paywall_monthly
tap "close"
shot 04_home; alive home
read W H < <(adb shell wm size | tail -1 | sed 's/.*: //; s/x/ /' | tr -d '\r')
adb shell input swipe $((W/2)) $((H*3/4)) $((W/2)) $((H/4)) 400
shot 05_home_scrolled
tap "squats"
shot 06_locked_move_opens_paywall
tap "close"
tap "big smile"
tap "set alarm"
shot 07_alarm_set 4; alive set_alarm
adb shell input keyevent KEYCODE_BACK
tap "week"
shot 08_week; alive week
tap "me"
shot 09_me; alive me

# 2. Make the alarm ring in 2 minutes, with the arms-up move
adb shell am force-stop $PKG
adb root; sleep 3; adb wait-for-device; sleep 2
NOW=$(adb shell date +%s | tr -d '\r')
H=$(adb shell date -d @$((NOW + 120)) +%H | tr -d '\r')
M=$(adb shell date -d @$((NOW + 120)) +%M | tr -d '\r')
cat > /tmp/prefs.xml <<XML
<?xml version='1.0' encoding='utf-8' standalone='yes' ?>
<map>
    <long name="flutter.hour" value="$((10#$H))" />
    <long name="flutter.minute" value="$((10#$M))" />
    <string name="flutter.move">armsUp</string>
    <long name="flutter.target" value="5" />
    <boolean name="flutter.enabled" value="true" />
    <boolean name="flutter.onboarded" value="true" />
    <boolean name="flutter.pro" value="true" />
</map>
XML
APP_UID=$(adb shell stat -c %u /data/data/$PKG | tr -d '\r')
adb push /tmp/prefs.xml /data/data/$PKG/shared_prefs/FlutterSharedPreferences.xml
adb shell chown $APP_UID:$APP_UID /data/data/$PKG/shared_prefs/FlutterSharedPreferences.xml
adb shell chmod 660 /data/data/$PKG/shared_prefs/FlutterSharedPreferences.xml
adb shell monkey -p "$PKG" -c android.intent.category.LAUNCHER 1
shot 10_pro_home 12; alive pro_home
sleep 120
shot 11_ringing 15; alive ringing
shot 12_ringing_later 10; alive ringing_later
# Leave the app and wait, to see the alarm still rings with the app in the background
adb shell input keyevent KEYCODE_HOME
shot 13_background 8

adb shell pidof "$PKG" > phone-test/pid.txt || echo "NOT RUNNING" > phone-test/pid.txt
adb logcat -d > phone-test/logcat.txt
grep -E "FATAL|AndroidRuntime|flutter|Exception|E/" phone-test/logcat.txt | grep -i -E "wake|flutter|fatal|alarm" | head -300 > phone-test/errors.txt
echo "===== RESULT ====="
cat phone-test/pid.txt
cat phone-test/crashed.txt 2>/dev/null && echo "APP CRASHED AT ABOVE STEPS"
cat phone-test/not_found.txt 2>/dev/null
echo "===== ERRORS ====="
cat phone-test/errors.txt
exit 0
