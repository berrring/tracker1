import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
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
  late _Provider provider;
  Timer? timeout;
  MapActions? actions;
  var fallback = false;

  @override
  void initState() {
    super.initState();
    final mobile =
        defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS;
    provider = !widget.interactive
        ? _Provider.illustrated
        : kIsWeb
        ? (const bool.fromEnvironment('SAFETRACK_MAPGL')
              ? _Provider.mapGl
              : _Provider.mapLibre)
        : mobile
        ? _Provider.mapLibre
        : _Provider.illustrated;
    startTimeout();
  }

  void startTimeout() {
    timeout?.cancel();
    if (provider == _Provider.illustrated) return;
    final attempted = provider;
    timeout = Timer(const Duration(seconds: 9), () => unavailable(attempted));
  }

  void unavailable(_Provider attempted) {
    if (!mounted || attempted != provider) return;
    setState(() {
      actions = null;
      fallback = attempted == _Provider.mapLibre;
      provider = switch (attempted) {
        _Provider.mapGl => _Provider.mapLibre,
        _ => _Provider.illustrated,
      };
    });
    startTimeout();
  }

  void ready(_Provider attempted, MapActions next) {
    if (!mounted || attempted != provider) return;
    timeout?.cancel();
    setState(() => actions = next);
  }

  @override
  void didUpdateWidget(covariant TrackerMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (geometry != _geometryOf(oldWidget) ||
        !listEquals(_zonesOf(widget), _zonesOf(oldWidget))) {
      actions = null;
      startTimeout();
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
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.strings;
    if (provider == _Provider.illustrated) {
      return fallback
          ? Stack(
              fit: StackFit.expand,
              children: [
                widget.illustration,
                Positioned(
                  left: 12,
                  right: 12,
                  top: widget.overlayTop + 42,
                  child: Align(
                    alignment: AlignmentDirectional.bottomStart,
                    child: Tag(
                      s.mapServiceUnavailable,
                      Icons.cloud_off_outlined,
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
            onReady: (next) => ready(current, next),
            onUnavailable: () => unavailable(current),
          )
        : _MapLibreSurface(
            additionalZones: widget.additionalZones,
            point: point,
            accuracy: sample?.accuracy,
            zone: widget.zone,
            cameraCenter: widget.cameraCenter,
            zoom: zoom,
            atTop: widget.attributionAboveSheet,
            onPick: widget.onPick,
            onReady: (next) => ready(current, next),
            onUnavailable: () => unavailable(current),
          );
    return ClipRRect(
      borderRadius: BorderRadius.circular(
        widget.edgeToEdge ? 0 : SafeRadius.map,
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          const ColoredBox(color: mapBackground),
          KeyedSubtree(
            key: ValueKey((
              current,
              geometry,
              Object.hashAll(_zonesOf(widget)),
            )),
            child: map,
          ),
          if (!widget.compact)
            Positioned(
              top: widget.overlayTop,
              left: 12,
              right: 68,
              child: Align(
                alignment: AlignmentDirectional.topStart,
                child: Material(
                  color: surface,
                  borderRadius: BorderRadius.circular(SafeRadius.pill),
                  child: Tag(s.mapLegend, Icons.layers_outlined),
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
                color: surface,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 3,
                  ),
                  child: Text(
                    '© OpenStreetMap · © OpenMapTiles',
                    style: context.type.labelSmall?.copyWith(
                      color: ink,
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
            fillColor: '#70c9ba',
            fillOpacity: .22,
          ),
        );
        if (!mounted) return;
        await controller.addLine(
          ml.LineOptions(geometry: outline, lineColor: '#70c9ba', lineWidth: 2),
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
            fillColor: '#70c9ba',
            fillOpacity: .23,
            fillOutlineColor: '#70c9ba',
          ),
        );
        if (!mounted) return;
        await controller.addCircle(
          ml.CircleOptions(
            geometry: target,
            circleRadius: 10,
            circleColor: '#70c9ba',
            circleStrokeColor: '#102522',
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
    styleString: trackerMapStyle,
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
