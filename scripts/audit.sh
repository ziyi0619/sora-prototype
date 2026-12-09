#!/bin/bash
# Runs Apple's accessibility audit (XCUIApplication.performAccessibilityAudit) on the key
# screens and writes accessibility/audit.txt with one line per issue and a summary on top.
set -uo pipefail
mkdir -p out/accessibility out/logs
rm -rf out/accessibility/audit.xcresult
xcodebuild test -project SORA.xcodeproj -scheme SORA -destination "id=$PHONE_UDID" \
  -derivedDataPath build/dd -resultBundlePath out/accessibility/audit.xcresult \
  CODE_SIGNING_ALLOWED=NO COMPILER_INDEX_STORE_ENABLE=NO \
  > out/logs/audit.log 2>&1
status=$?
grep -E "error:" out/logs/audit.log | sort -u | head -40 || true
grep -h "^AUDIT " out/logs/audit.log | sort -u > /tmp/audit-lines.txt || true
{
  echo "Accessibility audit (performAccessibilityAudit, all audit types), xcodebuild exit $status"
  echo
  echo "Issues per screen:"
  grep " | total | " /tmp/audit-lines.txt | sed -E 's/^AUDIT ([^|]+) \| total \| (.*)$/  \1: \2/'
  echo
  echo "Issues by type:"
  grep -v " | total | " /tmp/audit-lines.txt | awk -F' [|] ' '{print $2}' | sort | uniq -c | sed 's/^/  /'
  echo
  echo "Every issue:"
  grep -v " | total | " /tmp/audit-lines.txt | sed 's/^AUDIT /  /'
} > out/accessibility/audit.txt
cat out/accessibility/audit.txt
grep -E "Executed [0-9]+ tests?" out/logs/audit.log | tail -1
exit 0
