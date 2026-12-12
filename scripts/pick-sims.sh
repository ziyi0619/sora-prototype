#!/bin/bash
# Picks an iPhone 17 Pro on iOS 26.5 and the matching Apple Watch at 46 mm and 42 mm, creates
# fresh simulators, and prints KEY=value lines for $GITHUB_ENV.
set -euo pipefail
xcrun simctl list -j runtimes devicetypes > /tmp/simlist.json
python3 - <<'PY'
import json, shlex
d = json.load(open('/tmp/simlist.json'))
runtimes = [r for r in d['runtimes'] if r.get('isAvailable')]
types = {t['name']: t['identifier'] for t in d['devicetypes']}
def ver(r): return [int(x) for x in r['version'].split('.')]
def runtime(platform, prefer):
    c = sorted([r for r in runtimes if r['platform'] == platform], key=ver)
    for p in prefer:
        for r in c:
            if r['version'] == p: return r
    return c[-1]
def devtype(rt, prefer):
    ok = {t['identifier'] for t in rt.get('supportedDeviceTypes', [])}
    for p in prefer:
        if p in types and (not ok or types[p] in ok): return p, types[p]
    raise SystemExit('none of %s on %s' % (prefer, rt['name']))
ios = runtime('iOS', ['26.5'])
watch = runtime('watchOS', ['26.5', '26.4', '26.3', '26.2', '26.1', '26.0'])
pn, pt = devtype(ios, ['iPhone 17 Pro'])
wn, wt = devtype(watch, ['Apple Watch Series 11 (46mm)', 'Apple Watch Series 11 (42mm)',
                          'Apple Watch Ultra 3 (49mm)', 'Apple Watch Series 10 (46mm)'])
# The 42 mm pass: the same watch demos on the smaller display (187 x 223 pt).
w42n, w42t = devtype(watch, ['Apple Watch Series 11 (42mm)', 'Apple Watch Series 10 (42mm)'])
vals = dict(PHONE_TYPE=pt, PHONE_RUNTIME=ios['identifier'], PHONE_NAME=pn, PHONE_OS=ios['version'],
            WATCH_TYPE=wt, WATCH_RUNTIME=watch['identifier'], WATCH_NAME=wn, WATCH_OS=watch['version'],
            WATCH42_TYPE=w42t, WATCH42_NAME=w42n)
with open('/tmp/sims.sh', 'w') as f:
    for k, v in vals.items(): f.write('%s=%s\n' % (k, shlex.quote(v)))
with open('/tmp/sims.env', 'w') as f:
    for k, v in vals.items(): f.write('%s=%s\n' % (k, v))
PY
source /tmp/sims.sh
PHONE_UDID=$(xcrun simctl create "SORA iPhone" "$PHONE_TYPE" "$PHONE_RUNTIME")
WATCH_UDID=$(xcrun simctl create "SORA Watch" "$WATCH_TYPE" "$WATCH_RUNTIME")
WATCH42_UDID=$(xcrun simctl create "SORA Watch 42" "$WATCH42_TYPE" "$WATCH_RUNTIME")
cat /tmp/sims.env
echo "PHONE_UDID=$PHONE_UDID"
echo "WATCH_UDID=$WATCH_UDID"
echo "WATCH42_UDID=$WATCH42_UDID"
