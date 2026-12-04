# Zoom Meeting SDK — Manual Setup

Native Zoom embedding requires you to manually download SDK binaries from the Zoom App Marketplace and configure them per platform. The Flutter plugin (`flutter_zoom_meeting_sdk`) does **not** bundle them.

Until you complete these steps, the Zoom path shows a config message ("Configure ZOOM_AUTH_ENDPOINT to embed Zoom meetings") instead of crashing — Jitsi video/audio calls keep working.

---

## Prerequisites

1. Sign in to the [Zoom App Marketplace](https://marketplace.zoom.us/).
2. Go to **Develop → Build App → Create → General App**.
3. Under **Features → Embed**, enable **Meeting SDK**.
4. Note your **SDK Key** and **SDK Secret** (Credentials page).

---

## Backend: Generate Zoom JWT signature (Vercel — free, no credit card)

The Flutter app calls a Vercel serverless function before joining a meeting.

### 1. Deploy to Vercel

1. Import the Git repository into Vercel and set the project Root Directory to `coc/` (the folder containing `vercel.json` and `api/`).
2. Add `ZOOM_SDK_KEY` and `ZOOM_SDK_SECRET` as Vercel environment variables. Keep the secret out of Flutter and source control.
3. Deploy from Vercel, or run `vercel --prod` from `coc/`. The endpoint is `/api/signature`; the production URL is `https://coc-omega.vercel.app/api/signature`.

Firebase Hosting and Firestore are deployed separately. The `functions/` folder and Firebase Functions config are legacy; they are not the production Zoom API. Follow the explicit Firebase deploy commands in the project [README](./README.md), and do not deploy Firebase Functions for this setup.

### 2. Set the endpoint in the app

In `lib/screens/study_screen.dart`, set `ZOOM_AUTH_ENDPOINT` to your Vercel URL:

```dart
const zoomAuthEndpoint = String.fromEnvironment(
  'ZOOM_AUTH_ENDPOINT',
  defaultValue: 'https://coc-omega.vercel.app/api/signature',
);
```

Build with:
```bash
flutter build apk --dart-define=ZOOM_AUTH_ENDPOINT=https://coc-omega.vercel.app/api/signature
```

### How it works

The Flutter app sends `{ roomId, meetingNumber }` with its Firebase ID token in the `Authorization` header. The API verifies the token, checks room membership through Firestore, and derives host role from the room owner instead of trusting a client-supplied role. Only the room owner receives a host signature. The Zoom SDK key and secret stay in Vercel environment variables.

---

## Android: add mobilertc.aar

1. In the Zoom App Marketplace, download the **Android Meeting SDK** (`mobilertc.aar`).
2. Place it at:
   ```
   d:\Software\coc_campusconnect\coc\.pub-cache\hosted\pub.dev\flutter_zoom_meeting_sdk-0.0.12\android\mobilertc\mobilertc.aar
   ```
   (The exact version folder matches `flutter_zoom_meeting_sdk: ^0.0.12` in `pubspec.yaml`.)
3. Permissions are already added to `android/app/src/main/AndroidManifest.xml`.
4. Rebuild:
   ```bash
   flutter clean
   flutter pub get
   flutter run
   ```

---

## iOS: add MobileRTC.xcframework + MobileRTCResources.bundle

1. In the Zoom App Marketplace, download the **iOS Meeting SDK**.
2. Unzip it. You'll get:
   - `MobileRTC.xcframework`
   - `MobileRTCResources.bundle`
3. Open `ios/Runner.xcworkspace` in Xcode.
4. Right-click the **Runner** folder → **Add Files to "Runner"**.
5. Select both `MobileRTC.xcframework` and `MobileRTCResources.bundle`.
6. In the file inspector, set **Embed** to **Do Not Embed**.
7. In Xcode: **Runner → Target → General → Frameworks, Libraries, and Embedded Content** → confirm `MobileRTC.xcframework` is set to **Do Not Embed**.
8. Re-sign the framework (required by Zoom):
   ```bash
   codesign --force --deep --sign "Apple Development: ..." MobileRTC.xcframework
   ```
   Replace `"Apple Development: ..."` with your actual Apple Development certificate name.
9. `Info.plist` usage descriptions are already added (`NSCameraUsageDescription`, `NSMicrophoneUsageDescription`, `NSBluetoothAlwaysUsageDescription`, `NSBluetoothPeripheralUsageDescription`).
10. Run `pod install` in `ios/`, then build from Xcode.

---

## What was already added in this change

| File | Change |
|------|--------|
| `pubspec.yaml` | Added `flutter_zoom_meeting_sdk: ^0.0.12` and `http: ^1.2.2` |
| `lib/widgets/zoom_meeting_view.dart` | New widget: gets JWT signature, initializes/authenticates Zoom SDK, joins meeting |
| `lib/screens/study_screen.dart` | `joinMeeting()` pushes `ZoomMeetingView` for Zoom rooms (owner=host role) |
| `lib/screens/study_screen.dart` | Schedule screen: Jitsi/Zoom choice chips + Zoom meeting-ID field |
| `lib/core/models.dart` | `StudyRoom` has `meetingProvider` + `zoomMeetingId`; `meetingUrl` returns Zoom link when provider is zoom |
| `lib/services/db.dart` | `createStudyRoom(..., meetingProvider, zoomMeetingId)`; `startCall(..., audioOnly)` |
| `lib/screens/messages_screen.dart` | Chat appbar: Video call + Audio call buttons |
| `android/app/src/main/AndroidManifest.xml` | Zoom permissions (CAMERA, RECORD_AUDIO, MODIFY_AUDIO_SETTINGS, BLUETOOTH, etc.) |
| `ios/Runner/Info.plist` | Zoom usage descriptions (camera, microphone, Bluetooth) |
| `functions/src/index.ts` | `generateZoomSignature` Cloud Function |
| `functions/package.json`, `tsconfig.json` | Functions build config |
