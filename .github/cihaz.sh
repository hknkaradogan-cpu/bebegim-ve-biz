set -x
D=/tmp/cihaz; mkdir -p $D
cek() { adb exec-out screencap -p > $D/$1.png; }
# 1) Yayın sürümü açılıyor mu, çöküyor mu?
adb install -r /tmp/yayin.apk
adb logcat -c
adb shell settings put global hide_error_dialogs 1
adb shell am start -W -n com.bebegimvebiz.app/.MainActivity
sleep 14; cek yayin_acilis
adb shell pidof com.bebegimvebiz.app || { adb logcat -d | tail -300 > $D/logcat.txt; exit 1; }
adb logcat -d | grep -E 'flutter|AndroidRuntime|FATAL' > $D/yayin_log.txt || true
! grep -E 'FATAL EXCEPTION|Unhandled Exception|MissingPlugin' $D/yayin_log.txt
adb uninstall com.bebegimvebiz.app
# 2) Uçtan uca test
adb shell settings put global window_animation_scale 1
# Ses kaydı testi için mikrofon izni; uygulama test başında kurulduğundan döngüde verilir.
(while true; do adb shell pm grant com.bebegimvebiz.app android.permission.RECORD_AUDIO >/dev/null 2>&1; sleep 2; done) & IZIN=$!
(while true; do sleep 6; adb exec-out screencap -p > $D/akis_$(date +%H%M%S).png; done) & CEK=$!
mkdir -p /tmp/alici && cp .github/itme_alici.cjs /tmp/alici/ && (cd /tmp/alici && npm install --no-audit --no-fund http_ece@1 >/dev/null)
node /tmp/alici/itme_alici.cjs > $D/alici.txt 2>&1 & ALICI=$!
cd firebase
set +e
firebase emulators:exec --project demo-bebegim --only auth,firestore "cd ../app && flutter test integration_test/uctan_uca_test.dart -d emulator-5554 --reporter expanded" 2>&1 | tee $D/test.txt
S=${PIPESTATUS[0]}
kill $CEK $IZIN $ALICI
adb logcat -d | grep -E 'flutter|AndroidRuntime|ExoPlayer|Itme|FATAL' | tail -400 > $D/logcat.txt
exit $S
