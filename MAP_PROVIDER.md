# SafeTrack map providers

SafeTrack Family displays a fictional last-known position near central Bishkek. The app generates the marker and accuracy radius locally. A parent can draw a square safe zone by choosing a center and side length. Both interactive providers use the same zone geometry and sample position.

## Provider selection

| Platform | Primary | Fallback |
| --- | --- | --- |
| Web | MapLibre GL | Illustrated map if the provider cannot initialize |
| Android and iOS | MapLibre Native through Flutter MapLibre GL | Illustrated map if the provider cannot initialize |

The shared Flutter controls provide zoom and recentering. MapLibre uses the Graphite Blue style with OpenFreeMap vector tiles and fonts. The basemap contains public geography. Tracker positions and accuracy values are fictional. The 2GIS logo and legal links and the OpenFreeMap, OpenMapTiles and OpenStreetMap attribution remain visible. The **Open in Google Maps** action uses a key-free link to the fictional position, including when the embedded map fails. That separate service requires its own network access.

## Configure the optional 2GIS web provider

Opt in at build time with `--dart-define=SAFETRACK_MAPGL=true`. This alternate provider displays the primary zone.

1. Sign in to 2GIS Platform Manager and obtain the browser access key for MapGL JS / Map Tiles API. The downloaded mobile SDK file named `dgissdk.key` is a different artifact. It stays outside SafeTrack.
2. Confirm the demo subscription is active and authorized for your intended use. Configure allowed domains in the provider account where available. Use a browser-scoped key because MapGL necessarily sends it to the browser, where it can be inspected.
3. For local testing, serve the release bundle on localhost and set the browser session key on that origin, then reload. For example, use `sessionStorage.setItem('safetrack.mapgl.key', prompt('2GIS browser demo key'))` in the browser developer console. Remove it after the check with `sessionStorage.removeItem('safetrack.mapgl.key')`.
4. An operator-managed web deployment can serve a same-origin runtime `map-provider.json` with a `mapglKey` value. The checked-in file and published Git bundle intentionally contain an empty value and use MapLibre. Keep browser key provisioning outside Git. A Vercel environment variable alone does not configure this prebuilt static site.

The web adapter falls back to MapLibre when the browser key is absent, the script fails, the API reports an error, or initialization times out. An expired or invalid key is handled by the same path. The supplied mobile SDK file is excluded by `.gitignore`, and the deployment script rejects a populated config or key files in the staged build directory.

## References

- [2GIS MapGL JS setup](https://docs.2gis.com/en/mapgl/start/first-steps) and [mobile SDK key format](https://docs.2gis.com/flutter/sdk/start).
- [OpenFreeMap tile hosting and attribution](https://openfreemap.org/) and [mobile setup](https://openfreemap.org/quick_start/).
- [OpenStreetMap data attribution and ODbL](https://www.openstreetmap.org/copyright).
- [Google Maps URLs](https://developers.google.com/maps/documentation/urls/get-started).
