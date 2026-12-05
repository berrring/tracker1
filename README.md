# Salvus

Salvus is a Russian-first Flutter app for Android, iOS and web. The parent view shows a sample location and tracker status. The child view is a connection screen. A separate USB bench wizard can read device diagnostics and request a fixed test SMS with local approval.

## Try the release

Open the [Salvus web app](https://tracker1-six.vercel.app/). Choose a role, then select **Try demo mode** to explore fictional tracker locations and readings. Appearance supports Light, Dark and System. The [competition demo walkthrough](COMPETITION_DEMO.md) covers the parent and child flows, safe zones, simulated alerts and offline map fallback.

To create an Android release locally, install Flutter and Android Studio, then run:

```sh
flutter pub get
flutter gen-l10n
flutter build apk --release
```

The APK is written to `build/app/outputs/flutter-apk/app-release.apk`. This project's release build currently uses the development debug signing key, so the APK is for local installation and testing. Do not distribute it as a store release. Store publishing requires a separately configured release signing key.

## Run locally

Install the [stable Flutter SDK](https://docs.flutter.dev/install/archive). Connect an Android device or start an emulator, then run these commands from the project directory.

```sh
flutter pub get
flutter gen-l10n
flutter run
```

Select a running Android emulator or a connected Android phone. In Android Studio, pick the device in the toolbar and run `lib/main.dart`. For web, use `flutter run -d chrome`.

On macOS, install Flutter and Xcode with the iOS simulator runtime, accept the Xcode license, then run `flutter doctor -v`. The iOS project uses Swift Package Manager. Use `flutter run` with a booted iOS simulator or `flutter build ios --no-codesign` to check compilation. A physical device or distribution build requires a signing team configured in `ios/Runner.xcworkspace`.

For family account builds and Vercel deployment, see [DEPLOYMENT.md](DEPLOYMENT.md).

## Use Salvus

- First-run onboarding explains the map and safe zone before choosing Parent or Child mode. The selected role stays on that installation.
- Parent **Map** shows the last sample position, timestamp, accuracy, battery and connection. **Directions** offers 2GIS, Google Maps and, on iOS, Apple Maps for the sample point.
- In **Places**, name each place, choose its center on the map, and save the square. The status uses the most recent sample and reports when its accuracy overlaps the boundary.
- In **Settings**, pair with a child’s phone or select **Tracker only** to try pairing from the parent’s phone. Use the sample code shown in the app and review access. Child mode has its own pairing and disconnect actions. These flows store the connection locally.
- **Activity** shows the event timeline and counts distinct fictional visit days per place over 7 or 14 days.
- **Settings** contains language, notification choices, privacy controls and family accounts when configured. **Developer Tools** groups the tracker preview, Reset Demo and USB setup.
- Role, zones, simulation state, pairing, preferences and language persist locally. The [competition demo walkthrough](COMPETITION_DEMO.md) covers a practice run, including offline use.

## Source and localization

- `lib/app/` contains the Material theme, shared UI and navigation shell.
- [DESIGN_SYSTEM.md](DESIGN_SYSTEM.md) documents the shared tokens, components, and accessibility behavior.
- `lib/features/` contains onboarding, the parent map, safe zones, pairing, settings and USB tools.
- `lib/hardware/` and `web/tracker_serial.js` implement the local USB transport and platform fallback.
- [HARDWARE_SETUP.md](HARDWARE_SETUP.md) documents local USB and the serial utility. [firmware/README.md](firmware/README.md) covers the Arduino bench build.
- `lib/data/mock_tracker_repository.dart` provides deterministic state, mock positions, pairing, notification preferences and SOS transitions.
- `lib/l10n/` holds the Russian template and English and Kyrgyz translations. Flutter generates the Dart localization files from these sources. Framework-provided control strings use the existing Russian fallback where Flutter lacks Kyrgyz support.

Run the checks with:

```sh
flutter pub get
flutter gen-l10n
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test
node --test test/mapgl_adapter_test.cjs
```

## Scope and limitations

Map positions and tracker readings are fictional. The bench setup uses an explicitly chosen USB port and requires physical approval to save contacts or send a fixed test SMS. The firmware starts with its hardware profile disabled until the board revision and connections are checked. Live location, cloud pairing, remote configuration, push notifications and emergency-services integration remain outside this build.

The app's tracker and safe-zone flows use fictional sample data. Native iOS builds require macOS and Xcode. USB bench behavior requires compatible hardware for verification. The competition demo uses the simulator under Developer Tools and requires no physical tracker.
