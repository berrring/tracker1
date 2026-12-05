import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:maplibre_gl/maplibre_gl.dart' as ml;
import 'package:material_ui/material_ui.dart';
import 'package:pointer_interceptor/pointer_interceptor.dart';

import '../app/design.dart';
import '../data/mock_tracker_repository.dart';
import 'tracker_map_style.dart';
import 'map_model.dart';
import 'mapgl_stub.dart' if (dart.library.js_interop) 'mapgl_web.dart';

enum _Provider { mapGl, mapLibre, illustrated }

class TrackerMap extends StatefulWidget {
  const TrackerMap({
    super.key,
    required this.sample,
    required this.status,
    required this.interactive,
    required this.illustration,
    this.zone,
    this.additionalZones = const [],
    this.cameraCenter,
    this.onPick,
    this.edgeToEdge = false,
    this.compact = false,
    this.attributionAboveSheet = false,
    this.overlayTop = 12,
  });

  final LocationSample? sample;
  final TrackerStatus status;
  final bool interactive;
  final Widget illustration;
  final SafeZone? zone;
  final List<SafeZone> additionalZones;
  final MapPoint? cameraCenter;
  final ValueChanged<MapPoint>? onPick;
  final bool edgeToEdge;
  final bool compact;
  final bool attributionAboveSheet;
  final double overlayTop;

  @override
  State<TrackerMap> createState() => _TrackerMapState();
}

class _TrackerMapState extends State<TrackerMap> {
  late final _Provider preferredProvider;
  late _Provider provider;
  Timer? timeout;
  http.Client? tileSourceClient;
  MapActions? actions;
  int attempt = 0;
  Brightness? mapBrightness;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final brightness = Theme.of(context).brightness;
    if (mapBrightness != null && mapBrightness != brightness) {
      actions = null;
      startAttempt();
    }
    mapBrightness = brightness;
  }

  @override
  void initState() {
    super.initState();
    final mobile =
        defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS;
    preferredProvider = !widget.interactive
        ? _Provider.illustrated
        : kIsWeb
        ? (const bool.fromEnvironment('SAFETRACK_MAPGL')
              ? _Provider.mapGl
              : _Provider.mapLibre)
        : mobile
        ? _Provider.mapLibre
        : _Provider.illustrated;
    provider = preferredProvider;
    startAttempt();
  }

  void startAttempt() {
    timeout?.cancel();
    tileSourceClient?.close();
    tileSourceClient = null;
    final currentAttempt = ++attempt;
    if (provider == _Provider.illustrated) return;
    timeout = Timer(
      const Duration(seconds: 9),
      () => unavailable(currentAttempt),
    );
    if (provider == _Provider.mapLibre) {
      final client = http.Client();
      tileSourceClient = client;
      unawaited(checkTileSource(client, currentAttempt));
    }
  }

  Future<void> checkTileSource(http.Client client, int currentAttempt) async {
    try {
      final response = await client.get(Uri.parse(trackerTileSource));
      if (response.statusCode != 200) unavailable(currentAttempt);
    } on Exception {
      unavailable(currentAttempt);
    } finally {
      client.close();
      if (identical(tileSourceClient, client)) {
        tileSourceClient = null;
        if (actions != null) timeout?.cancel();
      }
    }
  }

  void unavailable(int currentAttempt) {
    if (!mounted || currentAttempt != attempt) return;
    setState(() {
      actions = null;
      provider = switch (provider) {
        _Provider.mapGl => _Provider.mapLibre,
        _ => _Provider.illustrated,
      };
    });
    startAttempt();
  }

  void retry() {
    setState(() => provider = preferredProvider);
    startAttempt();
  }

  void ready(int currentAttempt, MapActions next) {
    if (!mounted || currentAttempt != attempt) return;
    if (tileSourceClient == null) timeout?.cancel();
    setState(() => actions = next);
  }

  @override
  void didUpdateWidget(covariant TrackerMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (geometry != _geometryOf(oldWidget) ||
        !listEquals(_zonesOf(widget), _zonesOf(oldWidget))) {
      actions = null;
      startAttempt();
    }
  }

  Object get geometry => _geometryOf(widget);
  Object _geometryOf(TrackerMap map) => (
    map.sample?.x,
    map.sample?.y,
    map.sample?.accuracy,
    map.zone?.encode(),
    map.cameraCenter?.latitude,
    map.cameraCenter?.longitude,
  );
  List<String> _zonesOf(TrackerMap map) => [
    for (final zone in map.additionalZones) zone.encode(),
  ];

  @override
  void dispose() {
    timeout?.cancel();
    tileSourceClient?.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.strings;
    if (provider == _Provider.illustrated) {
      return preferredProvider != _Provider.illustrated
          ? Stack(
              fit: StackFit.expand,
              children: [
                widget.illustration,
                Positioned(
                  left: 12,
                  right: widget.compact ? 12 : 68,
                  top: widget.overlayTop + (widget.compact ? 0 : 42),
                  child: Align(
                    alignment: AlignmentDirectional.topStart,
                    child: Material(
                      color: context.colors.surface,
                      borderRadius: BorderRadius.circular(SafeRadius.map),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        child: Wrap(
                          spacing: 8,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(s.mapServiceUnavailable),
                            TextButton(onPressed: retry, child: Text(s.retry)),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            )
          : widget.illustration;
    }
    final sample = widget.sample;
    final point = MapPoint.demo(sample);
    final current = provider;
    final currentAttempt = attempt;
    final zone = widget.zone;
    final cameraCenter = widget.cameraCenter;
    var zoom = zone == null ? 16.0 : 15.0;
    if (zone != null && cameraCenter != null) {
      // Fit the square in the compact Places map, above the provider attribution.
      const equatorialMetersPerPixel = 78271.52;
      final latitudeScale = math.cos(cameraCenter.latitude * math.pi / 180);
      final scale =
          160 * equatorialMetersPerPixel * latitudeScale / zone.sideMeters;
      zoom = (math.log(scale) / math.ln2).clamp(3.0, 16.0);
    }
    final map = current == _Provider.mapGl
        ? createMapGlSurface(
            point: point,
            accuracy: sample?.accuracy,
            zone: widget.zone,
            cameraCenter: widget.cameraCenter,
            zoom: zoom,
            onPick: widget.onPick,
            onReady: (next) => ready(currentAttempt, next),
            onUnavailable: () => unavailable(currentAttempt),
          )
        : _MapLibreSurface(
            additionalZones: widget.additionalZones,
            point: point,
            accuracy: sample?.accuracy,
            zone: widget.zone,
            cameraCenter: widget.cameraCenter,
            zoom: zoom,
            atTop: widget.attributionAboveSheet,
            light: context.colors.isLight,
            onPick: widget.onPick,
            onReady: (next) => ready(currentAttempt, next),
            onUnavailable: () => unavailable(currentAttempt),
          );
    return ClipRRect(
      borderRadius: BorderRadius.circular(
        widget.edgeToEdge ? 0 : SafeRadius.map,
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          ColoredBox(color: context.colors.mapBackground),
          KeyedSubtree(key: ValueKey((current, currentAttempt)), child: map),
          if (!widget.compact)
            Positioned(
              top: widget.overlayTop,
              left: 12,
              right: 68,
              child: Align(
                alignment: AlignmentDirectional.topStart,
                child: Material(
                  color: context.colors.surface,
                  borderRadius: BorderRadius.circular(SafeRadius.pill),
                  child: Tag(s.demoModeLabel, SafeIcons.demo),
                ),
              ),
            ),
          if (!widget.compact && actions != null)
            Positioned(
              top: widget.overlayTop,
              right: 12,
              child: PointerInterceptor(
                child: MapControls(
                  actions: actions!,
                  hasTracker: sample != null || widget.cameraCenter != null,
                ),
              ),
            ),
          if (!kIsWeb && current == _Provider.mapLibre && actions != null)
            Positioned(
              left: 0,
              top: widget.attributionAboveSheet ? widget.overlayTop + 36 : null,
              bottom: widget.attributionAboveSheet ? null : 0,
              child: ColoredBox(
                color: context.colors.surface,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 3,
                  ),
                  child: Text(
                    '© OpenStreetMap · © OpenMapTiles',
                    style: context.type.labelSmall?.copyWith(
                      color: context.colors.ink,
                      fontSize: 9,
                    ),
                  ),
                ),
              ),
            ),
          if (widget.status == TrackerStatus.loading || actions == null)
            Center(child: CircularProgressIndicator(semanticsLabel: s.loading)),
        ],
      ),
    );
  }
}

class _MapLibreSurface extends StatefulWidget {
  const _MapLibreSurface({
    required this.point,
    required this.accuracy,
    required this.zone,
    required this.additionalZones,
    required this.cameraCenter,
    required this.zoom,
    required this.atTop,
    required this.light,
    required this.onPick,
    required this.onReady,
    required this.onUnavailable,
  });

  final MapPoint point;
  final int? accuracy;
  final SafeZone? zone;
  final List<SafeZone> additionalZones;
  final MapPoint? cameraCenter;
  final double zoom;
  final bool atTop;
  final bool light;
  final ValueChanged<MapPoint>? onPick;
  final ValueChanged<MapActions> onReady;
  final VoidCallback onUnavailable;

  @override
  State<_MapLibreSurface> createState() => _MapLibreSurfaceState();
}

class _MapLibreSurfaceState extends State<_MapLibreSurface> {
  late ml.MapLibreMapController controller;
  ml.LatLng get target =>
      ml.LatLng(widget.point.latitude, widget.point.longitude);
  ml.LatLng get cameraTarget {
    final center = widget.cameraCenter ?? widget.point;
    return ml.LatLng(center.latitude, center.longitude);
  }

  Future<void> loadAnnotations() async {
    try {
      for (final zone in [
        if (widget.zone != null) widget.zone!,
        ...widget.additionalZones,
      ]) {
        final outline = [
          for (final point in zone.outline)
            ml.LatLng(point.latitude, point.longitude),
        ];
        await controller.addFill(
          ml.FillOptions(
            geometry: [outline],
            fillColor: widget.light ? '#14796e' : '#70c9ba',
            fillOpacity: .22,
          ),
        );
        if (!mounted) return;
        await controller.addLine(
          ml.LineOptions(
            geometry: outline,
            lineColor: widget.light ? '#14796e' : '#70c9ba',
            lineWidth: 2,
          ),
        );
        if (!mounted) return;
      }
      if (widget.accuracy case final meters?) {
        final latScale =
            111320 * math.cos(widget.point.latitude * math.pi / 180);
        await controller.addFill(
          ml.FillOptions(
            geometry: [
              [
                for (var n = 0; n <= 48; n++)
                  ml.LatLng(
                    target.latitude +
                        math.sin(n * math.pi / 24) * meters / 111320,
                    target.longitude +
                        math.cos(n * math.pi / 24) * meters / latScale,
                  ),
              ],
            ],
            fillColor: widget.light ? '#14796e' : '#70c9ba',
            fillOpacity: .23,
            fillOutlineColor: widget.light ? '#14796e' : '#70c9ba',
          ),
        );
        if (!mounted) return;
        await controller.addCircle(
          ml.CircleOptions(
            geometry: target,
            circleRadius: 10,
            circleColor: widget.light ? '#14796e' : '#70c9ba',
            circleStrokeColor: widget.light ? '#ffffff' : '#102522',
            circleStrokeWidth: 4,
          ),
        );
      }
      if (!mounted) return;
      widget.onReady(
        MapActions(
          zoom: (delta) {
            final next =
                ((controller.cameraPosition?.zoom ?? widget.zoom) + delta)
                    .clamp(3.0, 19.0);
            unawaited(controller.animateCamera(ml.CameraUpdate.zoomTo(next)));
          },
          recenter: () => unawaited(
            controller.animateCamera(ml.CameraUpdate.newLatLng(cameraTarget)),
          ),
        ),
      );
    } catch (_) {
      if (mounted) widget.onUnavailable();
    }
  }

  @override
  Widget build(BuildContext context) => ml.MapLibreMap(
    styleString: widget.light ? trackerLightMapStyle : trackerMapStyle,
    compassEnabled: false,
    attributionButtonPosition: widget.atTop && !kIsWeb
        ? ml.AttributionButtonPosition.topRight
        : ml.AttributionButtonPosition.bottomRight,
    initialCameraPosition: ml.CameraPosition(
      target: cameraTarget,
      zoom: widget.zoom,
    ),
    onMapClick: widget.onPick == null
        ? null
        : (_, position) {
            final point = MapPoint(position.latitude, position.longitude);
            if (point.isValid) widget.onPick!(point);
          },
    featureTapsTriggersMapClick: true,
    onMapCreated: (created) => controller = created,
    onStyleLoadedCallback: loadAnnotations,
    trackCameraPosition: true,
    rotateGesturesEnabled: false,
    tiltGesturesEnabled: false,
    minMaxZoomPreference: const ml.MinMaxZoomPreference(3, 19),
    annotationOrder: const [
      ml.AnnotationType.fill,
      ml.AnnotationType.line,
      ml.AnnotationType.circle,
    ],
  );
}
