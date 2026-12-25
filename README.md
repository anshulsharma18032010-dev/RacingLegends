# Racing Legends

A native Android arcade-racing prototype built with Kotlin and a custom Canvas game view.

## Current gameplay
- Portrait full-screen driving game
- Three-lane traffic-dodging gameplay
- Tap left/right sides to steer
- Center-bottom control activates a short nitro boost
- Score, increasing difficulty, and locally saved best score
- Crash and restart screen

## Build an APK
Every push to `main` starts the GitHub Actions workflow **Build Racing Legends APK**. You can also start it manually from the **Actions** tab.

When the workflow succeeds:
1. Open the repository's **Actions** tab.
2. Select the latest successful **Build Racing Legends APK** run.
3. Scroll to **Artifacts**.
4. Download `RacingLegends-debug` and extract it to get `app-debug.apk`.
5. Transfer the APK to your Android phone and install it. Android may ask you to allow installation from that file app.

This is a debug APK for testing, not a Play Store release.

## Technical notes
- Android Gradle Plugin 8.7.3
- Kotlin Android plugin 2.0.21
- Java 17
- Compile/target SDK 35; minimum SDK 23

The current version is a 2D arcade prototype. A full 3D driving game with detailed vehicle physics, 3D assets, and open-world environments is a larger follow-on development phase.
