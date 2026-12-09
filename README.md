# SORA prototype

SORA is a walking companion for iPhone and Apple Watch. When Mei walks home at night, the people she picks (her circle) can see her walk until she reaches her door. Asking for help is quiet. Her location is shared only while she walks, and it is deleted when she gets home.

This repository holds a native SwiftUI prototype built for iOS 26 and watchOS 26, so it uses Apple's own Liquid Glass. It is a concept for the iF DESIGN AWARD 2027 (UX). GitHub Actions builds it on a Mac, plays scripted demos in the Simulator, and records them. The videos and screenshots are used for the SORA film and website.

The styling is a placeholder for now. The structure, the demo timeline and the recordings are in place, and the look will follow the team's Figma spec.

## What's in it

- **SORA** (iPhone): Mei's walk on a light Apple map of the Upper West Side, north on Amsterdam Ave from W 72nd St and right on W 84th St. A bottom sheet in system Liquid Glass shows the time to home, the check-in timer, Mom's message, Hold for help and End walk. The same app also plays Mom's side of the story.
- **SORA Watch** (Apple Watch): the walk on a true black screen with a large check-in timer, and labelled I'm OK and Hold for help controls.

## Demos

Every demo plays the same way each time, so the recordings always match. You pick one with a launch argument:

| Argument | Device | What happens |
|---|---|---|
| `-demo walker` | iPhone, Watch | Walking at 10:34, the check-in comes due, she misses it at 10:37, taps I'm OK at 10:38, walks on and gets home at 10:42. At the door the line of her route trims away and the sheet says "Home safe". |
| `-demo help` | iPhone, Watch | Walking, then a press and hold on Hold for help with its progress and haptics, then "Help sent quietly". |
| `-demo mom` | iPhone | Mom's Lock Screen: "Mei missed a check-in · 10:37 PM" with Call Mei, then "Mei tapped I'm OK at 10:38 PM", then "Mei is home · 10:42 PM · Sharing ended", and the app with no map. |

Without an argument the prototype runs freely and you can use it by hand. Tap I'm OK, press and hold Hold for help, reply to Mom, end the walk, or send love back. On Mom's phone, tap the notification to move the story on. On Mei's phone, touch and hold the card at the top for shortcuts: miss a check-in, arrive home, restart.

When you tap anything during a demo, the demo stops and the prototype carries on by hand from that moment.

## How the recordings are made

The workflow in `.github/workflows/record.yml` runs on GitHub's `macos-26` runners:

1. It installs XcodeGen and ffmpeg with Homebrew and generates `SORA.xcodeproj` from `project.yml`.
2. It creates an iPhone 17 Pro on iOS 26.5 and the matching Apple Watch, then builds both apps for the Simulator.
3. It plays each demo while `xcrun simctl io recordVideo` records the screen. The app writes each beat to a small log file, and the script follows it: it sets the status bar to the story's time (`xcrun simctl status_bar … override --time 10:37`) and takes a PNG screenshot once each beat has settled.
4. It makes an H.264 MP4 and a VP9 WebM of every video at 60 fps, which play in any browser.
5. It uploads everything as a workflow artifact named `sora-recordings-<run number>`.

Each run's artifact has one folder per demo (`walker`, `help`, `mom`, `watch-walker`, `watch-help`). Each folder holds the screenshots, the two videos, the raw recording and the beat log.

## Building it yourself

You need a Mac with Xcode 26 and [XcodeGen](https://github.com/yonaskolb/XcodeGen).

```sh
brew install xcodegen
xcodegen generate
open SORA.xcodeproj
```

Choose the SORA or SORA Watch scheme. To play a demo, add `-demo walker` (or `help`, `mom`) under Product › Scheme › Edit Scheme › Run › Arguments.

## Project layout

```
project.yml            XcodeGen project: the iPhone app and the watch app
App/Shared/            Story times and copy, the route, the demo timeline, the walk's state
App/iOS/               iPhone screens: Mei's walk and Mom's phone
App/Watch/             Apple Watch screens
scripts/               Simulator setup, build, recording and encoding used by CI
```

## Notes

- The map is Apple's standard map with muted emphasis and no points of interest. Street corners for the route come from OpenStreetMap (© OpenStreetMap contributors). Home is a point on the block, not a real address.
- The faces are the team's own avatar photos, cropped from the SORA screens.
- The type is the system font (SF Pro on iPhone, SF Compact on the watch) and the icons are SF Symbols.
- The prototype keeps no location and sends nothing. The route, the messages and the alerts are all part of the script.
