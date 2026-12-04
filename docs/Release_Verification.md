# Release review build

December 2, 2026. `flutter build apk --release --build-number 2` passed after the final app changes. APK size: approximately 55.8 MB. SHA256: cd06bafcec9954f8b732517ddd89ef1df479dd0b3d7272ee808614273558df0b.

The exact APK was installed with the Android SDK on the separate Pixel 4 AVD and cold-launched successfully. The real signed-out FocusNFlow workspace, navigation and Sign in to continue control were visually inspected in design/release-launch.png. The installation uses the project's existing local debug signing certificate for class review; this is not a Play Store-signed release. An XML hierarchy dump did not expose matching text nodes, so it is not claimed as an automated semantic assertion.

The fuller workflow verification is the separate installed native integration suite against local Firebase emulators, not this production-configured release launch. The release defaults to the dedicated production Firebase project; Google setup, paid Functions/Storage deployment and external service evidence remain pending. A successful build/install alone does not complete those services or final submission.

## December 3 connected recording release

`flutter build apk --release --dart-define=USE_FIREBASE_EMULATORS=true --dart-define=CONNECT_FREE_FIREBASE_SERVICES=true` passed, version 1.0.1+4, approximately 55.8 MB. Exact named output: `build/local-demo/FocusNFlow_Connected_Demo.apk`. SHA-256: `5a7c9b62ec3622fcf5f17fecbe9118cd51ba0362a4a50e0dccd419273f5a8e6c`.

ADB installed this exact file on emulator-5556, returned Success, then force-stop and cold launch succeeded. The signed-out workspace was visually inspected in `design/local-demo/connected-release-launch.png`. Actual connected workflow was separately verified with the native integration build: both local triggers through real FCM, denied/granted permission and background tap. The release launch alone is not asserted to rerun that entire workflow. It uses the existing debug certificate and requires local host services; it is not a standalone public backend or Play Store-signed release. Setup: No_Billing_Demo.md. The December 2 published review assets are historical until replaced by a separately verified package.

The final connected APK includes the peer-feedback label/timer changes and serialized notification permission requests. Final install and cold launch succeeded after the exact hash above was built; the actual updated workspace screenshot was inspected. Native feedback evidence separately confirms a real one-minute finish.

## Public package and live release verified

Published December 3 prerelease: https://github.com/ozemoya/focusnflow/releases/tag/review-2026-12-03 . Unauthenticated downloads of the connected APK, live APK and PowerPoint returned HTTP 200 and SHA-256 matched the exact local files. The repository README was also accessible without credentials and linked the current release. Private machine-readable receipt: preview-qa/public-package-check.json. The video is not yet recorded and its access remains unverified.

The normal live release (1.0.1+4, about 55.9 MB) built successfully, was installed over the existing app on emulator-5554 without clearing data, and cold-launched into YOUR STUDY WORKSPACE with the previously verified Google account session preserved. SHA-256: `bd589fd76fdbd60dbf19915f70f6cb2cf9a884ecc495d56b6761ab990cd9f187`. This is a restoration/install check; the earlier actual chooser/login and independent Google provider lookup remain separately documented. Both APKs use the existing debug signing certificate. No course submission occurred.
