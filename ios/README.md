# iOS companion + ReplayKit broadcast extension (scaffold)

This source is the native capture layer for JCC AI Commander. It is not yet a signed/installable iOS app.

## Targets to create in Xcode
1. iOS App target: JCCCommander.
2. Broadcast Upload Extension target: JCCBroadcastUpload.
3. Enable App Groups on both targets and use the same identifier.
4. Replace group.com.example.jcccommander in SampleHandler.swift with the App Group identifier.
5. In the host app, save apiBaseURL, sessionToken, and sessionID to the shared App Group defaults before invoking RPSystemBroadcastPickerView.
6. Production must use HTTPS.
7. Configure signing for both targets with the same Apple Developer Team.

## Capture pipeline
ReplayKit delivers video sample buffers to RPBroadcastSampleHandler. The extension samples at most one frame every 1.5 seconds, converts it to JPEG, and posts it to the gateway. This initial scaffold intentionally does not capture microphone/audio, touch events, or control the game.

## Required before device testing
- A macOS/Xcode build environment (a GitHub Actions macOS runner can compile unsigned artifacts, but device installation requires valid signing/provisioning).
- Apple Developer signing for the host app and broadcast extension.
- A deployed HTTPS backend URL, session token, and OpenAI API key configured as server secrets.
- Replace the example App Group identifier and bundle identifiers.

## Important
ReplayKit broadcast extensions have memory/runtime constraints. This scaffold is a transport proof-of-concept, not a production-tested implementation. Never put the OpenAI API key in the iOS app, extension, or public repository.
