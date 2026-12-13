#!/bin/bash
# Boots the simulators and plays every demo twice:
#   1. a video pass: the timeline runs straight through while the screen is recorded;
#   2. a stills pass: the timeline freezes at each beat until its screenshot is taken.
# The app writes Documents/beats.log ("<epoch> <kind> <value>") and this script follows it:
#   time 10:37 -> status bar time, shot <name> -> screenshot then an ack file, end -> stop.
# Both passes wait for a "go" file, so a slow launch never shifts the timeline.
# MODE=quick takes the stills only; MODE=full (the default) also records video.
# ONLY="walking help" limits the run to those demos.
set -uo pipefail
MODE=${MODE:-full}
ONLY=${ONLY:-}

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
CLOCK=status # "status": simctl status bar override; "mac": move the Mac's own clock (watch)
STATUS_SHOWN=/tmp/sora-status-shown
status_time() {
  if [ "$CLOCK" = mac ]; then
    if [ -n "${PHONE_MAC_UDID:-}" ] && [ "$1" = "$PHONE_MAC_UDID" ]; then mac_time_lead "$2"; else mac_time "$2"; fi
    return
  fi
  [ $STATUS_OK -eq 1 ] || return 0
  [ "$(cat "$STATUS_SHOWN" 2> /dev/null)" = "$1 $2" ] && return 0
  xcrun simctl status_bar "$1" override --time "$2" > /dev/null 2>&1 \
    && echo "$1 $2" > "$STATUS_SHOWN" \
    || { echo "  (status bar override not supported on this device; skipping it from now on)"; STATUS_OK=0; }
}

# Status bar changes run in the background, one after another, so following the log never stalls.
STATUS_JOB=""
# Only the latest story time matters: a change that arrives while another is still being applied
# replaces it, so the clock never lags minutes behind the story.
STATUS_WANT=/tmp/sora-status-want
status_async() { # udid time
  echo "$2" > "$STATUS_WANT"
  if [ -n "$STATUS_JOB" ] && kill -0 "$STATUS_JOB" 2> /dev/null; then return; fi
  (
    applied=""
    while true; do
      want=$(cat "$STATUS_WANT")
      [ "$want" = "$applied" ] && break
      s=$(now); status_time "$1" "$want"; e=$(now)
      awk -v a="$s" -v b="$e" -v t="$want" 'BEGIN { d = b - a; if (d > 0.8) printf "  status bar %s took %.1fs\n", t, d }'
      applied=$want
    done
  ) &
  STATUS_JOB=$!
}
status_wait() {
  if [ -n "$STATUS_JOB" ]; then wait "$STATUS_JOB" 2> /dev/null; STATUS_JOB=""; fi
}

# The watch Simulator has no status bar override and shows the Mac's time. For the watch passes
# the runner's Mac goes into a time zone where it is 10 PM, and its minutes follow the story.
# Every jump stays within the hour, and the clock is put back afterwards.
MAC_TZ=""
mac_clock_on() {
  local off=$(( (22 - 10#$(date -u +%H) + 24) % 24 ))
  [ $off -gt 14 ] && off=$((off - 24))
  if [ $off -gt 0 ]; then MAC_TZ="Etc/GMT-$off"; elif [ $off -lt 0 ]; then MAC_TZ="Etc/GMT+$((-off))"; else MAC_TZ="Etc/GMT"; fi
  ORIGINAL_TZ=$(readlink /etc/localtime)
  sudo systemsetup -setusingnetworktime off > /dev/null 2>&1 || true
  sudo ln -sf "/usr/share/zoneinfo/$MAC_TZ" /etc/localtime
  CLOCK=mac
  echo "Mac clock: time zone $MAC_TZ, minutes follow the story"
}
mac_time() { # 10:34 -> 10:34 PM in MAC_TZ
  local stamp
  stamp=$(TZ="$MAC_TZ" python3 -c "
import datetime
h, m = map(int, '$1'.split(':'))
now = datetime.datetime.now().astimezone()
if (now.hour, now.minute) != (h % 12 + 12, m):
    t = now.replace(hour=h % 12 + 12, minute=m, second=1, microsecond=0)
    print(t.astimezone(datetime.timezone.utc).strftime('%m%d%H%M%Y.%S'))")
  # Already on that minute: leave the clock alone so it never steps backwards (but still nudge the watch).
  [ -n "$stamp" ] && { sudo date -u "$stamp" > /dev/null || echo "  (could not set the Mac clock to $1)"; }
  # Tell the watch the clock changed so its time redraws now, not at the next minute.
  if [ -n "${WATCH_UDID:-}" ]; then
    xcrun simctl spawn "$WATCH_UDID" notifyutil -p com.apple.system.clock_set > /dev/null 2>&1 || true
    xcrun simctl spawn "$WATCH_UDID" notifyutil -p SignificantTimeChangeNotification > /dev/null 2>&1 || true
  fi
}
# The arrival and the film turn to 10:42 as her pin reaches the door. The status bar override lags
# 1.5 to 2.2 s, unevenly, so those two video passes run the phone on the Mac's own clock: the app
# announces each story time MAC_LEAD s early, and the clock is set MAC_LEAD s before that minute,
# so the minute turns on the beat.
MAC_LEAD=2
PHONE_MAC_UDID=""
phone_clock_nudge() {
  [ -n "$PHONE_MAC_UDID" ] || return 0
  xcrun simctl spawn "$PHONE_MAC_UDID" notifyutil -p com.apple.system.clock_set > /dev/null 2>&1 || true
  xcrun simctl spawn "$PHONE_MAC_UDID" notifyutil -p SignificantTimeChangeNotification > /dev/null 2>&1 || true
}
phone_mac_on() { # udid first-time
  xcrun simctl status_bar "$1" clear > /dev/null 2>&1 || true
  xcrun simctl status_bar "$1" override --dataNetwork 5g --wifiMode active --wifiBars 3 \
    --cellularMode active --cellularBars 4 --operatorName "" --batteryState discharging --batteryLevel 72 \
    > /dev/null 2>&1 || true
  rm -f "$STATUS_SHOWN"
  mac_clock_on
  mac_time "$2"
  PHONE_MAC_UDID=$1
  phone_clock_nudge
}
phone_mac_off() { # udid time
  PHONE_MAC_UDID=""
  mac_clock_off
  rm -f "$STATUS_SHOWN"
  status_full "$1" "$2"
}
mac_time_lead() { # 10:42, one minute on: the Mac clock at 10:41:58 PM, so the minute turns on the beat
  local plan
  plan=$(TZ="$MAC_TZ" python3 -c "
import datetime
h, m = map(int, '$1'.split(':'))
now = datetime.datetime.now().astimezone()
target = now.replace(hour=h % 12 + 12, minute=m, second=0, microsecond=0)
if (now.hour, now.minute) == (target.hour, target.minute):
    print('same')
elif target - now.replace(second=0, microsecond=0) == datetime.timedelta(minutes=1):
    t = target - datetime.timedelta(seconds=$MAC_LEAD)
    print('lead ' + t.astimezone(datetime.timezone.utc).strftime('%m%d%H%M%Y.%S') if t > now else 'jump')
else:
    print('jump')")
  case "$plan" in
    same) return 0 ;;
    lead*) sudo date -u "${plan#lead }" > /dev/null || echo "  (could not set the Mac clock to $1)"
           echo "  clock: $1 turns in ${MAC_LEAD}s" ;;
    *) # Several minutes on: no way to hold the old minute, so set it on the beat itself.
       sleep "$MAC_LEAD"; mac_time "$1"; echo "  clock: jumped to $1" ;;
  esac
  phone_clock_nudge
}
mac_clock_off() {
  CLOCK=status
  sudo ln -sf "${ORIGINAL_TZ:-/usr/share/zoneinfo/UTC}" /etc/localtime
  sudo sntp -sS time.apple.com > /dev/null 2>&1 || true
  sudo systemsetup -setusingnetworktime on > /dev/null 2>&1 || true
  echo "Mac clock restored: $(date -u)"
}

pass() { # udid bundle demo name video|stills first-time
  local udid=$1 bundle=$2 demo=$3 name=$4 kind=$5 first=$6
  local dir="out/$name"
  mkdir -p "$dir/screens"
  echo "== $name: $kind pass (-demo $demo)"
  xcrun simctl terminate "$udid" "$bundle" > /dev/null 2>&1 || true
  local macpass=0
  # The Mac-clock mode (phone_mac_on) is kept for reference but off: the simulator's status bar
  # turned late after a clock jump, and jumps of several minutes dropped story times.
  if [ "${PHONE_MAC_CLOCK:-0}" = 1 ] && [ "$kind" = video ] && [ "$udid" = "$PHONE_UDID" ] && { [ "$demo" = arrival ] || [ "$demo" = film ]; }; then macpass=1; fi
  if [ $macpass = 1 ]; then phone_mac_on "$udid" "$first"; else status_time "$udid" "$first"; fi
  sleep 1
  local data docs log
  data=$(xcrun simctl get_app_container "$udid" "$bundle" data)
  docs="$data/Documents"
  mkdir -p "$docs"
  log="$docs/beats.log"
  rm -f "$log" "$docs/go" "$docs"/ack-*

  local rec="" t0=0
  if [ "$kind" = video ]; then
    xcrun simctl io "$udid" recordVideo --codec=h264 --mask=ignored --force "$dir/raw.mp4" > "$dir/record.log" 2>&1 &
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

  # Count loops rather than read the clock: on the watch the Mac's clock moves with the story.
  local n=0 ended=0 loops=0 go="" line epoch event value
  while [ $ended -eq 0 ] && [ $loops -lt 3600 ]; do
    loops=$((loops + 1))
    if [ -f "$log" ]; then
      while IFS= read -r line; do
        n=$((n + 1))
        read -r epoch event value <<< "$line"
        case "$event" in
          go) go=$epoch ;;
          time) status_async "$udid" "$value" ;;
          bars) status_wait; xcrun simctl status_bar "$udid" override --cellularBars "$value" > /dev/null 2>&1 || true ;;
          shot)
            status_wait
            # The bar can draw a beat after simctl returns: give it time before the picture.
            sleep 0.5
            xcrun simctl io "$udid" screenshot --mask=ignored "$dir/screens/$value${SHOT_SUFFIX:-}.png" > /dev/null 2>&1 \
              && echo "  shot $value${SHOT_SUFFIX:-}" || echo "  shot $value${SHOT_SUFFIX:-} FAILED"
            touch "$docs/ack-$value" ;;
          end) ended=1 ;;
        esac
      done < <(tail -n +$((n + 1)) "$log")
    fi
    sleep 0.05
  done
  [ $ended -eq 1 ] || echo "  demo did not finish in time"
  status_wait

  if [ -n "$rec" ]; then
    sleep 1.5
    kill -INT "$rec" 2> /dev/null
    wait "$rec" 2> /dev/null
    cp "$log" "$dir/beats.log" 2> /dev/null || true
    [ $macpass = 1 ] && phone_mac_off "$udid" "$first"
    if [ -n "$go" ]; then echo "$go - $t0" | bc -l > "$dir/trim.txt"; else echo 0 > "$dir/trim.txt"; fi
    echo "  video starts at the go signal, $(cat "$dir/trim.txt")s into the raw recording"
  else
    cp "$log" "$dir/beats-stills.log" 2> /dev/null || true
  fi
  xcrun simctl terminate "$udid" "$bundle" > /dev/null 2>&1 || true
}

demo() { # udid bundle demo name first-time
  if [ -n "$ONLY" ] && [[ " $ONLY " != *" $4 "* ]]; then return; fi
  [ "$MODE" = full ] && pass "$1" "$2" "$3" "$4" video "$5"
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

# Login, then Home: before she walks, pulled up, Choose tonight, Ana walking, back on Home; Midnight; the modes
demo "$PHONE_UDID" "$PHONE_BUNDLE" login login "10:28"
demo "$PHONE_UDID" "$PHONE_BUNDLE" home home "10:29"
demo "$PHONE_UDID" "$PHONE_BUNDLE" home-midnight home-midnight "10:29"
demo "$PHONE_UDID" "$PHONE_BUNDLE" home-nightout home-nightout "11:08"
demo "$PHONE_UDID" "$PHONE_BUNDLE" home-commute home-commute "11:40"
demo "$PHONE_UDID" "$PHONE_BUNDLE" home-traveling home-traveling "9:07"
# Mei's phone, flows 1 to 6
demo "$PHONE_UDID" "$PHONE_BUNDLE" start start "10:29"
demo "$PHONE_UDID" "$PHONE_BUNDLE" walking walking "10:34"
demo "$PHONE_UDID" "$PHONE_BUNDLE" midnight midnight "10:34"
demo "$PHONE_UDID" "$PHONE_BUNDLE" help help "10:34"
demo "$PHONE_UDID" "$PHONE_BUNDLE" helpfail helpfail "10:34"
demo "$PHONE_UDID" "$PHONE_BUNDLE" signal signal "10:34"
demo "$PHONE_UDID" "$PHONE_BUNDLE" duress duress "10:34"
demo "$PHONE_UDID" "$PHONE_BUNDLE" who who "10:34"
demo "$PHONE_UDID" "$PHONE_BUNDLE" checkin checkin "10:34"
demo "$PHONE_UDID" "$PHONE_BUNDLE" missed missed "10:35"
demo "$PHONE_UDID" "$PHONE_BUNDLE" arrival arrival "10:41"
demo "$PHONE_UDID" "$PHONE_BUNDLE" arrival-rm arrival-rm "10:41"
# Flow 14: report what happened, after a walk where she asked for help; flow 16: Dating & Nights Out
demo "$PHONE_UDID" "$PHONE_BUNDLE" report report "10:44"
demo "$PHONE_UDID" "$PHONE_BUNDLE" streetlight streetlight "10:44"
demo "$PHONE_UDID" "$PHONE_BUNDLE" nightout nightout "10:40"
demo "$PHONE_UDID" "$PHONE_BUNDLE" nightout-midnight nightout-midnight "11:08"
demo "$PHONE_UDID" "$PHONE_BUNDLE" commute-midnight commute-midnight "11:40"
demo "$PHONE_UDID" "$PHONE_BUNDLE" travel travel "9:12"
demo "$PHONE_UDID" "$PHONE_BUNDLE" newmode newmode "6:40"
# Flows 9 to 11 (Sustainability)
demo "$PHONE_UDID" "$PHONE_BUNDLE" ana ana "10:44"
demo "$PHONE_UDID" "$PHONE_BUNDLE" commute commute "11:31"
xcrun simctl status_bar "$PHONE_UDID" override --cellularBars 4 > /dev/null 2>&1 || true
demo "$PHONE_UDID" "$PHONE_BUNDLE" circle circle "10:44"
# The Protect and Circle tabs
demo "$PHONE_UDID" "$PHONE_BUNDLE" protect protect "10:45"
demo "$PHONE_UDID" "$PHONE_BUNDLE" circle-tab circle-tab "10:44"
demo "$PHONE_UDID" "$PHONE_BUNDLE" you you "10:45"
demo "$PHONE_UDID" "$PHONE_BUNDLE" you-midnight you-midnight "10:45"
demo "$PHONE_UDID" "$PHONE_BUNDLE" circle-walk circle-walk "10:34"
# Mom's phone
demo "$PHONE_UDID" "$PHONE_BUNDLE" mom-start mom-start "10:29"
demo "$PHONE_UDID" "$PHONE_BUNDLE" mom-help mom-help "10:34"
demo "$PHONE_UDID" "$PHONE_BUNDLE" mom-signal mom-signal "10:34"
demo "$PHONE_UDID" "$PHONE_BUNDLE" mom-duress mom-duress "10:34"
demo "$PHONE_UDID" "$PHONE_BUNDLE" mom-privacy mom-privacy "11:47"
demo "$PHONE_UDID" "$PHONE_BUNDLE" mom-nosignal mom-nosignal "11:47"
demo "$PHONE_UDID" "$PHONE_BUNDLE" mom-offroute mom-offroute "11:33"
demo "$PHONE_UDID" "$PHONE_BUNDLE" mom-checkin mom-checkin "10:35"
demo "$PHONE_UDID" "$PHONE_BUNDLE" mom-missed mom-missed "10:36"
demo "$PHONE_UDID" "$PHONE_BUNDLE" mom-arrival mom-arrival "10:41"
# Flow 7: Lock Screen and Dynamic Island stages
demo "$PHONE_UDID" "$PHONE_BUNDLE" lockscreen lockscreen "10:34"
demo "$PHONE_UDID" "$PHONE_BUNDLE" lockscreen-checkin lockscreen-checkin "10:35"
demo "$PHONE_UDID" "$PHONE_BUNDLE" island island "10:34"
# The film: one continuous walk, video only
if [ "$MODE" = full ] && { [ -z "$ONLY" ] || [[ " $ONLY " == *" film "* ]]; }; then
  pass "$PHONE_UDID" "$PHONE_BUNDLE" film film video "10:29"
fi
# The arc: Home, the walk started in place, Mom's words, the check-in, Home safe. Video only.
if [ "$MODE" = full ] && { [ -z "$ONLY" ] || [[ " $ONLY " == *" arc "* ]]; }; then
  pass "$PHONE_UDID" "$PHONE_BUNDLE" arc arc video "10:29"
fi

# ---------- Accessibility passes: large text and Increase Contrast ----------
a11y_shot() { # name demo seek time
  xcrun simctl terminate "$PHONE_UDID" "$PHONE_BUNDLE" > /dev/null 2>&1 || true
  status_time "$PHONE_UDID" "$4"
  xcrun simctl launch "$PHONE_UDID" "$PHONE_BUNDLE" -demo "$2" -seek "$3" > /dev/null
  sleep 6
  xcrun simctl io "$PHONE_UDID" screenshot "out/accessibility/$1.png" > /dev/null 2>&1 \
    && echo "  shot accessibility/$1" || echo "  shot accessibility/$1 FAILED"
}
if [ -z "$ONLY" ] || [[ " $ONLY " == *" a11y "* ]]; then
  echo "== accessibility passes"
  mkdir -p out/accessibility
  # AX1: every sheet stacks, and her pin sits in the clear band between the card and the sheet.
  xcrun simctl ui "$PHONE_UDID" content_size accessibility-medium || echo "  (content_size not available)"
  a11y_shot 3.1A-ax1 walking 1.3 "10:34"
  a11y_shot 4.4A-ax1 help 6.7 "10:34"
  a11y_shot 6.1A-ax1 missed 2.9 "10:36"
  a11y_shot 6.2bA-ax1 missed 8.3 "10:38"
  xcrun simctl ui "$PHONE_UDID" content_size accessibility-extra-large || echo "  (content_size not available)"
  a11y_shot 3.3-ax-xl walking 7.7 "10:34"
  a11y_shot 6.2b-ax-xl missed 8.3 "10:38"
  a11y_shot 1.3-ax-xl arrival 5.1 "10:42"
  xcrun simctl ui "$PHONE_UDID" content_size large || true
  xcrun simctl ui "$PHONE_UDID" increase_contrast enabled || echo "  (increase_contrast not available)"
  a11y_shot 3.1-increase-contrast walking 1.3 "10:34"
  a11y_shot 3.3-increase-contrast walking 7.7 "10:34"
  # Every audited screen with Increase Contrast, so each extra contrast flag can be measured.
  mkdir -p out/accessibility/ic
  while read -r shot demo seek; do
    [ -n "$shot" ] || continue
    xcrun simctl terminate "$PHONE_UDID" "$PHONE_BUNDLE" > /dev/null 2>&1 || true
    xcrun simctl launch "$PHONE_UDID" "$PHONE_BUNDLE" -demo "$demo" -seek "$seek" > /dev/null
    sleep 6
    xcrun simctl io "$PHONE_UDID" screenshot "out/accessibility/ic/$shot.png" > /dev/null 2>&1 || echo "  ic/$shot FAILED"
  done < <(sed -nE 's/.*audit\("([^"]+)", \["-demo", "([^"]+)", "-seek", "([0-9.]+)".*/\1 \2 \3/p' UITests/AccessibilityAuditTests.swift)
  echo "  shot accessibility/ic: $(ls out/accessibility/ic | wc -l) screens"
  xcrun simctl ui "$PHONE_UDID" increase_contrast disabled || true
  # The same screens with default settings, for the comparison.
  mkdir -p out/accessibility/plain
  while read -r shot demo seek; do
    [ -n "$shot" ] || continue
    xcrun simctl terminate "$PHONE_UDID" "$PHONE_BUNDLE" > /dev/null 2>&1 || true
    xcrun simctl launch "$PHONE_UDID" "$PHONE_BUNDLE" -demo "$demo" -seek "$seek" > /dev/null
    sleep 6
    xcrun simctl io "$PHONE_UDID" screenshot "out/accessibility/plain/$shot.png" > /dev/null 2>&1 || echo "  plain/$shot FAILED"
  done < <(sed -nE 's/.*audit\("([^"]+)", \["-demo", "([^"]+)", "-seek", "([0-9.]+)".*/\1 \2 \3/p' UITests/AccessibilityAuditTests.swift)
  # simctl has no Reduce Transparency switch; try the accessibility preference behind it, and
  # say whether the app saw it (the still matches the plain one if it didn't).
  if xcrun simctl spawn "$PHONE_UDID" defaults write com.apple.Accessibility EnhancedBackgroundContrastEnabled -bool YES; then
    a11y_shot 3.1-reduce-transparency walking 1.3 "10:34"
    xcrun simctl spawn "$PHONE_UDID" defaults write com.apple.Accessibility EnhancedBackgroundContrastEnabled -bool NO || true
  else
    echo "  (could not write the Reduce Transparency preference)"
  fi
  a11y_shot 3.1-plain walking 1.3 "10:34"
fi
xcrun simctl terminate "$PHONE_UDID" "$PHONE_BUNDLE" > /dev/null 2>&1 || true
xcrun simctl shutdown "$PHONE_UDID" || true

# ---------- Apple Watch: 46 mm, then the same demos on 42 mm ----------
# Watch C, "Quiet glass". Stills are named after the board crops (watch-<name>.png); the 42 mm
# pass writes to out/watch42-*/ and adds -42 to every still, so the two sizes never collide.
watch_pass() { # udid label still-suffix
  local udid=$1 label=$2 suffix=$3 prefix=watch
  [ -n "$suffix" ] && prefix=watch42
  WATCH_UDID=$udid   # mac_time nudges this watch to redraw its clock
  SHOT_SUFFIX=$suffix
  STATUS_OK=1
  mac_time "10:34"
  echo "Booting $label $udid"
  boot "$udid"
  xcrun simctl install "$udid" "$WATCH_APP"
  xcrun simctl launch "$udid" "$WATCH_BUNDLE" > /dev/null
  sleep 12
  xcrun simctl terminate "$udid" "$WATCH_BUNDLE" > /dev/null 2>&1 || true

  demo "$udid" "$WATCH_BUNDLE" walking "$prefix-walking" "10:34"
  demo "$udid" "$WATCH_BUNDLE" checkin "$prefix-checkin" "10:35"
  demo "$udid" "$WATCH_BUNDLE" missed "$prefix-missed" "10:36"
  demo "$udid" "$WATCH_BUNDLE" help "$prefix-help" "10:34"
  demo "$udid" "$WATCH_BUNDLE" arrival "$prefix-arrival" "10:42"
  demo "$udid" "$WATCH_BUNDLE" arrival-rm "$prefix-arrival-rm" "10:42"
  demo "$udid" "$WATCH_BUNDLE" commute "$prefix-commute" "11:40"
  demo "$udid" "$WATCH_BUNDLE" night "$prefix-night" "10:34"
  # Watch C with directions (D1 to D28): one demo per walk, then the board's edge cases.
  demo "$udid" "$WATCH_BUNDLE" dir-nightwalk "$prefix-dir-nightwalk" "10:34"
  demo "$udid" "$WATCH_BUNDLE" dir-corner "$prefix-dir-corner" "10:40"
  demo "$udid" "$WATCH_BUNDLE" dir-commute "$prefix-dir-commute" "11:40"
  demo "$udid" "$WATCH_BUNDLE" dir-nightout "$prefix-dir-nightout" "11:08"
  demo "$udid" "$WATCH_BUNDLE" dir-tokyo "$prefix-dir-tokyo" "9:17"
  demo "$udid" "$WATCH_BUNDLE" dir-midnight "$prefix-dir-midnight" "10:39"
  demo "$udid" "$WATCH_BUNDLE" dir-edges "$prefix-dir-edges" "10:39"

  # Larger Text (C14 to C16, and the turn card's D12, D13 and D27): the Simulator's own text size setting when simctl can set it on
  # watchOS, otherwise the same preferred size passed at launch. The method used is logged.
  if [ -z "$ONLY" ] || [[ " $ONLY " == *" watch-a11y "* ]]; then
    echo "== watch larger text ($label)"
    mkdir -p "out/$prefix-a11y/screens"
    local wax wax_args=()
    if xcrun simctl ui "$udid" content_size accessibility-large; then
      wax=simctl
      echo "watch larger text: set with simctl ui content_size accessibility-large" | tee "out/$prefix-a11y/method.txt"
    else
      wax=launch; wax_args=(-UIPreferredContentSizeCategoryName UICTContentSizeCategoryAccessibilityL)
      echo "watch larger text: simctl could not set it on watchOS; passed UICTContentSizeCategoryAccessibilityL at launch" | tee "out/$prefix-a11y/method.txt"
    fi
    local spec name demo seek clock
    for spec in "watch-larger-walking walking 1.3 10:34" "watch-larger-due checkin 2.4 10:35" "watch-larger-missed missed 1.3 10:36" \
                "watch-D12 dir-nightwalk 3.0 10:39" "watch-D13 dir-commute 3.0 11:43" "watch-D27 dir-edges 1.6 10:39"; do
      read -r name demo seek clock <<< "$spec"
      xcrun simctl terminate "$udid" "$WATCH_BUNDLE" > /dev/null 2>&1 || true
      mac_time "$clock"
      xcrun simctl launch "$udid" "$WATCH_BUNDLE" -demo "$demo" -seek "$seek" ${wax_args[@]+"${wax_args[@]}"} > /dev/null
      sleep 6
      xcrun simctl io "$udid" screenshot --mask=ignored "out/$prefix-a11y/screens/$name$suffix.png" > /dev/null 2>&1 \
        && echo "  shot $prefix-a11y/$name$suffix" || echo "  shot $prefix-a11y/$name$suffix FAILED"
    done
    if [ "$wax" = simctl ]; then xcrun simctl ui "$udid" content_size large || true; fi
  fi
  xcrun simctl terminate "$udid" "$WATCH_BUNDLE" > /dev/null 2>&1 || true
  xcrun simctl shutdown "$udid" || true
  SHOT_SUFFIX=""
}
mac_clock_on
watch_pass "$WATCH_UDID" "$WATCH_NAME ($WATCH_OS)" ""
if [ -n "${WATCH42_UDID:-}" ]; then
  watch_pass "$WATCH42_UDID" "${WATCH42_NAME:-42 mm watch} ($WATCH_OS)" "-42"
else
  echo "(no 42 mm watch simulator: skipping the 42 mm pass)"
fi
mac_clock_off

echo "Screens:"
find out -name '*.png' | sort
