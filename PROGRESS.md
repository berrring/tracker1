# Salvus rebrand

- Rebranded the app, product docs and launcher assets as Salvus. The shield and dart appear in the app, on Android and iOS, and in the web startup screen. The existing firmware protocol label, app IDs, browser storage keys and auth callback URLs keep their compatibility values.
- Parent and Child start with their own empty workspace. Parent setup opens Family account or USB setup. Both roles can explicitly enter and exit Demo mode. The selected role, demo preference and Light, Dark or System appearance persist independently. Account sample trackers also require Demo mode in the UI.
- Both themes have their own MapLibre and illustrated map colors. 2GIS walking directions use the provider's documented app and web URLs with fictional longitude-first coordinates. Flutter analyze, 33 Flutter tests and four MapGL adapter tests passed.
- The 2GIS website returned HTTP 403 from this host. Confirm route rendering on a device with 2GIS installed and check the native iOS launcher and Apple Maps on macOS. Existing framework fallback strings in Kyrgyz still depend on Flutter's locale support.

- Built the release APK and production web bundle. The Android release launched on the emulator. Chromium captured first launch, onboarding, both roles' empty screens and the live map in Light and Dark. The verified web bundle is published through the Git-backed Vercel deployment.

# Checkpoint 15 — Competition release

- Added retry after a map load failure and a nine-second limit per provider attempt. Chromium exercised the Places map online and with a forced timeout, picked and saved a zone center on the illustrated map, retried successfully, and reopened the saved zone after reload and while offline.
- Completed the Kyrgyz app translation catalog, including legacy USB diagnostics and safety labels. All three app catalogs pass Flutter localization generation. The framework still supplies Russian text for some stock controls in Kyrgyz.
- Flutter analyze passed, all 31 Flutter tests passed, and all four MapGL adapter tests passed. The suite covers onboarding, sample tracker states, SOS, activity, zones, both pairing paths, preferences, accessibility and Reset Demo. Chromium loaded Map, Places, Zone Editor, Activity and Settings in all three languages at phone width.
- Built the 84.9 MB release APK at `build/app/outputs/flutter-apk/app-release.apk`. Its signature verified. The emulator rendered the online map, then cold-started offline into the same saved Parent mode and tracker state with the illustrated map. The build uses debug signing. APK SHA-256 is `c24b4e948d319247b28739b42bfe44e32719c73ddf5323ee258217ba78b09952`.
- Promoted the Vercel release to [tracker1-six.vercel.app](https://tracker1-six.vercel.app/). The public index returned HTTP 200, and its JavaScript matched the local production build at SHA-256 `53709f09a0aef171042a371aa20f63e79aed9e188549a5a4eed4e70e2498f4ae`. Vercel's CLI created a temporary automation bypass during a candidate check. It was revoked before promotion.
- Hosted Supabase MCP confirmed both expected migrations, RLS on all eight public tables, and the rollback-only account isolation and revoked-access checks. Hosted Auth reports email confirmation enabled. The local Auth fixture passed confirmation, password sign-in, token refresh, password recovery and sign-out. Hosted mail delivery, callbacks and session restoration still need dedicated fictional inboxes and authorized SMTP access. Security Advisor reports leaked-password protection is off. Supabase makes it available on Pro and above.
- Browser handoffs used fictional points for both providers. Google Maps returned HTTP 200. The 2GIS URL opened, but the provider returned HTTP 403 from this environment. Test 2GIS on a supported device and build iOS on macOS with Xcode to verify Apple Maps. The browser demo can continue after network loss with the app open. Start it while online.
- Release and demo procedures are in [DEPLOYMENT.md](DEPLOYMENT.md) and [COMPETITION_DEMO.md](COMPETITION_DEMO.md). Installation artifacts and screenshots stay local. Maintained the existing firmware and Supabase policies.

# Checkpoint 14 — Product polish

- The map viewport now shrinks with the tracker sheet so the centered marker stays above it. Refined contrast, road hierarchy, building fills, and pin contrast. On web, provider attribution has its own position at the foot of the map. Tracker details separate connectivity, freshness, and GPS accuracy, with relative update times and an exact timestamp dialog.
- Added a fixed onboarding footer, skip to role selection, reduced motion support, pairing review improvements, and disconnect confirmation. Localized family account UI and refined demo, battery, and connection wording. Verified the bundled Inter font covers English, Russian, and Kyrgyz letters.
- Added Reset Demo under Developer Tools. It replaces local sample zones, visits, warnings, and readings with defaults and preserves account, role, and language. The reset regression checks cancellation and confirmation.
- Flutter analyze, 31 Flutter tests, four MapGL tests, and the web build passed. Android ran on the emulator and Chromium passed the multilingual mobile and desktop smoke checks. Android and web captures are stored under `build/screenshots-polish/`. Supabase migrations, RLS, and firmware were preserved.
- Next: verify native iOS and provider handoffs on devices, and review remaining legacy Kyrgyz copy and framework fallback strings with a native speaker.

# Checkpoint 13 — Main mobile redesign

- Kept the Midnight Teal palette and Inter. Verified glyph coverage for English, Russian, and Kyrgyz, translated the new interface, and enabled Kyrgyz as an app locale with a Russian fallback for framework strings Flutter does not provide in Kyrgyz.
- Reworked the map into an edge-to-edge mobile layout with a draggable tracker sheet, compact controls, visible sample and stale states, and a responsive side panel on desktop. Directions use fictional endpoints and offer 2GIS, Google Maps, and Apple Maps on iOS, with a copy link fallback for failed launches.
- Redesigned Places with a zone overview, improved editor sizing and deletion confirmation, grouped Settings, moved USB and simulation controls into Developer Tools, and made Activity a daily timeline above the visit statistics.
- Flutter analyze, 30 Flutter tests, four MapGL adapter regressions, and the web build passed. The APK ran on the Android emulator. Android and browser captures are in `build/screenshots-redesign/`. Supabase account code, migrations, RLS, and firmware were preserved.
- Next: verify the iOS build and Apple Maps on a device. Verify 2GIS navigation with the app installed and the web fallback in a supported browser. Direct requests to the provider from this test environment returned HTTP 403.

# Checkpoint 12 — Core tracker simulation

- Unified the fictional position, accuracy, battery, connection, and last contact in the local tracker repository. Offline and stale scenarios retain the last known fix. GPS unavailable keeps device contact visible with no usable position.
- Tracker Preview Tools can advance through the same fictional stops shown on the map and in Activity. Saved zone status follows the last known sample. Activity shows dated visits and event history, and dismissible map alerts reflect SOS outcomes and the local battery and connection preferences.
- Persisted readings, route history, and event timestamps across reloads. Demo data stays local. Existing Supabase account behavior, access policies, and firmware sources were preserved.
- Flutter analyze, 30 Flutter tests, four MapGL tests, local Supabase Auth and database regression checks, and the firmware host test passed. The web build without Supabase settings succeeded.
- For a run-through, open Settings, then Tracker Preview Tools. Simulate a stop, change the tracker state, and run a connected and offline SOS test. Check the map, a saved zone, and Activity after reload. Hosted email and session verification with dedicated test inboxes remains a separate follow-up.

# Checkpoint 11 — Supabase integration

- Kept the existing Settings account entry and onboarding role selection. Account setup now shows loading, missing configuration, or a retryable initialization error while the local tracker preview stays usable. The SDK restores sessions from its local storage and handles email callbacks with PKCE.
- The family workspace reads synthetic device status through Supabase. A new migration lets a verified family owner add one sample tracker, with RLS restricting reads to approved members. The app continues to use local samples on the main tracker screens.
- Flutter analysis and 28 tests passed. The configured and unconfigured web builds succeeded. The configured Android build installed on the emulator and opened Sign in from Settings. The local Auth and mail fixture passed confirmation, login, token refresh, password recovery, password replacement and logout. PostgreSQL 16 passed the migration and isolation assertions, including owner, approved member, outsider and revoked member cases. The hosted project accepted the public client key and rejected anonymous family reads.
- Applied the sample tracker migration to the hosted SafeTrack project through Supabase MCP as version `20261205084513`. The hosted security suite passed with fictional fixtures inside a rolled-back transaction. All eight public tables have RLS enabled. Anonymous sample provisioning and direct authenticated device inserts are denied. Account, family, and device counts matched before and after the test.
- Supabase Security Advisor reported that leaked password protection is disabled. Next: review that Auth setting, and repeat the app sign-in, sign-out, session restore, and email callback flow against the hosted project with dedicated fictional test inboxes. See DEPLOYMENT.md for build flags and redirect setup.

# Checkpoint 10 — Midnight Teal

- Replaced Graphite Blue with the selected Midnight Teal palette. The application background is #0B1012, cards are #141E20, the map is #102326, and the accent is #70C9BA.
- Matched map overlays, the illustrated map, onboarding artwork, and the web app theme to the new colors. Tracker status colors keep their individual meanings.
- Flutter analysis, 27 Flutter tests, and four map adapter tests passed. The Android APK installed and launched on the emulator.
- Next device check is iOS. The optional 2GIS provider uses its own basemap with Midnight Teal overlays.


# Checkpoint 09 — Graphite Blue

- Applied the selected background (#0D1016), cards (#181D28), map (#141F33), and accent (#91AFFF) to the shared theme, onboarding, interactive map, and illustrated fallback. Green continues to identify healthy tracker status.
- Added a MapLibre style using OpenFreeMap vector tiles and fonts. Zone outlines and location markers use the blue accent. The optional 2GIS provider uses its own basemap and the new overlay colors.
- Flutter analysis, 27 Flutter tests, and four map adapter tests passed. Built the Android debug APK for ARM64 and x86-64. Next, check the palette on an iPhone and the optional 2GIS provider with a configured key.

# Checkpoint 08 — Dark map, saved places, and activity

## Completed

- Switched the default MapLibre basemap to OpenFreeMap Dark and recolored the illustrated fallback. Tracker battery has a charge meter and the connection status has a separate signal indicator.
- Replaced the single zone slot with named places. Parents choose a map center, set the size, and save each place independently. Existing squares migrate into the list. Parents can reopen, edit, and delete each place.
- Added parent Activity with 7 and 14 day views, fictional daily stops, and counts of distinct visit days per place. The activity data is separate from the current tracker sample.
- Confirm the Parent or Child role during onboarding. Removed in-app role switching and restricted the family and hardware routes in Child mode. Parent Settings links to the existing family account, invitations, and member access management.
- Added haptic feedback when saving a place on supported phones.

## Verification

- Flutter analysis, 27 Flutter tests, and four map adapter tests passed. Built the web release and an Android debug APK for ARM64 and x86-64. Installed the APK and launched SafeTrack on the Android emulator.

## Known limits and next steps

- Confirm the redesign on an iPhone. Install and exercise the Android build on a physical phone if available.
- With an existing configured Supabase environment, sign in using fictional test accounts, create a family, accept an invite, and check access revocation. Family invitations remain in the recipient account inbox.
- Before collecting live location, agree on a consent and authorization flow, enforce child and caregiver roles server side, and record tracker positions through an authenticated service. Apply short retention to history and check access revocation before switching Activity from fictional data.
- Places and role are stored on the current installation. Live tracker charge, network telemetry, and automatic zone alerts require a connected device and backend.

# Checkpoint 07 — Parent map and child connection

## Completed

- Added three onboarding pages and persistent Parent and Child modes. The parent workspace has Map, Places and Settings. The child view has pairing and disconnect controls.
- The parent map shows a last-known sample location, its accuracy, tracker battery and connection. Settings retains family accounts when configured, USB diagnostics and tracker preview tools. Removed the mock event feed and family roster from the app.
- Places saves an editable square with a map-picked center and a side length of 100–1,000 m. The app shows whether the last sample is inside, outside or too close to the boundary to tell at the reported accuracy.
- Added the safe-zone overlay to MapLibre, 2GIS and the illustrated fallback. The Google Maps link opens the same sample coordinates independently of the embedded provider.
- The Places map fits the entire square above the attribution. Switching modes dismisses pairing messages from the previous view.
- Parent settings offers pairing with a child’s phone and tracker-only pairing from the parent’s phone. Both flows use a fictional code and access confirmation. The visible interface uses sample or test wording where needed.
- Android, iOS, firmware and the existing checked-in deployment bundle were preserved. Flutter generates localization source from the ARBs during development and builds.

## Verification

- Flutter analysis, 27 Flutter tests and four MapGL adapter tests passed. Built an ARM64 Android debug APK and a Flutter Web release.
- Chromium rendered onboarding and the mobile and desktop MapLibre views. Verified the Google Maps handoff, map-tap zone placement, tracker-only pairing, the separate child pairing flow, and child mode and connection after reload. Blocking the tile provider showed the illustrated fallback and kept the Google Maps link available.
- Verified the source checkpoint `853fdccf7cb1815f6d8e2adf0483d0804d0e075c` on `checkpoint/07-parent-child` before the map and mode-switch refinements.

## Known issues and next steps

1. Test the APK on a connected Android device and run an iOS build on macOS. Test 2GIS in a browser with an authorized, browser-scoped key supplied outside Git.
2. Verify the physical tracker revision and run bench USB checks from HARDWARE_SETUP.md. Specify an authenticated provisioning path and add firmware telemetry for coordinates, battery and connection. Connect the existing family device tables to the provisioning and telemetry service, then verify that access is limited to paired family accounts.
3. Add server-side zone checks and notification delivery after live telemetry is available. Verify stale and missing positions, boundary accuracy, disconnects and revocation before relying on alerts.
4. After a deployment bundle is requested, rebuild `build/web`, prepare `public/` with `tools/prepare_public.py`, and verify the served revision.

# Checkpoint 06 — Supabase family accounts

- Authenticated Supabase MCP inspection confirmed an empty public schema. The security advisor flagged API execution grants for the existing RLS event trigger helper.
- Applied `20261128033552_family_accounts.sql` through MCP. The hosted migration history records the same version. Verified eight RLS-protected tables, no anonymous table read grants, and an empty security-advisor report after revoking the existing helper's API permissions.
- PostgreSQL 16 policy assertions passed with fictional identities and transaction rollback. Hosted anonymous family reads returned HTTP 401. Local Supabase Auth and Mailpit passed email confirmation, login, refresh-token restoration, recovery and password replacement.
- Flutter analysis and 25 tests passed. The account-enabled Web release rebuilt `public/`, and the account callback route rendered in Chromium. Hosted Auth has email signup and confirmation enabled. The production Site URL and exact Web and native redirect URLs were saved and verified.
- Source checkpoint `97bcd6e47c7ac31f3333c61f703e15986e29b63c` was pushed and verified on `checkpoint/06-family-accounts`.
- Next: run the hosted two-account smoke test in DEPLOYMENT.md with authorized test inboxes, including browser reload and email receipt. Verify the native callbacks on Android and iOS before wider rollout. The Accounts workspace currently uses English.

# Checkpoint 05 — SafeTrack dashboard redesign

- Implemented Inter and the route mark, desktop navigation and dashboard, mobile map-first flow, chronological events, SOS details, family permissions and compact device and USB screens.
- Added the shared map controls and provider selection. Web uses 2GIS when configured, MapLibre otherwise. Android and iOS use MapLibre.
- The supplied mobile SDK key remains outside the source and deployment bundle. A browser MapGL key is still needed for a live 2GIS test. See [MAP_PROVIDER.md](MAP_PROVIDER.md).
- Recorded the reported header installation. IO13 and IO14 share the camera interface and remain unassigned. Firmware files are unchanged.
- Chromium preview rendered OpenFreeMap tiles and attribution and exercised zoom and recenter. Inspected map, events, SOS details, family profiles, pairing, device controls and the disconnected USB wizard at 390, 820 and 1440 px widths.
- Flutter analysis, 22 widget and unit tests, three MapGL adapter tests, and the final Flutter Web release passed. Rebuilt the 38-file `public/` directory and captured five screens at three widths.
- Verified source checkpoint `09d658a178c2f215a0ae640f12d3baefc3d45202` and web checkpoint `6223a7068b52636a31916da691f0525a0535d2df` on `checkpoint/05-dashboard`.
- Android debug assembly succeeded with AGP built-in Kotlin and Android SDK CMake 3.22.1. The APK is at `build/app/outputs/flutter-apk/app-debug.apk`.
- Next: run the APK on an Android device, build and run iOS on macOS with Xcode, and test live 2GIS using a valid browser-scoped key. Vercel uses the existing static GitHub integration and an empty runtime key file.

# Checkpoint 04 — slide SOS and setup wizard

## Completed

- Matched reported V2.0 against published Waveshare references. GPIO7 is shared with the camera and is excluded from the SOS profile. There is no assigned SOS pin.
- Added a default-locked baseline/V2 firmware profile, explicit local SOS approval with debounce and hold, SIM diagnostics and optional MAX17048 readings.
- Implemented eight-step USB setup, optional diagnostic fields for older firmware, local serial fallback and clearer demo labels.

## Software verification

- Flutter analysis passed and all 21 tests passed, including offline SOS, pairing, invalid configuration, missing battery data, disabled profile and USB disconnection.
- Web release built and 34 files were synced into `public/`. Inspected the production bundle in Chromium at 1280 × 820 and 390 × 844. Checked the map, events, family, device, demo SOS, pairing, disconnected wizard and `/#/hardware` reload. Connected wizard states use test fixtures.
- Android ARM64 debug build passed. Local APK: `build/app/outputs/flutter-apk/app-debug.apk`.
- Arduino CLI compiled profiles 0, 1 and 2 with ESP32 core 3.3.12. The host C++ switch tests passed. The serial helper starts with pyserial 3.5.
- Firmware checkpoint pushed and verified on `checkpoint/04-slide-wizard` at `81f7da6c926d7717b3745df86694c6f36b6da85d`.

## Known issues and next steps

- The physical PCB revision, modem variant and external switch wiring remain unconfirmed. Identify and inspect them against [HARDWARE_SETUP.md](HARDWARE_SETUP.md) before enabling a profile.
- Keep `SAFETRACK_VERIFIED_PROFILE=0` and `SAFETRACK_SOS_PIN=-1` until verification. No firmware was flashed.
- After the physical review and explicit flash authorization, build the matching profile, then follow the manual bench checks in HARDWARE_SETUP.md. Record modem acceptance and handset receipt separately.
- Run the Android APK on a device. Use macOS and Xcode for `flutter build ios --no-codesign` and iOS execution.
- For future web changes, run `flutter build web --release --no-web-resources-cdn` then `python tools/prepare_public.py`. Vercel uses the existing GitHub integration and unchanged `vercel.json`. Confirm the deployed commit in Vercel.
