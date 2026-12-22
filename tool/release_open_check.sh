#!/bin/bash
# Installs the release APK, opens it 3 times, and checks it stays open.
mkdir -p rel
APK=build/app/outputs/flutter-apk/app-x86_64-release.apk
adb install -r "$APK" > rel/install.txt 2>&1
adb logcat -c
ok=0
for i in 1 2 3; do
  adb shell am force-stop com.imcdigitalstudio.launchaway
  adb shell monkey -p com.imcdigitalstudio.launchaway -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1
  sleep 15
  if adb shell pidof com.imcdigitalstudio.launchaway >/dev/null; then ok=$((ok+1)); echo "open $i: still running" >> rel/result.txt; else echo "open $i: CLOSED" >> rel/result.txt; fi
  adb exec-out screencap -p > rel/open_$i.png
done
# Play: tap the Play button, check the game screen opens and the app stays alive.
SIZE=$(adb shell wm size | grep -o '[0-9]*x[0-9]*' | tail -1); SW=${SIZE%x*}; SH=${SIZE#*x}
adb shell input tap $((SW/2)) $((SH*78/100))
sleep 8
adb exec-out screencap -p > rel/game_1.png
adb shell input tap $((SW/2)) $((SH*45/100))
sleep 3
adb exec-out screencap -p > rel/game_2.png
if adb shell pidof com.imcdigitalstudio.launchaway >/dev/null; then echo "play: still running" >> rel/result.txt; else echo "play: CLOSED" >> rel/result.txt; ok=0; fi
adb logcat -d > rel/logcat_full.txt
grep -E "FATAL|AndroidRuntime|DEBUG  |F libc|flutter|Exception|Error" rel/logcat_full.txt | tail -300 > rel/logcat.txt || true
echo "OK=$ok of 3" >> rel/result.txt
cat rel/result.txt
head -80 rel/logcat.txt
[ "$ok" = "3" ]
