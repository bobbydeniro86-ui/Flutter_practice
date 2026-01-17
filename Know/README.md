# Flutter Dec 14 App

Simple Flutter app scaffold (Android target). Created by Copilot.

Prerequisites
- Install Flutter SDK and add `flutter` to your PATH.
- Install Android SDK / Android Studio and set up an emulator or a device.

Quick start (PowerShell)

```powershell
# move to project folder
cd c:\Users\hp\Flutter_dec_14

# (optional) create platform folders for Android/iOS
flutter create .

# fetch dependencies
flutter pub get

# run on connected device or emulator
flutter run -d <device-id>

# build a release APK (after verifying works)
flutter build apk --release
```

Notes
- If `flutter create .` is run, it will generate the `android/` and `ios/` folders required to build platform artifacts.
- Ensure your Android SDK and emulator are configured before running `flutter run`.
