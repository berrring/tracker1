# SafeTrack Family

SafeTrack Family is a Russian-first Flutter app for Android, iOS and web. The parent view shows a sample location and tracker status. The child view is a connection screen. A separate USB bench wizard can read device diagnostics and request a fixed test SMS with local approval.

## Run locally

Install the [stable Flutter SDK](https://docs.flutter.dev/install/archive). Connect an Android device or start an emulator, then run these commands from the project directory.

```sh
flutter pub get
flutter gen-l10n
flutter run
```

Select the Android target when prompted. To run iOS, use macOS with Xcode and an iOS simulator or device. The app uses Flutter's Material 3 widgets and runs locally. SDK and package downloads may require network access during setup.

To build a debug APK for an ARM64 Android device, run `flutter build apk --debug --target-platform android-arm64`. On macOS, `flutter build ios --no-codesign` checks the iOS build without code signing.

For a browser preview, run `flutter run -d chrome`. The prebuilt deployment bundle in `public/` can be imported from GitHub into Vercel. See [DEPLOYMENT.md](DEPLOYMENT.md) for deployment details.

## Use SafeTrack

- First-run onboarding explains the map and safe zone before choosing Parent or Child mode. The selected role stays on that installation.
- Parent **Map** shows the last sample position, timestamp, accuracy, battery and connection. Tap **Open in Google Maps** to open the same sample point outside SafeTrack.
- In **Places**, name each place, choose its center on the map, and save the square. The status uses the most recent sample and reports when its accuracy overlaps the boundary.
- In **Settings**, pair with a child’s phone or select **Tracker only** to try pairing from the parent’s phone. Use the sample code shown in the app and review access. Child mode has its own pairing and disconnect actions. These flows store the connection locally.
- **Activity** shows fictional trips and counts distinct visit days per place over 7 or 14 days.
- **Settings** also contains the language switch, notification preferences, tracker preview tools, family account access when configured, and the physical tracker’s USB wizard. Use the local serial utility on systems without Web Serial.
- Mode, zone, connection, notification choices and language are saved on the device or in the browser. Push alerts and live tracker telemetry still require a backend integration.

## Source and localization

- `lib/app/` contains the Material theme, shared UI and navigation shell.
- [DESIGN_SYSTEM.md](DESIGN_SYSTEM.md) documents the shared tokens, components, and accessibility behavior.
- `lib/features/` contains onboarding, the parent map, safe zones, pairing, settings and USB tools.
- `lib/hardware/` and `web/tracker_serial.js` implement the local USB transport and platform fallback.
- [HARDWARE_SETUP.md](HARDWARE_SETUP.md) documents local USB and the serial utility. [firmware/README.md](firmware/README.md) covers the Arduino bench build.
- `lib/data/mock_tracker_repository.dart` provides deterministic state, mock positions, pairing, notification preferences and SOS transitions.
- `lib/l10n/` holds the Russian template, English translations and a partial Kyrgyz translation. Flutter generates the Dart localization files from these sources. The Kyrgyz option uses Russian pending translation review and support for Kyrgyz Material controls.

Run the checks with:

```sh
flutter pub get
flutter gen-l10n
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test
```

## Scope and limitations

Map positions and tracker readings are fictional. The bench setup uses an explicitly chosen USB port and requires physical approval to save contacts or send a fixed test SMS. The firmware starts with its hardware profile disabled until the board revision and connections are checked. Live location, cloud pairing, remote configuration, push notifications and emergency-services integration remain outside this build.

The Windows host's API 37 emulator did not complete boot. Browser and widget tests exercise the shared UI. Building or launching the iOS target requires macOS and Xcode. No Waveshare board was detected for an on-device check.
