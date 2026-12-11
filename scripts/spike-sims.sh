#!/bin/bash
# The watch B spike: an iPhone 17 Pro, and Apple Watch Series 11 at 46 mm and 42 mm on the newest
# watchOS. The 46 mm watch is paired with the iPhone for the Smart Stack. Prints KEY=value lines.
set -euo pipefail
xcrun simctl list -j runtimes devicetypes > /tmp/simlist.json
python3 - <<'PY'
import json, shlex
d = json.load(open('/tmp/simlist.json'))
runtimes = [r for r in d['runtimes'] if r.get('isAvailable')]
types = {t['name']: t['identifier'] for t in d['devicetypes']}
def ver(r): return [int(x) for x in r['version'].split('.')]
def newest(platform): return sorted([r for r in runtimes if r['platform'] == platform], key=ver)[-1]
ios, watch = newest('iOS'), newest('watchOS')
need = ['iPhone 17 Pro', 'Apple Watch Series 11 (46mm)', 'Apple Watch Series 11 (42mm)']
missing = [n for n in need if n not in types]
if missing: raise SystemExit('missing device types: %s' % missing)
vals = dict(PHONE_TYPE=types[need[0]], PHONE_RUNTIME=ios['identifier'], PHONE_OS=ios['version'],
            W46_TYPE=types[need[1]], W42_TYPE=types[need[2]], WATCH_RUNTIME=watch['identifier'], WATCH_OS=watch['version'])
with open('/tmp/spike.sh', 'w') as f:
    for k, v in vals.items(): f.write('%s=%s\n' % (k, shlex.quote(v)))
with open('/tmp/spike.env', 'w') as f:
    for k, v in vals.items(): f.write('%s=%s\n' % (k, v))
PY
source /tmp/spike.sh
PHONE_UDID=$(xcrun simctl create "SORA iPhone" "$PHONE_TYPE" "$PHONE_RUNTIME")
WATCH46=$(xcrun simctl create "SORA Watch 46" "$W46_TYPE" "$WATCH_RUNTIME")
WATCH42=$(xcrun simctl create "SORA Watch 42" "$W42_TYPE" "$WATCH_RUNTIME")
PAIR=$(xcrun simctl pair "$WATCH46" "$PHONE_UDID" 2> /dev/null || echo "")
cat /tmp/spike.env
echo "PHONE_UDID=$PHONE_UDID"
echo "WATCH_UDID=$WATCH46"
echo "WATCH46=$WATCH46"
echo "WATCH42=$WATCH42"
echo "PAIR=$PAIR"
