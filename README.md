# SORA prototype

SORA is a walking companion for iPhone and Apple Watch. When Mei walks home at night, the people she picks (her circle) can see her walk until she reaches her door. Asking for help is quiet. Her location is shared only while she walks, and it is deleted when she gets home.

This repository holds a native SwiftUI prototype for iOS 26 and watchOS 26. It is a concept for the iF DESIGN AWARD 2027 (UX). GitHub Actions builds it on a Mac, plays scripted demos in the Simulator, and records them for the SORA film and website.

The `ui-5.0` branch follows the SORA 5.0 boards in Figma ("SORA 5.0 — Layout and interaction" and "SORA 5.0 — Sustainability"): Manrope and DM Sans, the boards' drawn icons, their glass recipe, the check-in ring and every screen's layout and words.

## What's in it

The iPhone app shows Mei's walk on a muted Apple map of the Upper West Side: north on Amsterdam Ave from W 72nd St, right on W 84th St, home. The floating sheet has the time to home, the check-in ring, Mom's words with today's three replies, End walk and Hold for help. The same app plays Mom's phone, the Lock Screen and Dynamic Island stages, Home, Your circle, and Mei keeping Ana company.

The watch app uses one grid on every screen: the title row with the mode glyph, the ring or the turn in the middle, the main button at y 118 and Hold for help at y 174.

## Demos

Every demo plays the same way each time. Each still is named after its board frame, so `3.2.png` is board 3.2.

| Argument | Boards | What happens |
|---|---|---|
| `-demo arrival` | 1.1 to 1.4 | One minute out, at her door the last stretch draws in, Mom and Lia lift away, the map folds into Tonight's walk, and a heart rises from Mom. `-demo arrival-rm` plays the Reduce Motion version. |
| `-demo start` | 2.1 to 2.4 | She picks Mom and Lia and taps Start. Sharing and directions start at once, the faces land beside hers, and "Mom opened your walk" shows briefly. |
| `-demo walking` | 3.1 to 3.6 | Mom's words beside her face for about four seconds, then in the sheet. She replies, End walk asks first, and she drags the sheet down to compact. `-demo midnight` plays 3.7 and 3.8. |
| `-demo help` | 4.1 to 4.6 | A two-second hold, Sending alert, then Alert sent once it's confirmed. The sheet turns quiet coral. Stopping the alert needs Face ID. `-demo helpfail` shows Face ID not matching, and the alert staying on. |
| `-demo checkin` | 5.1 to 5.4 | The ring runs down, brightens in the last minute, and closes with a check when she taps it. |
| `-demo missed` | 6.1 to 6.3 | Are you okay? At 10:36 Alert sent to Mom & Lia, at 10:37 a sound and a haptic, at 10:38 Call emergency services. SORA never calls by itself. I'm OK stops every step. |
| `-demo lockscreen`, `-demo island` | 7.1 to 7.11 | The Live Activity on the Lock Screen and in the Dynamic Island: one line and the ring, one job per state. |
| `-demo mom-start`, `mom-help`, `mom-checkin`, `mom-missed`, `mom-arrival` | M1 to M6 | Mom's phone for each flow. |
| `-demo ana` | 9.1 to 9.4 | Mei, home, opens Ana's walk, sends a heart ("Sent to Ana"), then Ana is home. |
| `-demo commute` | 10.1 to 10.4 | The late-shift walk from Elm St stop in Commute mint: No signal at 11:47, Back online, Home safe. |
| `-demo circle`, `-demo circle-walk` | 11.1 to 11.5, 11.4b | Your circle: remove Lia, with Keep Lia at the bottom, and How sharing works. |
| `-demo film` | all | One continuous walk: Start, walking, Mom's words, the check-in, arriving home, then Ana's walk. |

On the watch, `-demo walking`, `checkin`, `missed`, `help`, `arrival`, `commute` and `night` play boards 8.1 to 8.9.

Add `-seek 7.7` to jump to that second of a demo and hold it there. The accessibility audit uses this. `-glass liquid` swaps the board's glass for Apple's Liquid Glass.

Without an argument the app opens on Start a walk and everything works by hand. Tapping anything during a demo stops the demo, and the prototype carries on by hand from there.

## Accessibility

- Every control has a label, and the ones that need it have a hint. Hold for help says "Touch and hold to send help quietly to Mom and Lia".
- Text follows Dynamic Type from the boards' sizes.
- CI runs Apple's accessibility audit (`performAccessibilityAudit`) on the key board states and saves `audit.txt` in the `accessibility-audit-<run number>` artifact. It also takes screenshots at a large accessibility text size and with Increase Contrast on.

## How the recordings are made

The workflow in `.github/workflows/record.yml` runs on GitHub's `macos-26` runners:

1. It installs XcodeGen and ffmpeg with Homebrew and generates `SORA.xcodeproj` from `project.yml`.
2. It creates an iPhone 17 Pro on iOS 26.5 and the matching Apple Watch, then builds both apps for the Simulator.
3. It runs the accessibility audit, then plays each demo while `xcrun simctl io recordVideo` records the screen. The app writes each beat to a small log file. The script follows that log and sets the status bar to the story's time (`xcrun simctl status_bar … override --time 10:37`).
4. It makes an H.264 MP4 of every video at 60 fps, plus a VP9 WebM of the film. Both play in any browser.
5. It uploads everything as a workflow artifact named `sora-recordings-<run number>`.

Each demo plays twice. The first pass records the video. The second pass stops at each beat until the script has taken a PNG screenshot, so every still shows exactly that beat.

The watch Simulator can't override its status bar. For the watch passes, the runner's Mac moves into a 10 PM time zone and its clock follows the story's minutes. Afterwards it goes back to normal.

A push runs the quick mode: build, audit and every still. Running the workflow by hand with mode "full" also records the videos and encodes them. Each run's artifact has one folder per demo, for example `walking`, `help`, `mom-help` and `watch-walking`, with the screenshots, the video and the beat log. To get WebM copies of every demo, tick "webm_all".

## Building it yourself

You need a Mac with Xcode 26 and [XcodeGen](https://github.com/yonaskolb/XcodeGen).

```sh
brew install xcodegen
xcodegen generate
open SORA.xcodeproj
```

Choose the SORA or SORA Watch scheme. To play a demo, add `-demo walker` (or `help`, `helpfail`, `missed`, `mom`, `friend`) under Product › Scheme › Edit Scheme › Run › Arguments.

## Project layout

```
project.yml            XcodeGen project: the iPhone app and the watch app
App/Shared/            Story times and copy, the route, the demo timeline, the walk's state
App/iOS/               iPhone screens: Mei's walk, Mom's phone, Ana's walk; the Start walk intent
App/Watch/             Apple Watch screens
UITests/               The accessibility audit
scripts/               Simulator setup, build, audit, recording and encoding used by CI
```

## Notes

- The map is Apple's standard map (MapKit) in muted colors, with no points of interest and no 3D buildings. Street corners for the route come from OpenStreetMap (© OpenStreetMap contributors). Home is a point on the block, not a real address.
- The faces are the team's own avatar photos, cropped from the SORA screens.
- The type is the system font (SF Pro on iPhone, SF Compact on the watch) and the icons are SF Symbols.
- The prototype keeps no location and sends nothing. The route, the messages and the alerts are all part of the script.
