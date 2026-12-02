# Release review build

December 2, 2026. `flutter build apk --release --build-number 2` passed after the final app changes. APK size: approximately 55.8 MB. SHA256: cd06bafcec9954f8b732517ddd89ef1df479dd0b3d7272ee808614273558df0b.

The exact APK was installed with the Android SDK on the separate Pixel 4 AVD and cold-launched successfully. The real signed-out FocusNFlow workspace, navigation and Sign in to continue control were visually inspected in design/release-launch.png. The installation uses the project's existing local debug signing certificate for class review; this is not a Play Store-signed release. An XML hierarchy dump did not expose matching text nodes, so it is not claimed as an automated semantic assertion.

The fuller workflow verification is the separate installed native integration suite against local Firebase emulators, not this production-configured release launch. The release defaults to the dedicated production Firebase project; Google setup, paid Functions/Storage deployment and external service evidence remain pending. A successful build/install alone does not complete those services or final submission.
