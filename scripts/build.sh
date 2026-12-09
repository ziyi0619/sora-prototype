#!/bin/bash
# Builds one app for its Simulator: scripts/build.sh ios | watch
set -uo pipefail
mkdir -p out/logs
if [ "$1" = ios ]; then scheme="SORA"; dest="id=$PHONE_UDID"; else scheme="SORA Watch"; dest="id=$WATCH_UDID"; fi
xcodebuild -project SORA.xcodeproj -scheme "$scheme" -configuration Debug -destination "$dest" \
  -derivedDataPath build/dd CODE_SIGNING_ALLOWED=NO COMPILER_INDEX_STORE_ENABLE=NO build \
  > "out/logs/build-$1.log" 2>&1
status=$?
grep -E "(error|warning): " "out/logs/build-$1.log" | sort -u | head -100 || true
tail -3 "out/logs/build-$1.log"
exit $status
