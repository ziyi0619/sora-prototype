#!/bin/bash
# The watch B spike, best effort: the iPhone's Live Activity in the paired watch's Smart Stack.
# The iPhone app starts the activity on its own (-liveActivity 1); a watch UI test turns the
# Digital Crown on the watch face while this takes pictures.
set -uo pipefail
mkdir -p out/stack out/logs
PHONE_UDID=$PHONE_UDID scripts/build.sh ios || { echo "iPhone build failed"; exit 1; }
IOSAPP=$(find build/dd/Build/Products -name "SORA.app" -path "*iphonesimulator*" | head -1)
echo "pair: ${PAIR:-none}"
xcrun simctl boot "$PHONE_UDID" > /dev/null 2>&1 || true
xcrun simctl boot "$WATCH46" > /dev/null 2>&1 || true
xcrun simctl bootstatus "$PHONE_UDID" -b > /dev/null
xcrun simctl bootstatus "$WATCH46" -b > /dev/null
[ -n "${PAIR:-}" ] && xcrun simctl pair_activate "$PAIR" > /dev/null 2>&1 || true
xcrun simctl list pairs | tee out/stack/pairs.txt
xcrun simctl install "$PHONE_UDID" "$IOSAPP"
xcrun simctl launch "$PHONE_UDID" com.ziyi0619.sora -demo smartstack -liveActivity 1 > /dev/null
sleep 10
# With SORA in the background the Dynamic Island shows the Live Activity, which proves it started.
xcrun simctl launch "$PHONE_UDID" com.apple.Preferences > /dev/null 2>&1 || true
sleep 4
xcrun simctl io "$PHONE_UDID" screenshot out/stack/phone.png > /dev/null 2>&1 || true
xcrun simctl io "$WATCH46" screenshot --mask=alpha out/stack/watch-before.png > /dev/null 2>&1 || true
( xcodebuild test -project SORA.xcodeproj -scheme "SORA Watch" -destination "id=$WATCH46" -derivedDataPath build/dd \
    CODE_SIGNING_ALLOWED=NO COMPILER_INDEX_STORE_ENABLE=NO -resultBundlePath out/stack/stack.xcresult \
    -only-testing:SORAWatchUITests/SmartStackTests/testOpenSmartStack > out/logs/stack-test.log 2>&1 ) &
T=$!
for i in $(seq 1 30); do
  sleep 4
  xcrun simctl io "$WATCH46" screenshot --mask=alpha "out/stack/watch-$(printf %02d $i).png" > /dev/null 2>&1 || true
  kill -0 $T 2> /dev/null || break
done
wait $T; echo "watch UI test exit $?"
grep -E "error:|Test Case|passed|failed|\*\* TEST" out/logs/stack-test.log | sort -u | tail -20
# Due: the card gets I'm OK.
xcrun simctl terminate "$PHONE_UDID" com.ziyi0619.sora > /dev/null 2>&1 || true
xcrun simctl launch "$PHONE_UDID" com.ziyi0619.sora -demo smartstack -liveActivity 1 -liveActivityDue 1 > /dev/null
sleep 8
xcrun simctl io "$WATCH46" screenshot --mask=alpha out/stack/watch-due.png > /dev/null 2>&1 || true
ls out/stack | head -50
