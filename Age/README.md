# Age - Cross-Platform Event Tracker

A minimal, elegant Flutter app for tracking event ages with full iOS and Android support.

**App name:** age

## Cross-Platform Compatibility

This app is **fully cross-platform** and works reliably on both iOS and Android:

- ✅ **All dependencies** support both platforms (shared_preferences, uuid, cupertino_icons)
- ✅ **SafeArea** wrapping ensures proper display on iOS devices with notches/Dynamic Island
- ✅ **Cupertino design system** provides native iOS feel while working seamlessly on Android
- ✅ **No platform-specific code** - uses Flutter's cross-platform APIs throughout
- ✅ **Keyboard handling** adapts automatically to platform keyboard behavior

## Platform-Specific Setup

### Android Configuration

Android icon: Adaptive icon (white square on black background) is configured using vector drawables at:
- `android/app/src/main/res/drawable/*`
- `android/app/src/main/res/mipmap-anydpi-v26/*`

App label is set to `age` in `android/app/src/main/AndroidManifest.xml`.

### iOS Configuration

**App Identity:**
- Display name: `age` (set in `ios/Runner/Info.plist` → `CFBundleDisplayName`)
- Bundle name: `age` (set in `ios/Runner/Info.plist` → `CFBundleName`)

**App Icon:**
To change the iOS app icon, generate PNG images and replace them in:
`ios/Runner/Assets.xcassets/AppIcon.appiconset/`

**Important iOS Notes:**
- The app uses SafeArea throughout to handle notches, Dynamic Island, and home indicator
- No special permissions are required (no camera, location, notifications, etc.)
- Supports iPhone and iPad in portrait and landscape orientations
- Uses system keyboard which adapts to iOS behavior automatically

### Generating Icons (Both Platforms)

To generate icons for both Android and iOS using `flutter_launcher_icons`:

1. Place your icon PNG (square image, e.g. 1024×1024) at `assets/icon.png`
2. Run in PowerShell:

```powershell
cd 'C:\Users\hp\Flutter_apps\Age'
flutter pub get
flutter pub run flutter_launcher_icons:main
```

## Running the App

### iOS (requires macOS with Xcode)
```bash
flutter run -d ios
```

### Android
```bash
flutter run -d android
```

### Both platforms
```bash
flutter run  # Auto-selects connected device
```

## Testing Cross-Platform Compatibility

The app has been designed to work identically on both platforms:

- **Storage:** Uses `shared_preferences` (wraps NSUserDefaults on iOS, SharedPreferences on Android)
- **Clipboard:** Uses Flutter's `Clipboard` API (platform-agnostic)
- **UI:** Cupertino widgets render consistently across platforms
- **Gestures:** Native swipe behaviors work on both iOS and Android
- **Modals:** All dialogs use SafeArea to avoid notch/home indicator conflicts

## Architecture Notes

- **Single codebase** - No conditional platform code needed
- **Minimal dependencies** - Only essential cross-platform packages
- **No native code** - Pure Dart/Flutter implementation
- **Cupertino design** - iOS-style UI that works everywhere
