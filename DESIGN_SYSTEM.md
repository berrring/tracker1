# SafeTrack Family design system

SafeTrack uses dark neutral surfaces, a lime accent, Inter and its route mark across Android, iOS and web. Three onboarding pages introduce the parent map, the safe zone and the device role. The parent view has Map, Places and Settings. The child view opens to a single connection screen.

## Color and type

| Token | Hex | Use |
| --- | --- | --- |
| Primary | `#C7F77C` | Primary actions and selected icons |
| Primary container | `#293520` | Selected navigation and accent surfaces |
| On primary | `#18210E` | Text and icons on primary |
| Background | `#0E1010` | Main screen background |
| Surface | `#181B1A` | Cards, dialogs and sheets |
| Surface variant | `#232725` | Secondary surfaces |
| Primary text | `#F5F7F4` | Headings and values |
| Secondary text | `#AAB3AD` | Supporting text and neutral statuses |
| Divider | `#313833` | Borders and separators |
| Success | `#A8E887` | Positive status |
| Warning | `#F1BD77` | Stale data, low battery and recoverable errors |
| Danger | `#FF9290` | SOS test and errors |

Use Inter with system text scaling. Onboarding titles use 42 sp, screen headings use 24 sp and section headings use 18 sp. Status indicators pair an icon with a text label.

## Layout and controls

- Parent navigation uses three visible destinations and switches to a 248 dp sidebar at 960 dp. System Back returns to Map from other parent destinations.
- The parent map has a separate status card for the last known location. Battery and connection readings remain in text below the map. Use the shared map buttons for zoom and recenter.
- Safe zone editing uses the map to select a center and a slider to set the square’s side length. Places shows the saved area and its status.
- Use 20 dp card corners, 14 dp control corners and 22 dp map corners. Controls have a minimum touch target of 48 dp. Give icon-only buttons localized tooltips and preserve platform safe areas.
- Pairing uses explicit access review. Child mode keeps connection and disconnect controls on one screen. USB diagnostics and tracker preview tools are in parent Settings.

The shared theme and components are in `lib/app/design_tokens.dart` and `lib/app/design.dart`.
