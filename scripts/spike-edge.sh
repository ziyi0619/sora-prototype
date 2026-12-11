#!/bin/bash
# The watch B spike: every edge state on 46 mm and 42 mm, with the system's container shape and
# with the display's shape set explicitly. Screenshots keep the display's own mask (alpha), so the
# corners show whether the edge follows them.
set -uo pipefail
BUNDLE=com.ziyi0619.sora.watchkitapp
APP=$(find build/dd/Build/Products -name "SORA Watch.app" -path "*watchsimulator*" | head -1)
[ -n "$APP" ] || { echo "no watch app built"; exit 1; }
mkdir -p out/edge
for W in 46 42; do
  if [ "$W" = 46 ]; then UDID=$WATCH46; else UDID=$WATCH42; fi
  echo "== ${W} mm ($UDID)"
  xcrun simctl boot "$UDID" > /dev/null 2>&1 || true
  xcrun simctl bootstatus "$UDID" -b > /dev/null
  xcrun simctl install "$UDID" "$APP"
  # The first launch shows nothing worth keeping; let it settle.
  xcrun simctl launch "$UDID" "$BUNDLE" -demo edge -edge full > /dev/null
  sleep 8
  for shape in system explicit; do
    for st in full half empty due missed sound held alert; do
      xcrun simctl terminate "$UDID" "$BUNDLE" > /dev/null 2>&1 || true
      xcrun simctl launch "$UDID" "$BUNDLE" -demo edge -edge "$st" -edgeShape "$shape" > /dev/null
      sleep 3
      if xcrun simctl io "$UDID" screenshot --mask=alpha "out/edge/${W}mm-${shape}-${st}.png" > /dev/null 2>&1; then
        echo "  ${W}mm ${shape} ${st}"
      else
        echo "  ${W}mm ${shape} ${st} FAILED"
      fi
    done
  done
  xcrun simctl io "$UDID" screenshot --mask=ignored "out/edge/${W}mm-explicit-alert-nomask.png" > /dev/null 2>&1 || true
  xcrun simctl terminate "$UDID" "$BUNDLE" > /dev/null 2>&1 || true
  [ "$W" = 46 ] || xcrun simctl shutdown "$UDID" > /dev/null 2>&1 || true
done
ls out/edge | wc -l
