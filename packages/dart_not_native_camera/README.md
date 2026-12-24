# Camera preview

Add a path dependency on `packages/dart_not_native_camera` in your Flutter app.
Import `package:dart_not_native_camera/dart_not_native_camera.dart` and call
`installCameraPreview()` before running the app. Use the bridge's
`CameraPreview` widget as usual. The Android native renderer uses a Flutter
slot. Flutter hosts need a platform supported by the camera plugin.
Native iOS and DOM rendering keep their built-in previews.

Declare CAMERA access in the Android manifest and supply NSCameraUsageDescription
on iOS. Audio is disabled. Start with `active: false` until the user asks for
the camera. Handle `denied`, `unavailable` and `error` in `onStatus`.
The adapter closes the camera on pause, disabled ticker mode, removal or
deactivation. Set active to false when obscuring the preview with a dialog.

Run `flutter test` to exercise simulated sessions without device access.
