---
title: "New TypingMaster Mac Beta: a more compatible Windows runtime under the hood"
status: draft
---

# TypingMaster for Mac — new beta build with an upgraded Windows compatibility layer

We're releasing a new beta build of TypingMaster for Mac that replaces the Windows-compatibility engine ("Wine") running underneath the app. If you've run into crashes, freezes, or the app failing to start on your Mac, this beta is for you.

## What changed, in plain terms

TypingMaster for Windows runs on Mac through a compatibility layer that translates Windows program calls into macOS equivalents — similar to how some Windows games run on Mac via tools like CrossOver or Proton. Our previous beta used a general-purpose, community-maintained build of this layer. Some users hit crashes during startup or while typing, caused by low-level incompatibilities in that build.

This beta swaps in a build of the same open-source engine (Wine), compiled from the source code published by CodeWeavers (the makers of CrossOver, a well-known commercial Mac/Windows compatibility product). CodeWeavers maintains a large set of fixes and compatibility patches on top of vanilla Wine, and publishes the source as required by its open-source license. We compiled that source ourselves, targeting the same architecture your Mac already runs TypingMaster on, so it's a drop-in replacement — same app, same files, different engine underneath.

## Who this is for

- **Mac users on Apple Silicon (M1/M2/M3/M4, etc.)** running TypingMaster via Rosetta — this is the primary target of this build.
- Anyone who saw TypingMaster **crash, freeze, or fail to launch** on Mac in a previous beta.
- Testers willing to try a beta build and tell us how it behaves on their setup.

It is **not** a native Apple Silicon (arm64) build of TypingMaster — it still runs the Windows version of TypingMaster through compatibility translation, same as before. What's different is which translation engine does the work.

## What to expect

- The app should look and behave exactly like the regular TypingMaster for Mac — same interface, same courses, same typing tests.
- Startup and typing should be noticeably more stable, especially on configurations that previously crashed.
- As with any beta, please report anything that looks off: slow startup, visual glitches, sound issues, or crashes.

## How to install and use it

1. Download the beta zip: **[link to be added once packaged and uploaded]**
2. Unzip it — you'll get `TypingMaster.app` (and a backup/alternate launcher app, if included).
3. Move `TypingMaster.app` to your Applications folder (or run it directly from the unzipped folder).
4. Double-click to launch. The first launch may take a few extra seconds while the compatibility layer initializes — this is normal.
5. If macOS shows a Gatekeeper warning ("cannot be opened because it is from an unidentified developer"), right-click the app, choose **Open**, and confirm in the dialog that appears. You only need to do this once.
6. Use TypingMaster as usual. If you hit a problem, note what you were doing right before it happened (which course, which exercise, how long the app had been open) and send us that description along with your Mac model and macOS version.

## Why we're doing it this way

Building our own Wine engine from CodeWeavers' published source lets us pull in the same compatibility fixes that power their commercial CrossOver product — without needing to depend on a separate third-party project's release schedule or run into its specific bugs. It's more work on our side, but it gives us direct control over fixing Mac-specific crashes as they come up.

## Feedback

This is a beta. If something doesn't work, we want to hear about it — screenshots, crash timing, and your Mac's chip (Intel vs Apple Silicon) and macOS version are the most useful details you can give us.
