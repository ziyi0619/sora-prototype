#!/bin/bash
# Boots the simulators, plays every demo, records a video and takes a screenshot at each beat.
# The app writes Documents/beats.log; this script follows it:
#   "time 10:37" -> status bar time, "shot <name>" -> screenshot, "end" -> stop recording.
set -uo pipefail

PHONE_BUNDLE=com.ziyi0619.sora
WATCH_BUNDLE=com.ziyi0619.sora.watchkitapp
PHONE_APP=build/dd/Build/Products/Debug-iphonesimulator/SORA.app
WATCH_APP="build/dd/Build/Products/Debug-watchsimulator/SORA Watch.app"
mkdir -p out

now() { perl -MTime::HiRes=time -e 'printf "%.3f\n", time'; }

boot() {
  xcrun simctl boot "$1" 2>/dev/null || true
  xcrun simctl bootstatus "$1" -b > /dev/null
}

# Full override once per device, then only the time per beat.
status_full() {
  xcrun simctl status_bar "$1" override --time "$2" --dataNetwork 5g --wifiMode active --wifiBars 3 \
    --cellularMode active --cellularBars 4 --operatorName "" --batteryState discharging --batteryLevel 72 \
    > /dev/null 2>&1 || status_time "$1" "$2"
}
status_time() {
  xcrun simctl status_bar "$1" override --time "$2" > /dev/null 2>&1 || echo "  (status bar override not supported on $1)"
}

run_demo() { # udid bundle demo name first-time
  local udid=$1 bundle=$2 demo=$3 name=$4 first=$5
  local dir="out/$name"
  mkdir -p "$dir/screens"
  echo "== $name (-demo $demo)"
  xcrun simctl terminate "$udid" "$bundle" > /dev/null 2>&1 || true
  status_time "$udid" "$first"
  sleep 1
  local data log
  data=$(xcrun simctl get_app_container "$udid" "$bundle" data)
  log="$data/Documents/beats.log"
  rm -f "$log"

  xcrun simctl io "$udid" recordVideo --codec=h264 --force "$dir/raw.mp4" > "$dir/record.log" 2>&1 &
  local rec=$! waited=0
  until grep -q "Recording started" "$dir/record.log" 2>/dev/null; do
    sleep 0.1; waited=$((waited + 1)); [ $waited -gt 150 ] && { echo "  recorder did not start"; break; }
  done
  local t0; t0=$(now)
  sleep 0.8
  xcrun simctl launch "$udid" "$bundle" -demo "$demo" > /dev/null

  local n=0 ended=0 start=$SECONDS ready="" line kind value
  while [ $ended -eq 0 ] && [ $((SECONDS - start)) -lt 150 ]; do
    if [ -f "$log" ]; then
      while IFS= read -r line; do
        n=$((n + 1))
        kind=$(echo "$line" | awk '{print $2}')
        value=$(echo "$line" | awk '{print $3}')
        case "$kind" in
          ready) ready=$(now) ;;
          time) status_time "$udid" "$value" ;;
          shot) xcrun simctl io "$udid" screenshot "$dir/screens/$value.png" > /dev/null 2>&1 && echo "  shot $value" ;;
          end) ended=1 ;;
        esac
      done < <(tail -n +$((n + 1)) "$log")
    fi
    sleep 0.05
  done
  [ $ended -eq 1 ] || echo "  demo did not finish in time"
  sleep 1.2
  kill -INT $rec 2> /dev/null
  wait $rec 2> /dev/null
  cp "$log" "$dir/beats.log" 2> /dev/null || true
  if [ -n "$ready" ]; then echo "$ready - $t0" | bc -l > "$dir/trim.txt"; else echo 0 > "$dir/trim.txt"; fi
  xcrun simctl terminate "$udid" "$bundle" > /dev/null 2>&1 || true
}

# ---------- iPhone ----------
echo "Booting $PHONE_NAME ($PHONE_OS) $PHONE_UDID"
boot "$PHONE_UDID"
xcrun simctl ui "$PHONE_UDID" appearance light || true
status_full "$PHONE_UDID" "10:34"
xcrun simctl install "$PHONE_UDID" "$PHONE_APP"

# Warm up: first launch and map tiles, so the recorded runs start with the map drawn.
xcrun simctl launch "$PHONE_UDID" "$PHONE_BUNDLE" -demo walker > /dev/null
sleep 25
xcrun simctl io "$PHONE_UDID" screenshot out/warmup-phone.png > /dev/null 2>&1 || true
xcrun simctl terminate "$PHONE_UDID" "$PHONE_BUNDLE" > /dev/null 2>&1 || true

run_demo "$PHONE_UDID" "$PHONE_BUNDLE" walker walker "10:34"
run_demo "$PHONE_UDID" "$PHONE_BUNDLE" help help "10:34"
run_demo "$PHONE_UDID" "$PHONE_BUNDLE" mom mom "10:37"
xcrun simctl shutdown "$PHONE_UDID" || true

# ---------- Apple Watch ----------
echo "Booting $WATCH_NAME ($WATCH_OS) $WATCH_UDID"
boot "$WATCH_UDID"
status_full "$WATCH_UDID" "10:34"
xcrun simctl install "$WATCH_UDID" "$WATCH_APP"
xcrun simctl launch "$WATCH_UDID" "$WATCH_BUNDLE" -demo walker > /dev/null
sleep 12
xcrun simctl terminate "$WATCH_UDID" "$WATCH_BUNDLE" > /dev/null 2>&1 || true

run_demo "$WATCH_UDID" "$WATCH_BUNDLE" walker watch-walker "10:34"
run_demo "$WATCH_UDID" "$WATCH_BUNDLE" help watch-help "10:34"
xcrun simctl shutdown "$WATCH_UDID" || true

echo "Screens:"
find out -name '*.png' | sort
