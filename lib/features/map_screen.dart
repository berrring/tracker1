import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app/design.dart';
import '../data/mock_tracker_repository.dart';
import '../maps/map_model.dart';
import '../maps/tracker_map.dart';

class MapScreen extends StatelessWidget {
  const MapScreen({
    super.key,
    required this.repo,
    required this.places,
    required this.onPair,
    required this.onPlaces,
    required this.interactiveMaps,
  });

  final MockTrackerRepository repo;
  final List<SavedPlace> places;
  final VoidCallback onPair;
  final VoidCallback onPlaces;
  final bool interactiveMaps;

  @override
  Widget build(BuildContext context) {
    final s = context.strings;
    final status = repo.status;
    final sample = repo.location;
    final active =
        places
            .where(
              (place) => place.zone.positionOf(sample) == ZonePosition.inside,
            )
            .firstOrNull ??
        places.firstOrNull;
    final zone = active?.zone;
    final otherZones = [
      for (final place in places)
        if (place != active) place.zone,
    ];
    final size = MediaQuery.sizeOf(context);
    final wide = size.width >= SafeLayout.desktopBreakpoint;
    final map = SizedBox(
      key: const ValueKey('dashboard-map'),
      height: wide
          ? (size.height - 114).clamp(430, 860).toDouble()
          : (size.height * .47).clamp(295, 680).toDouble(),
      child: TrackerMap(
        sample: sample,
        status: status,
        zone: zone,
        additionalZones: otherZones,
        interactive: interactiveMaps,
        illustration: DemoMap(
          sample: sample,
          status: status,
          zone: zone,
          additionalZones: otherZones,
        ),
      ),
    );
    final details = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (sample == null)
          StatusPanel(
            status,
            action: switch (status) {
              TrackerStatus.empty => FilledButton.icon(
                onPressed: onPair,
                icon: const Icon(SafeIcons.addTracker),
                label: Text(s.pairTracker),
              ),
              TrackerStatus.error => OutlinedButton(
                onPressed: () => repo.select(TrackerStatus.fresh),
                child: Text(s.retry),
              ),
              _ => null,
            },
          )
        else
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const CircleAvatar(
                      backgroundColor: primaryContainer,
                      foregroundColor: primary,
                      radius: 22,
                      child: Icon(Icons.person_outline_rounded),
                    ),
                    const SizedBox(width: SafeSpace.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(s.ayan, style: context.type.titleLarge),
                          Text(s.sampleLocation, style: context.type.bodySmall),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: SafeSpace.md),
                Text(s.sample, style: context.type.labelLarge),
                Text(
                  '${sampleTime(context, sample.observedAt)} · ±${sample.accuracy} ${s.metersUnit}',
                  style: context.type.bodySmall,
                ),
                if (status != TrackerStatus.fresh || sample.isStale) ...[
                  const SizedBox(height: SafeSpace.sm),
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: StatusTag(
                      status == TrackerStatus.fresh
                          ? TrackerStatus.stale
                          : status,
                    ),
                  ),
                  if (sample.isStale && status == TrackerStatus.lowBattery)
                    Text(s.staleDetail),
                ],
                const SizedBox(height: SafeSpace.sm),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TextButton.icon(
                    style: TextButton.styleFrom(padding: EdgeInsets.zero),
                    onPressed: () => _openMaps(context, MapPoint.demo(sample)),
                    icon: const Icon(Icons.open_in_new_rounded, size: 17),
                    label: Text(s.openGoogleMaps),
                  ),
                ),
              ],
            ),
          ),
        if (repo.hasDeviceData) ...[
          const SizedBox(height: SafeSpace.md),
          _TrackerHealth(repo: repo),
        ],
        const SizedBox(height: SafeSpace.md),
        Panel(
          padding: EdgeInsets.zero,
          child: ListTile(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(SafeRadius.card),
            ),
            leading: const Icon(Icons.crop_square_rounded, color: primary),
            title: Text(
              active == null || active.name.isEmpty ? s.safeZone : active.name,
            ),
            subtitle: Text(
              zone == null
                  ? s.addZone
                  : zoneLabel(context, zone.positionOf(sample)),
            ),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: onPlaces,
          ),
        ),
      ],
    );

    return PageList(
      maxWidth: wide ? 1500 : 720,
      inset: wide ? SafeSpace.xl : SafeSpace.md,
      storageKey: const PageStorageKey('map'),
      children: [
        if (repo.alert case final alert?) ...[
          Panel(
            padding: EdgeInsets.zero,
            child: ListTile(
              leading: const Icon(Icons.notifications_outlined, color: primary),
              title: Text(trackerEventTitle(s, alert.kind)),
              subtitle: Text(
                '${s.sampleTracker} · ${sampleTime(context, alert.at)}',
              ),
              trailing: IconButton(
                tooltip: s.close,
                onPressed: repo.dismissAlert,
                icon: const Icon(Icons.close),
              ),
            ),
          ),
          const SizedBox(height: SafeSpace.sm),
        ],
        if (wide) ...[
          SectionHeading(s.map, ''),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: map),
              const SizedBox(width: SafeSpace.lg),
              SizedBox(width: 300, child: details),
            ],
          ),
        ] else ...[
          map,
          const SizedBox(height: SafeSpace.md),
          details,
        ],
      ],
    );
  }

  Future<void> _openMaps(BuildContext context, MapPoint point) async {
    final url = point.googleMapsUrl;
    try {
      if (await launchUrl(url, mode: LaunchMode.externalApplication)) return;
    } catch (_) {
      // A browser or platform may block the handoff.
    }
    if (!context.mounted) return;
    final s = context.strings;
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(s.openGoogleMaps),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(s.linkUnavailable),
            const SizedBox(height: SafeSpace.md),
            SelectableText(url.toString()),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(s.close),
          ),
        ],
      ),
    );
  }
}

String zoneLabel(BuildContext context, ZonePosition position) {
  final s = context.strings;
  return switch (position) {
    ZonePosition.inside => s.insideZone,
    ZonePosition.outside => s.outsideZone,
    ZonePosition.boundary => s.zoneBoundary,
    ZonePosition.unknown => s.zoneUnknown,
  };
}

class DemoMap extends StatefulWidget {
  const DemoMap({
    super.key,
    required this.sample,
    required this.status,
    this.zone,
    this.additionalZones = const [],
    this.cameraCenter,
    this.onPick,
    this.showControls = true,
  });
  final LocationSample? sample;
  final TrackerStatus status;
  final SafeZone? zone;
  final List<SafeZone> additionalZones;
  final MapPoint? cameraCenter;
  final ValueChanged<MapPoint>? onPick;
  final bool showControls;

  @override
  State<DemoMap> createState() => _DemoMapState();
}

class _DemoMapState extends State<DemoMap> {
  final controller = TransformationController();

  @override
  void didUpdateWidget(DemoMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.sample != widget.sample) {
      controller.value = Matrix4.identity();
    }
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.strings;
    final sample = widget.sample;
    return ClipRRect(
      borderRadius: BorderRadius.circular(SafeRadius.map),
      child: ColoredBox(
        color: mapBackground,
        child: LayoutBuilder(
          builder: (context, bounds) {
            final size = Size(bounds.maxWidth, bounds.maxHeight);
            final projection = _MapProjection(
              size,
              widget.cameraCenter ?? MapPoint.bishkek,
            );
            final marker = sample == null
                ? null
                : projection.project(MapPoint.demo(sample));
            return Stack(
              fit: StackFit.expand,
              children: [
                ExcludeSemantics(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTapUp: widget.onPick == null
                        ? null
                        : (details) {
                            final point = projection.unproject(
                              controller.toScene(details.localPosition),
                            );
                            if (point.isValid) widget.onPick!(point);
                          },
                    child: InteractiveViewer(
                      transformationController: controller,
                      boundaryMargin: const EdgeInsets.all(72),
                      minScale: 1,
                      maxScale: 2.5,
                      child: SizedBox(
                        width: bounds.maxWidth,
                        height: bounds.maxHeight,
                        child: Stack(
                          children: [
                            Positioned.fill(
                              child: CustomPaint(
                                painter: _MapPainter(
                                  sample: sample,
                                  labels: [s.park, s.square, s.river, s.lane],
                                  zone: widget.zone,
                                  additionalZones: widget.additionalZones,
                                  projection: projection,
                                ),
                              ),
                            ),
                            if (marker != null)
                              Positioned(
                                left: marker.dx - 21,
                                top: marker.dy - 21,
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    border: Border.all(
                                      color: primary,
                                      width: 3,
                                    ),
                                    shape: BoxShape.circle,
                                    color: onPrimary,
                                    boxShadow: const [
                                      BoxShadow(
                                        color: Color(0x30000000),
                                        blurRadius: 8,
                                        offset: Offset(0, 3),
                                      ),
                                    ],
                                  ),
                                  child: const SizedBox.square(
                                    dimension: 42,
                                    child: Icon(
                                      Icons.person,
                                      size: 22,
                                      color: ink,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                if (widget.showControls)
                  Positioned(
                    top: 12,
                    left: 12,
                    right: 68,
                    child: Align(
                      alignment: Alignment.topLeft,
                      child: Material(
                        color: surface,
                        borderRadius: BorderRadius.circular(SafeRadius.map),
                        child: Tag(s.mapLedger, Icons.layers_outlined),
                      ),
                    ),
                  ),
                if (widget.showControls)
                  Positioned(
                    top: 12,
                    right: 12,
                    child: MapControls(
                      hasTracker: marker != null || widget.cameraCenter != null,
                      actions: MapActions(
                        zoom: (delta) {
                          final value = controller.value;
                          final previous = value.getMaxScaleOnAxis();
                          final next = (previous + delta * .35).clamp(1.0, 2.5);
                          final ratio = next / previous;
                          final center = Offset(
                            bounds.maxWidth / 2,
                            bounds.maxHeight / 2,
                          );
                          final translation = value.getTranslation();
                          controller.value =
                              Matrix4.diagonal3Values(
                                next,
                                next,
                                1,
                              )..setTranslationRaw(
                                center.dx + (translation.x - center.dx) * ratio,
                                center.dy + (translation.y - center.dy) * ratio,
                                0,
                              );
                        },
                        recenter: () {
                          final target = widget.cameraCenter == null
                              ? marker
                              : size.center(Offset.zero);
                          if (target == null) return;
                          final scale = controller.value.getMaxScaleOnAxis();
                          controller.value =
                              Matrix4.diagonal3Values(scale, scale, 1)
                                ..setTranslationRaw(
                                  size.width / 2 - target.dx * scale,
                                  size.height / 2 - target.dy * scale,
                                  0,
                                );
                        },
                      ),
                    ),
                  ),
                if (widget.status == TrackerStatus.loading)
                  Center(
                    child: CircularProgressIndicator(semanticsLabel: s.loading),
                  ),
                if (widget.showControls &&
                    sample == null &&
                    widget.onPick == null &&
                    widget.status != TrackerStatus.loading)
                  Center(
                    child: Material(
                      shape: const CircleBorder(),
                      color: surface,
                      child: Padding(
                        padding: const EdgeInsets.all(18),
                        child: Icon(
                          widget.status.icon,
                          color: widget.status.accent,
                          size: 32,
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _MapPainter extends CustomPainter {
  const _MapPainter({
    required this.sample,
    required this.labels,
    required this.zone,
    required this.additionalZones,
    required this.projection,
  });
  final LocationSample? sample;
  final List<String> labels;
  final SafeZone? zone;
  final List<SafeZone> additionalZones;
  final _MapProjection projection;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 360, size.height / 380);
    final paint = Paint()..color = mapBackground;
    canvas.drawRect(const Rect.fromLTWH(-80, -90, 520, 560), paint);
    canvas.save();
    canvas.translate(182, 174);
    canvas.rotate(-.26);
    for (var row = -5; row < 7; row++) {
      for (var col = -5; col < 6; col++) {
        final x = col * 64.0;
        final y = row * 47.0;
        paint.color = (row + col) % 3 == 0
            ? const Color(0xff172b2e)
            : const Color(0xff192e31);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(x + 5, y + 5, 54, 37),
            const Radius.circular(5),
          ),
          paint,
        );
        paint.color = const Color(0xff21383b);
        for (var unit = 0; unit < 3; unit++) {
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromLTWH(
                x + 10 + 15.0 * unit,
                y + 9,
                10,
                10 + ((row + col + unit) % 3) * 7,
              ),
              const Radius.circular(2),
            ),
            paint,
          );
        }
      }
    }
    paint
      ..color = const Color(0xff365155)
      ..strokeWidth = 6;
    for (var i = -5; i < 7; i++) {
      canvas.drawLine(Offset(-370, i * 47), Offset(380, i * 47), paint);
      canvas.drawLine(Offset(i * 64, -300), Offset(i * 64, 340), paint);
    }
    canvas.restore();
    final park = Path()
      ..moveTo(-20, 26)
      ..lineTo(60, 19)
      ..quadraticBezierTo(131, 38, 115, 93)
      ..lineTo(71, 127)
      ..quadraticBezierTo(40, 129, -20, 108)
      ..close();
    paint.color = const Color(0xff1b3430);
    canvas.drawPath(park, paint);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(220, 256, 73, 53),
        const Radius.circular(12),
      ),
      paint,
    );
    final river = Path()
      ..moveTo(321, -80)
      ..cubicTo(255, 20, 388, 88, 338, 171)
      ..cubicTo(281, 252, 315, 315, 258, 454);
    paint
      ..style = PaintingStyle.stroke
      ..strokeWidth = 28
      ..color = const Color(0xff254b53);
    canvas.drawPath(river, paint);
    final avenue = Path()
      ..moveTo(-80, 302)
      ..cubicTo(40, 249, 80, 222, 153, 214)
      ..cubicTo(260, 201, 319, 214, 430, 128);
    paint
      ..strokeWidth = 13
      ..color = const Color(0xff263e42);
    canvas.drawPath(avenue, paint);
    paint
      ..strokeWidth = 9
      ..color = const Color(0xff516e70);
    canvas.drawPath(avenue, paint);
    paint.style = PaintingStyle.fill;
    canvas.restore();
    for (final area in [?zone, ...additionalZones]) {
      final path = Path()
        ..addPolygon(area.outline.map(projection.project).toList(), true);
      canvas.drawPath(path, Paint()..color = const Color(0x3870c9ba));
      canvas.drawPath(
        path,
        Paint()
          ..color = primary
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    }
    final points = [
      const Offset(27, 76),
      const Offset(224, 275),
      const Offset(276, 106),
      const Offset(50, 244),
    ];
    for (var i = 0; i < labels.length; i++) {
      final text = TextPainter(
        text: TextSpan(
          text: labels[i],
          style: const TextStyle(
            color: Color(0xffabbdbd),
            fontSize: 10,
            fontWeight: FontWeight.w600,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      text.paint(
        canvas,
        Offset(
          points[i].dx * size.width / 360,
          points[i].dy * size.height / 380,
        ),
      );
      text.dispose();
    }
    final location = sample;
    if (location != null) {
      final center = projection.project(MapPoint.demo(location));
      final radius = math.max(
        15.0,
        location.accuracy / projection.metersPerPixel,
      );
      canvas.drawCircle(
        center,
        radius,
        Paint()..color = const Color(0x2970c9ba),
      );
      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..color = primary
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
    }
  }

  @override
  bool shouldRepaint(_MapPainter oldDelegate) =>
      oldDelegate.sample != sample ||
      oldDelegate.zone != zone ||
      oldDelegate.additionalZones != additionalZones ||
      oldDelegate.projection.center != projection.center ||
      oldDelegate.labels.join() != labels.join();
}

class _MapProjection {
  const _MapProjection(this.size, this.center);

  final Size size;
  final MapPoint center;

  double get metersPerPixel => 111320 * MapPoint.demoLatitudeSpan / size.height;
  double get latitudeScale => 111320 / metersPerPixel;
  double get longitudeScale =>
      latitudeScale * math.cos(center.latitude * math.pi / 180);

  Offset project(MapPoint point) {
    final longitudeOffset =
        (point.longitude - center.longitude + 540) % 360 - 180;
    return Offset(
      size.width / 2 + longitudeOffset * longitudeScale,
      size.height / 2 - (point.latitude - center.latitude) * latitudeScale,
    );
  }

  MapPoint unproject(Offset offset) => MapPoint(
    center.latitude - (offset.dy - size.height / 2) / latitudeScale,
    (center.longitude + (offset.dx - size.width / 2) / longitudeScale + 540) %
            360 -
        180,
  );
}

class _TrackerHealth extends StatelessWidget {
  const _TrackerHealth({required this.repo});

  final MockTrackerRepository repo;

  @override
  Widget build(BuildContext context) {
    final s = context.strings;
    final level = repo.battery;
    final low = level != null && level < 20;
    final accent = low ? warning : primary;
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                low ? SafeIcons.batteryAlert : SafeIcons.battery,
                color: accent,
              ),
              const SizedBox(width: SafeSpace.sm),
              Expanded(child: Text(s.sampleBattery)),
              Text(
                level == null ? s.unknown : '$level%',
                style: context.type.titleLarge?.copyWith(color: accent),
              ),
            ],
          ),
          if (level != null) ...[
            const SizedBox(height: SafeSpace.md),
            LinearProgressIndicator(
              value: level / 100,
              minHeight: 6,
              color: accent,
              borderRadius: BorderRadius.circular(8),
            ),
          ],
          const Divider(height: SafeSpace.xxl),
          Row(
            children: [
              Icon(
                repo.isOffline
                    ? Icons.cloud_off_outlined
                    : Icons.signal_cellular_alt_rounded,
                color: repo.isOffline ? muted : success,
              ),
              const SizedBox(width: SafeSpace.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(networkLabel(s, repo), style: context.type.labelLarge),
                    Text(s.sampleStatus, style: context.type.bodySmall),
                    Text(
                      s.sampleLastContact(
                        sampleTime(context, repo.lastContactAt),
                      ),
                      style: context.type.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
