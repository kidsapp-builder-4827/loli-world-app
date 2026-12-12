#!/bin/bash
# Evidence run on the same x86_64 build: praise in feed-the-animal, Quran recitation (online), then offline fallback.
PKG=com.loliworld.loli_world
fail=0
OUT=evidence.txt
: > $OUT
log() { echo "$@" | tee -a $OUT; }
adb root >/dev/null 2>&1; adb wait-for-device
adb shell cmd statusbar collapse; adb shell input keyevent KEYCODE_HOME
seed() {
  adb shell am force-stop $PKG
  adb shell pm clear $PKG >/dev/null
  python3 ci/seed.py > /tmp/seed.xml
  U=$(adb shell stat -c %u /data/data/$PKG | tr -d '\r')
  adb shell mkdir -p /data/data/$PKG/shared_prefs /data/data/$PKG/files
  adb push /tmp/seed.xml /data/data/$PKG/shared_prefs/FlutterSharedPreferences.xml >/dev/null || { log "SEED FAILED"; fail=1; }
  adb shell chown -R $U:$U /data/data/$PKG/shared_prefs /data/data/$PKG/files
  adb shell restorecon -R /data/data/$PKG/shared_prefs
}
hook() { # $1 = tour_game value, $2 = optional tour_act
  adb shell "echo $1 > /data/data/$PKG/files/tour_game"
  [ -n "$2" ] && adb shell "echo $2 > /data/data/$PKG/files/tour_act"
  adb shell chown -R $U:$U /data/data/$PKG/files
}
shots() { # $1 prefix, $2 count, $3 pause
  for i in $(seq 1 $2); do adb exec-out screencap -p > /tmp/$1_$i.png; sleep $3; done
}
log "== network check (live)"
adb shell ping -c 1 -W 4 verses.quran.foundation >/dev/null 2>&1 && log "emulator reaches verses.quran.foundation" || log "ping failed (may be blocked), will rely on app log"

log "== A. praise in feed-the-animal"
seed; hook g_feed right
adb logcat -c
adb shell cmd statusbar collapse; adb shell monkey -p $PKG -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1
shots ev_praise 22 0.3
adb logcat -d | grep -E "PRAISE shown" | tee -a $OUT
grep -q "PRAISE shown" $OUT && log "PRAISE OK" || { log "PRAISE MISSING"; fail=1; }

log "== B. Quran recitation online, surah 112 (4 verses)"
seed; hook quran:112:play
adb logcat -c
adb shell cmd statusbar collapse; adb shell monkey -p $PKG -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1
sleep 8; shots ev_quran 16 1.5
adb logcat -d | grep -E "RECITE" | tee -a $OUT
n=$(adb logcat -d | grep -c "RECITE done 112:")
[ "$n" -ge 1 ] && log "RECITE ONLINE OK: $n verses finished" || { log "RECITE ONLINE: no verse finished"; fail=1; }

log "== C. offline fallback"
adb shell cmd connectivity airplane-mode enable 2>/dev/null
adb shell svc wifi disable; adb shell svc data disable
sleep 5
adb shell ping -c 1 -W 3 verses.quran.foundation >/dev/null 2>&1 && log "WARNING still online" || log "emulator offline now"
seed; hook quran:112:play
adb logcat -c
adb shell cmd statusbar collapse; adb shell monkey -p $PKG -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1
sleep 10; shots ev_offline 4 2
adb logcat -d | grep -E "RECITE" | tee -a $OUT
grep -q "RECITE failed" $OUT && log "OFFLINE FALLBACK OK" || { log "OFFLINE FALLBACK NOT SEEN"; fail=1; }
adb shell cmd connectivity airplane-mode disable 2>/dev/null
adb shell svc wifi enable; adb shell svc data enable
if adb shell pidof $PKG >/dev/null; then log "app alive"; else log "APP DEAD"; fail=1; fi

log "== E. surah order screens"
adb shell cmd connectivity airplane-mode disable 2>/dev/null; adb shell svc wifi enable; adb shell svc data enable; sleep 3
for mode in quranlist quranparent; do
  seed; hook $mode
  adb shell cmd statusbar collapse; adb shell monkey -p $PKG -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1
  sleep 9
  adb exec-out screencap -p > /tmp/ev_${mode}_1.png
  WH=$(adb shell wm size | grep -oE '[0-9]+x[0-9]+' | tail -1); W=${WH%x*}; H=${WH#*x}
  adb shell input swipe $((W/2)) $((H*7/10)) $((W/2)) $((H*3/10)) 300; sleep 1
  adb exec-out screencap -p > /tmp/ev_${mode}_2.png
  for k in $(seq 1 14); do adb shell input swipe $((W/2)) $((H*8/10)) $((W/2)) $((H*2/10)) 150; done; sleep 1
  adb exec-out screencap -p > /tmp/ev_${mode}_3.png
done

log "== F. quiz reads answer options (Leda clips)"
adb shell cmd connectivity airplane-mode disable 2>/dev/null; adb shell svc wifi enable; adb shell svc data enable
for g in g_math g_sci; do
  seed; hook $g
  adb logcat -c
  adb shell cmd statusbar collapse; adb shell monkey -p $PKG -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1
  sleep 9; adb exec-out screencap -p > /tmp/ev_opt_${g}_1.png
  sleep 8; adb exec-out screencap -p > /tmp/ev_opt_${g}_2.png
  adb logcat -d | grep -E "OPTCLIP" | tee -a $OUT
done
np=$(grep -c "OPTCLIP play" $OUT); nm=$(grep -c "OPTCLIP missing" $OUT)
[ "$np" -ge 3 ] && log "OPTION CLIPS PLAYED: $np options, $nm missing" || { log "OPTION CLIPS NOT SEEN ($np)"; fail=1; }

log "== G. finger colouring (demo-driven brush strokes through the same stroke code, then restore after restart)"
seed; hook colorbook
adb shell cmd statusbar collapse; adb shell monkey -p $PKG -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1
sleep 9; adb exec-out screencap -p > /tmp/ev_color_gallery.png
for pg in apple star bee_heart penguin; do
  adb shell am force-stop $PKG
  hook colordemo:$pg
  adb logcat -c
  adb shell cmd statusbar collapse; adb shell monkey -p $PKG -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1
  sleep 8; adb exec-out screencap -p > /tmp/ev_color_${pg}_a.png
  sleep 7; adb exec-out screencap -p > /tmp/ev_color_${pg}_b.png
  adb logcat -d | grep -E "COLORSTROKE|COLORUNDO" | tee -a $OUT
done
grep -Eq "COLORSTROKE penguin color=12 .*painted_px=[1-9][0-9]*" "$OUT" && log "COLOR BLACK OK: painted a new board" || { log "COLOR BLACK NOT SEEN"; fail=1; }
sleep 2
adb shell am force-stop $PKG
hook colorpage:apple
adb shell cmd statusbar collapse; adb shell monkey -p $PKG -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1
sleep 9; adb exec-out screencap -p > /tmp/ev_color_apple_restored.png

for n in 0 1 2; do
  adb shell am force-stop $PKG
  hook riddledemo:$n
  adb shell cmd statusbar collapse; adb shell monkey -p $PKG -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1
  sleep 9; adb exec-out screencap -p > /tmp/ev_riddle_$n.png
done

# idle re-read: open a quiz, answer nothing, count the repeats
adb shell am force-stop $PKG
hook g_sci
adb logcat -c
adb shell cmd statusbar collapse; adb shell monkey -p $PKG -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1
sleep 10; adb exec-out screencap -p > /tmp/ev_idle_quiz.png
sleep 55
adb logcat -d | grep -E "IDLEREPEAT|OPTCLIP question" | tee -a $OUT
# bedtime story: narrated once, no tapping
adb shell am force-stop $PKG
hook bedstory:c1
adb logcat -c
adb shell cmd statusbar collapse; adb shell monkey -p $PKG -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1
sleep 9; adb exec-out screencap -p > /tmp/ev_bed_1.png
sleep 14; adb exec-out screencap -p > /tmp/ev_bed_2.png
sleep 45; adb exec-out screencap -p > /tmp/ev_bed_3.png
adb logcat -d | grep -E "STORYAUTO" | tee -a $OUT

# in-app update button (parent panel card): current build -> "latest", forced old build -> download + installer
for mode in updatedemo updatedemo:force; do
  adb shell am force-stop $PKG; seed; hook $mode
  adb shell cmd statusbar collapse; adb shell monkey -p $PKG -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1
  n=$(echo $mode | tr ':' '_')
  sleep 14; adb exec-out screencap -p > /tmp/ev_${n}_1.png
  sleep 25; adb exec-out screencap -p > /tmp/ev_${n}_2.png
  sleep 30; adb exec-out screencap -p > /tmp/ev_${n}_3.png
  adb shell dumpsys window | grep -E "mCurrentFocus" | tee -a $OUT
done
adb shell am force-stop $PKG; adb shell input keyevent KEYCODE_HOME
nf=$(grep -c "COLORSTROKE" $OUT); [ "$nf" -ge 8 ] && log "COLOR STROKES OK: $nf" || { log "COLOR STROKES MISSING ($nf)"; fail=1; }
log "colour files saved: $(adb shell ls /data/data/$PKG/app_flutter/color_progress 2>/dev/null | tr '\n' ' ')"

log "== H. snake game (autopilot steers through the same step code as swipes)"
seed; hook g_snake auto
adb logcat -c
adb shell cmd statusbar collapse; adb shell monkey -p $PKG -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1
sleep 8; adb exec-out screencap -p > /tmp/ev_snake_1.png
sleep 15; adb exec-out screencap -p > /tmp/ev_snake_2.png
sleep 40; adb exec-out screencap -p > /tmp/ev_snake_3.png
adb logcat -d | grep -E "SNAKE|CLIP" | tee -a $OUT
ne=$(grep -c "SNAKE eat" $OUT)
grep -q "SNAKE done" $OUT && log "SNAKE OK: full game done ($ne eats)" || { log "SNAKE: no full game ($ne eats)"; fail=1; }
grep -q "CLIP play v_de083fe5a5" $OUT && log "SNAKE CLIP intro played (Leda)" || { log "SNAKE CLIP intro NOT played"; fail=1; }
grep -qE "CLIP play v_(7f06cad6b7|87a158ecc3)" $OUT && log "SNAKE CLIP target played (Leda)" || { log "SNAKE CLIP target NOT played"; fail=1; }

log "== I. launch update prompt (forced old build -> new-version dialog)"
adb shell am force-stop $PKG; seed; hook updateprompt
adb shell cmd statusbar collapse; adb shell monkey -p $PKG -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1
sleep 12; adb exec-out screencap -p > /tmp/ev_updateprompt.png
adb shell dumpsys window | grep -E "mCurrentFocus" | tee -a $OUT
adb shell am force-stop $PKG

log "== D. launcher icon (best effort)"
adb shell input keyevent KEYCODE_HOME; sleep 3
WH=$(adb shell wm size | grep -oE '[0-9]+x[0-9]+' | tail -1); W=${WH%x*}; H=${WH#*x}
adb shell input swipe $((W/2)) $((H*9/10)) $((W/2)) $((H/5)) 300; sleep 3
adb exec-out screencap -p > /tmp/ev_icon_1.png
adb shell input swipe $((W/2)) $((H*7/10)) $((W/2)) $((H/3)) 300; sleep 2
adb exec-out screencap -p > /tmp/ev_icon_2.png
adb shell input keyevent KEYCODE_HOME
cp /tmp/ev_*.png . 2>/dev/null
[ $fail -eq 0 ] && log "EVIDENCE PASSED" || log "EVIDENCE FAILED"
exit $fail
