# iOS companion + ReplayKit broadcast extensions

The iOS app contains a host app, a Broadcast Upload Extension, and a Broadcast Setup UI Extension.

## Why setup UI is used
The setup UI asks for the HTTPS gateway URL, session token, and session ID at broadcast start. It passes these values to the upload extension through ReplayKit setupInfo. This removes the App Groups entitlement requirement, which makes personal-certificate signing workflows more practical. No Apple Developer membership or signing method is assumed by the source.

## Build and signing
- Generate the Xcode project with XcodeGen.
- Sign the host app and both embedded extensions with the same signing identity.
- Replace the example bundle identifiers in project.yml and the host app's preferred extension identifier with unique identifiers you control.
- Do not add App Groups; the current source does not require them.
- The signing tool must preserve the nested Broadcast Upload and Broadcast Setup UI extensions and sign all embedded bundles consistently.
- The app is not considered installable until the signed build is installed and the ReplayKit broadcast is tested on a real iPhone.

## Capture pipeline
ReplayKit sends video sample buffers to the upload extension. The extension samples at most one frame every 1.5 seconds, converts it to JPEG, and posts it to the gateway. It does not capture microphone/audio or touch events and does not control the game.

Never put the OpenAI API key in the iOS app or extension. The API key belongs only in the backend's server-side environment.
