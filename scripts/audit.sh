#!/bin/bash
# Runs Apple's accessibility audit (XCUIApplication.performAccessibilityAudit) on the key
# screens and writes accessibility/audit.txt with one line per issue and a summary on top.
set -uo pipefail
OUT=${AUDIT_OUT:-audit.txt}
NAME=${OUT%.txt}
mkdir -p out/accessibility out/logs
rm -rf "out/accessibility/$NAME.xcresult"
xcodebuild test -project SORA.xcodeproj -scheme SORA -destination "id=$PHONE_UDID" \
  -derivedDataPath build/dd -resultBundlePath "out/accessibility/$NAME.xcresult" \
  CODE_SIGNING_ALLOWED=NO COMPILER_INDEX_STORE_ENABLE=NO \
  > "out/logs/$NAME.log" 2>&1
status=$?
grep -E "error:" "out/logs/$NAME.log" | sort -u | head -40 || true
grep -h "^AUDIT " "out/logs/$NAME.log" | sort -u > /tmp/audit-lines.txt || true
{
  echo "Accessibility audit (performAccessibilityAudit, all audit types)${AUDIT_NOTE:+, $AUDIT_NOTE}, xcodebuild exit $status"
  echo
  echo "Issues per screen:"
  grep " | total | " /tmp/audit-lines.txt | sed -E 's/^AUDIT ([^|]+) \| total \| (.*)$/  \1: \2/'
  echo
  echo "Issues by type:"
  grep -v " | total | " /tmp/audit-lines.txt | awk -F' [|] ' '{print $2}' | sort | uniq -c | sed 's/^/  /'
  echo
  echo "Every issue:"
  grep -v " | total | " /tmp/audit-lines.txt | sed 's/^AUDIT /  /'
} > "out/accessibility/$OUT"
cat "out/accessibility/$OUT"
grep -E "Executed [0-9]+ tests?" "out/logs/$NAME.log" | tail -1
exit 0
