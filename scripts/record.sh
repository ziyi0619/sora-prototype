#!/bin/bash
# Boots the simulators and plays every demo twice:
#   1. a video pass: the timeline runs straight through while the screen is recorded;
#   2. a stills pass: the timeline freezes at each beat until its screenshot is taken.
# The app writes Documents/beats.log ("<epoch> <kind> <value>") and this script follows it:
#   time 10:37 -> status bar time, shot <name> -> screenshot then an ack file, end -> stop.
# Both passes wait for a "go" file, so a slow launch never shifts the timeline.
set -uo pipefail

PHONE_BUNDLE=com.ziyi0619.sora
WATCH_BUNDLE=com.ziyi0619.sora.watchkitapp
PHONE_APP=build/dd/Build/Products/Debug-iphonesimulator/SORA.app
WATCH_APP="build/dd/Build/Products/Debug-watchsimulator/SORA Watch.app"
mkdir -p out

now() { perl -MTime::HiRes=time -e 'printf "%.3f\n", time'; }

boot() {
  xcrun simctl boot "$1" 2> /dev/null || true
  xcrun simctl bootstatus "$1" -b > /dev/null
}

# Full override once per device, then only the time per beat.
status_full() {
  xcrun simctl status_bar "$1" override --time "$2" --dataNetwork 5g --wifiMode active --wifiBars 3 \
    --cellularMode active --cellularBars 4 --operatorName "" --batteryState discharging --batteryLevel 72 \
    > /dev/null 2>&1 || status_time "$1" "$2"
}
STATUS_OK=1
status_time() {
  [ $STATUS_OK -eq 1 ] || return 0
  xcrun simctl status_bar "$1" override --time "$2" > /dev/null 2>&1 \
    || { echo "  (status bar override not supported on this device; skipping it from now on)"; STATUS_OK=0; }
}

pass() { # udid bundle demo name video|stills first-time
  local udid=$1 bundle=$2 demo=$3 name=$4 kind=$5 first=$6
  local dir="out/$name"
  mkdir -p "$dir/screens"
  echo "== $name: $kind pass (-demo $demo)"
  xcrun simctl terminate "$udid" "$bundle" > /dev/null 2>&1 || true
  status_time "$udid" "$first"
  sleep 1
  local data docs log
  data=$(xcrun simctl get_app_container "$udid" "$bundle" data)
  docs="$data/Documents"
  mkdir -p "$docs"
  log="$docs/beats.log"
  rm -f "$log" "$docs/go" "$docs"/ack-*

  local rec="" t0=0
  if [ "$kind" = video ]; then
    xcrun simctl io "$udid" recordVideo --codec=h264 --force "$dir/raw.mp4" > "$dir/record.log" 2>&1 &
    rec=$!
    local waited=0
    until grep -q "Recording started" "$dir/record.log" 2> /dev/null; do
      sleep 0.05; waited=$((waited + 1)); [ $waited -gt 300 ] && { echo "  recorder did not start"; break; }
    done
    t0=$(now)
  fi

  local args=(-demo "$demo" -sync 1)
  [ "$kind" = stills ] && args+=(-stills 1)
  xcrun simctl launch "$udid" "$bundle" "${args[@]}" > /dev/null
  # Let the first frame settle (map tiles, sheet), then start the timeline.
  sleep 2.5
  touch "$docs/go"

  local n=0 ended=0 start=$SECONDS go="" line epoch event value
  while [ $ended -eq 0 ] && [ $((SECONDS - start)) -lt 240 ]; do
    if [ -f "$log" ]; then
      while IFS= read -r line; do
        n=$((n + 1))
        read -r epoch event value <<< "$line"
        case "$event" in
          go) go=$epoch ;;
          time) status_time "$udid" "$value" ;;
          shot)
            xcrun simctl io "$udid" screenshot "$dir/screens/$value.png" > /dev/null 2>&1 \
              && echo "  shot $value" || echo "  shot $value FAILED"
            touch "$docs/ack-$value" ;;
          end) ended=1 ;;
        esac
      done < <(tail -n +$((n + 1)) "$log")
    fi
    sleep 0.05
  done
  [ $ended -eq 1 ] || echo "  demo did not finish in time"

  if [ -n "$rec" ]; then
    sleep 1.5
    kill -INT "$rec" 2> /dev/null
    wait "$rec" 2> /dev/null
    cp "$log" "$dir/beats.log" 2> /dev/null || true
    if [ -n "$go" ]; then echo "$go - $t0" | bc -l > "$dir/trim.txt"; else echo 0 > "$dir/trim.txt"; fi
    echo "  video starts at the go signal, $(cat "$dir/trim.txt")s into the raw recording"
  else
    cp "$log" "$dir/beats-stills.log" 2> /dev/null || true
  fi
  xcrun simctl terminate "$udid" "$bundle" > /dev/null 2>&1 || true
}

demo() { # udid bundle demo name first-time
  pass "$1" "$2" "$3" "$4" video "$5"
  pass "$1" "$2" "$3" "$4" stills "$5"
}

# ---------- iPhone ----------
echo "Booting $PHONE_NAME ($PHONE_OS) $PHONE_UDID"
boot "$PHONE_UDID"
xcrun simctl ui "$PHONE_UDID" appearance light || true
status_full "$PHONE_UDID" "10:34"
xcrun simctl install "$PHONE_UDID" "$PHONE_APP"

# Warm up the first launch and the map tiles.
xcrun simctl launch "$PHONE_UDID" "$PHONE_BUNDLE" > /dev/null
sleep 25
xcrun simctl io "$PHONE_UDID" screenshot out/warmup-phone.png > /dev/null 2>&1 || true
xcrun simctl terminate "$PHONE_UDID" "$PHONE_BUNDLE" > /dev/null 2>&1 || true

demo "$PHONE_UDID" "$PHONE_BUNDLE" walker walker "10:34"
demo "$PHONE_UDID" "$PHONE_BUNDLE" help help "10:34"
demo "$PHONE_UDID" "$PHONE_BUNDLE" mom mom "10:37"
xcrun simctl shutdown "$PHONE_UDID" || true

# ---------- Apple Watch ----------
STATUS_OK=1
echo "Booting $WATCH_NAME ($WATCH_OS) $WATCH_UDID"
boot "$WATCH_UDID"
status_full "$WATCH_UDID" "10:34"
xcrun simctl install "$WATCH_UDID" "$WATCH_APP"
xcrun simctl launch "$WATCH_UDID" "$WATCH_BUNDLE" > /dev/null
sleep 12
xcrun simctl terminate "$WATCH_UDID" "$WATCH_BUNDLE" > /dev/null 2>&1 || true

demo "$WATCH_UDID" "$WATCH_BUNDLE" walker watch-walker "10:34"
demo "$WATCH_UDID" "$WATCH_BUNDLE" help watch-help "10:34"
xcrun simctl shutdown "$WATCH_UDID" || true

echo "Screens:"
find out -name '*.png' | sort
