# SORA prototype

SORA is a walking companion for iPhone and Apple Watch. When Mei walks home at night, the people she picks (her circle) can see her walk until she reaches her door. Asking for help is quiet. Her location is shared only while she walks, and it is deleted when she gets home.

This repository holds a native SwiftUI prototype built for iOS 26 and watchOS 26, so it uses Apple's own Liquid Glass. It is a concept for the iF DESIGN AWARD 2027 (UX). GitHub Actions builds it on a Mac, plays scripted demos in the Simulator, and records them. The videos and screenshots are used for the SORA film and website.

The styling is a placeholder for now. The structure, the demo timeline and the recordings are in place, and the look will follow the team's Figma spec.

## What's in it

The iPhone app, SORA, shows Mei's walk on a light Apple map of the Upper West Side. She walks north on Amsterdam Ave from W 72nd St and turns right on W 84th St. A bottom sheet in system Liquid Glass shows the time to home, the check-in timer, Mom's message, Hold for help and End walk. The same app also plays Mom's side of the story, and Mei watching her friend Ana walk home.

The watch app, SORA Watch, shows the same walk on a true black screen: a large check-in timer, and I'm OK and Hold for help, each with a label.

## Demos

Every demo plays the same way each time, so the recordings always match. You pick one with a launch argument:

| Argument | Device | What happens |
|---|---|---|
| `-demo walker` | iPhone, Watch | Walking at 10:32 with Check-in 4:59. At 10:36 the check-in comes due with 0:28 left, she misses it at 10:37, holds I'm OK at 10:38 (next check-in 4:59), walks on and gets home at 10:42. At the door the line of her route trims away and the sheet says "Home safe". |
| `-demo help` | iPhone, Watch | Walking, then a press and hold on Hold for help with its progress and haptics. The status reads "Sending", then "Sent", then "Delivered" once Mom's and Lia's phones confirm it. |
| `-demo helpfail` | iPhone, Watch | The same hold, but the message can't go out: "Couldn't send. Trying again…", with Call 911. |
| `-demo missed` | iPhone, Watch | The check-in comes due at 10:36 and she doesn't answer. At 10:37 Mom and Lia are told, at 10:38 her phone plays a loud sound, and at 10:39 the app offers Call 911. It never calls by itself. Then she holds I'm OK, which tells Mom and Lia she's safe and stops the alert. |
| `-demo mom` | iPhone | Mom's Lock Screen: "Mei missed a check-in · 10:37 PM" with Call Mei, then "Mei tapped I'm OK at 10:38 PM", then "Mei is home · 10:42 PM · Sharing ended", and the app with no map. |
| `-demo friend` | iPhone | Later that night Mei is in Ana's circle: Ana's face on the map, "You can see Ana until she's home", a heart and Call Ana, then "Ana is home". |

Add `-seek 18.8` to jump straight to that second of a demo and hold it there. The accessibility checks use this.

Without an argument the prototype runs freely and you can use it by hand. Press and hold I'm OK or Hold for help, reply to Mom, end the walk, or send love back. On Mom's phone, tap the notification to move the story on. On Mei's phone, touch and hold the card at the top for shortcuts: miss a check-in, arrive home, restart.

When you tap anything during a demo, the demo stops and the prototype carries on by hand from that moment.

You can also start a walk with Siri, Shortcuts or the Action button: "Walk home with Mom & Lia in SORA".

## Accessibility

- Every control has a label and a hint. For example, Hold for help says "Touch and hold to send help quietly to Mom and Lia".
- Text uses Dynamic Type styles, and button heights scale with it. The sheet sizes itself to its content and scrolls if it has to.
- CI runs Apple's accessibility audit (`performAccessibilityAudit`) on the walker, help, Mom and friend screens. The result is in the `accessibility-audit-<run number>` artifact, as `audit.txt` plus the test results.
- CI also takes screenshots at a large accessibility text size and with Increase Contrast on.

## How the recordings are made

The workflow in `.github/workflows/record.yml` runs on GitHub's `macos-26` runners:

1. It installs XcodeGen and ffmpeg with Homebrew and generates `SORA.xcodeproj` from `project.yml`.
2. It creates an iPhone 17 Pro on iOS 26.5 and the matching Apple Watch, then builds both apps for the Simulator.
3. It runs the accessibility audit, then plays each demo while `xcrun simctl io recordVideo` records the screen. The app writes each beat to a small log file. The script follows that log and sets the status bar to the story's time (`xcrun simctl status_bar … override --time 10:37`).
4. It makes an H.264 MP4 of every video at 60 fps, plus a VP9 WebM of the walker film. Both play in any browser.
5. It uploads everything as a workflow artifact named `sora-recordings-<run number>`.

Each demo plays twice. The first pass records the video. The second pass stops at each beat until the script has taken a PNG screenshot, so every still shows exactly that beat.

The watch Simulator can't override its status bar. For the watch passes, the runner's Mac moves into a 10 PM time zone and its clock follows the story's minutes. Afterwards it goes back to normal.

Each run's artifact has one folder per demo, for example `walker`, `help`, `mom` and `watch-walker`. Each folder holds the screenshots, the H.264 video, the raw recording and the beat log. The walker folder also has a WebM. To get WebM copies of every demo, run the workflow by hand and tick "webm_all".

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
