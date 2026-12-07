#!/bin/bash
# Emulator gate: several clean launches, an upgrade over existing child data, then a gameplay stress run.
PKG=com.loliworld.loli_world
fail=0
crashed() { adb logcat -d | grep -E "Process: $PKG|Cmdline: $PKG" | head -3; }
adb root >/dev/null 2>&1; adb wait-for-device; sleep 3
adb install -r /tmp/smoke.apk || exit 1
adb shell pm grant $PKG android.permission.RECORD_AUDIO 2>/dev/null

echo "== 1. five clean launches"
for i in 1 2 3 4 5; do
  adb shell am force-stop $PKG
  adb logcat -c
  adb shell monkey -p $PKG -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1
  sleep 14
  if adb shell pidof $PKG >/dev/null; then echo "LAUNCH $i alive"; else echo "LAUNCH $i DEAD"; fail=1; fi
  if [ -n "$(crashed)" ]; then echo "LAUNCH $i crash in log:"; adb logcat -d | grep -E "FATAL EXCEPTION|Fatal signal" -A12 | head -40; fail=1; fi
done

echo "== 1b. screenshot tour (first run: intro, age picker, gender, home)"
adb shell am force-stop $PKG
adb shell pm clear $PKG >/dev/null
SZ=$(adb shell wm size | grep -o '[0-9]*x[0-9]*' | tail -1); W=${SZ%x*}; H=${SZ#*x}
X1=$((W*3/4)); X2=$((W/4)); Y=$((H*42/100))
adb logcat -c
adb shell monkey -p $PKG -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1
sleep 2; adb exec-out screencap -p > /tmp/s1_intro.png
sleep 12; adb exec-out screencap -p > /tmp/s2_age.png
adb shell input tap $X1 $Y; sleep 3; adb exec-out screencap -p > /tmp/s3_gender.png
adb shell input tap $X2 $Y; sleep 6; adb exec-out screencap -p > /tmp/s4_home_girl.png
adb shell input swipe $((W*11/100)) $((H*12/100)) $((W*11/100)) $((H*12/100)) 1500; sleep 3; adb exec-out screencap -p > /tmp/s5_pin.png
if adb shell pidof $PKG >/dev/null; then echo "TOUR alive"; else echo "TOUR DEAD"; fail=1; adb logcat -d | grep -E "FATAL EXCEPTION|Fatal signal|AndroidRuntime|flutter" | head -30; fi

echo "== 1c. game screens tour (new batch)"
APPUID1=$(adb shell stat -c %u /data/data/$PKG | tr -d '\r')
for g in g_shapes g_pattern g_maze g_feed g_size g_pop g_count g_mem; do
  adb shell am force-stop $PKG
  adb shell mkdir -p /data/data/$PKG/files
  adb shell "echo $g > /data/data/$PKG/files/tour_game"
  adb shell chown -R $APPUID1:$APPUID1 /data/data/$PKG/files
  adb logcat -c
  adb shell monkey -p $PKG -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1
  sleep 14; adb exec-out screencap -p > /tmp/game_$g.png
  if [ "$g" = g_maze ]; then adb shell input swipe $((W/8)) $((H/3)) $((W*7/8)) $((H/3)) 300; sleep 1; adb exec-out screencap -p > /tmp/game_${g}_2.png; fi
  if adb shell pidof $PKG >/dev/null; then echo "GAME $g alive"; else echo "GAME $g DEAD"; fail=1; adb logcat -d | grep -E "FATAL EXCEPTION|Fatal signal" -A12 | head -30; fi
done

echo "== 2. upgrade over existing child data (old schema, old bank epoch)"
adb shell am force-stop $PKG
adb shell pm clear $PKG >/dev/null
python3 ci/seed.py > /tmp/seed.xml
APPUID=$(adb shell stat -c %u /data/data/$PKG | tr -d '\r')
adb shell mkdir -p /data/data/$PKG/shared_prefs
adb push /tmp/seed.xml /data/data/$PKG/shared_prefs/FlutterSharedPreferences.xml >/dev/null || { echo "SEED FAILED"; fail=1; }
adb shell chown -R $APPUID:$APPUID /data/data/$PKG/shared_prefs
adb shell restorecon -R /data/data/$PKG/shared_prefs
adb shell ls -l /data/data/$PKG/shared_prefs
adb logcat -c
adb shell monkey -p $PKG -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1
sleep 14
if adb shell pidof $PKG >/dev/null; then echo "UPGRADE launch alive"; else echo "UPGRADE launch DEAD"; fail=1; fi
adb exec-out screencap -p > /tmp/upgrade.png

echo "== 3. gameplay stress (random taps, 1500 events)"
adb shell monkey -p $PKG --throttle 250 --pct-syskeys 0 --pct-nav 0 --pct-majornav 0 --pct-appswitch 0 --pct-anyevent 0 -s 11 1500 > /tmp/monkey.txt 2>&1
tail -4 /tmp/monkey.txt
grep -q 'CRASH\|ANR' /tmp/monkey.txt && { echo "MONKEY CRASH"; grep -n 'CRASH' -A8 /tmp/monkey.txt | head -30; fail=1; }
adb shell am start -n $PKG/.MainActivity >/dev/null 2>&1
sleep 8
if adb shell pidof $PKG >/dev/null; then echo "AFTER-GAMEPLAY alive"; else echo "AFTER-GAMEPLAY DEAD"; fail=1; fi
adb exec-out screencap -p > /tmp/after.png
if [ -n "$(crashed)" ]; then adb logcat -d | grep -E "FATAL EXCEPTION|Fatal signal" -A12 | head -40; fail=1; fi

echo "== 4. child data kept"
adb shell am force-stop $PKG
sleep 2
P=$(adb shell cat /data/data/$PKG/shared_prefs/FlutterSharedPreferences.xml)
echo "$P" | grep -q 'cSEED' && echo "child id kept" || { echo "CHILD LOST"; fail=1; }
echo "$P" | grep -q 'سلمى' && echo "child name kept" || { echo "NAME LOST"; fail=1; }
pts=$(echo "$P" | grep -o 'points&quot;:[0-9]*' | head -1 | grep -o '[0-9]*$')
echo "points now: $pts (seed 321)"
[ -n "$pts" ] && [ "$pts" -ge 321 ] || { echo "POINTS LOST"; fail=1; }
cp /tmp/s1_intro.png /tmp/s2_age.png /tmp/s3_gender.png /tmp/s4_home_girl.png /tmp/s5_pin.png /tmp/upgrade.png /tmp/after.png /tmp/monkey.txt . 2>/dev/null
cp /tmp/game_*.png . 2>/dev/null
if [ $fail -eq 0 ]; then echo "SMOKE PASSED"; else echo "SMOKE FAILED"; fi
exit $fail
