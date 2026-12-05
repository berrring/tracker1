import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:pointer_interceptor/pointer_interceptor.dart';

import '../app/design.dart';
import '../data/mock_tracker_repository.dart';
import '../maps/map_model.dart';
import '../maps/tracker_map.dart';
import 'directions_sheet.dart';

class MapScreen extends StatefulWidget {
  const MapScreen({
    super.key,
    required this.repo,
    required this.places,
    required this.onPair,
    required this.onPlaces,
    required this.interactiveMaps,
    this.brand,
  });

  final MockTrackerRepository repo;
  final List<SavedPlace> places;
  final VoidCallback onPair;
  final VoidCallback onPlaces;
  final bool interactiveMaps;
  final Widget? brand;

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  final sheet = DraggableScrollableController();

  @override
  void dispose() {
    sheet.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final position = widget.repo.location;
    final active =
        widget.places
            .where(
              (place) => place.zone.positionOf(position) == ZonePosition.inside,
            )
            .firstOrNull ??
        widget.places.firstOrNull;
    final others = [
      for (final place in widget.places)
        if (place != active) place.zone,
    ];
    return LayoutBuilder(
      builder: (context, bounds) {
        final sideBySide = bounds.maxWidth >= 690;
        final map = TrackerMap(
          key: const ValueKey('dashboard-map'),
          sample: position,
          status: widget.repo.status,
          zone: active?.zone,
          additionalZones: others,
          interactive: widget.interactiveMaps,
          edgeToEdge: true,
          attributionAboveSheet: !sideBySide,
          overlayTop: sideBySide ? 12 : 64,
          illustration: DemoMap(
            sample: position,
            status: widget.repo.status,
            zone: active?.zone,
            additionalZones: others,
            edgeToEdge: true,
            overlayTop: sideBySide ? 12 : 64,
          ),
        );
        final details = _TrackerDetails(
          repo: widget.repo,
          place: active,
          onPair: widget.onPair,
          onPlaces: widget.onPlaces,
        );
        if (sideBySide) {
          return Row(
            children: [
              Expanded(child: map),
              SizedBox(
                width: 326,
                child: Material(
                  color: context.colors.surface,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
                    children: [details],
                  ),
                ),
              ),
            ],
          );
        }

        final initial = (246 / bounds.maxHeight).clamp(.32, .62);
        final minimum = (104 / bounds.maxHeight).clamp(.16, initial);
        final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
        final detailsHeight =
            344.0 +
            (widget.repo.alert == null ? 0 : 82) +
            (position?.isStale == true ? 40 : 0);
        final expanded = (detailsHeight * scale / bounds.maxHeight).clamp(
          initial + .06,
          .70,
        );
        return Stack(
          fit: StackFit.expand,
          children: [
            AnimatedBuilder(
              animation: sheet,
              child: map,
              builder: (context, map) {
                final extent = sheet.isAttached ? sheet.size : initial;
                return Positioned.fill(
                  bottom: bounds.maxHeight * extent - 12,
                  child: map!,
                );
              },
            ),
            if (widget.brand case final mark?)
              PositionedDirectional(
                start: 14,
                top: 10,
                child: Material(
                  color: context.colors.surface,
                  borderRadius: BorderRadius.circular(SafeRadius.control),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    child: mark,
                  ),
                ),
              ),
            DraggableScrollableSheet(
              controller: sheet,
              minChildSize: minimum,
              initialChildSize: initial,
              maxChildSize: expanded,
              snap: true,
              snapSizes: [if (initial > minimum) initial],
              shouldCloseOnMinExtent: false,
              builder: (context, scroll) => PointerInterceptor(
                child: Material(
                  color: context.colors.surface,
                  elevation: 12,
                  clipBehavior: Clip.antiAlias,
                  shape: const RoundedRectangleBorder(
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(SafeRadius.sheet),
                    ),
                  ),
                  child: ScrollConfiguration(
                    behavior: ScrollConfiguration.of(context).copyWith(
                      dragDevices: {
                        PointerDeviceKind.touch,
                        PointerDeviceKind.mouse,
                        PointerDeviceKind.stylus,
                        PointerDeviceKind.trackpad,
                      },
                    ),
                    child: ListView(
                      controller: scroll,
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
                      children: [
                        _SheetHandle(
                          onTap: () {
                            if (!sheet.isAttached) return;
                            final target = sheet.size > initial + .03
                                ? initial
                                : expanded;
                            HapticFeedback.selectionClick();
                            sheet.animateTo(
                              target,
                              duration: const Duration(milliseconds: 240),
                              curve: Curves.easeOutCubic,
                            );
                          },
                        ),
                        details,
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _SheetHandle extends StatelessWidget {
  const _SheetHandle({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SizedBox(
        height: 48,
        child: Semantics(
          label: context.strings.trackerSheet,
          button: true,
          onTap: onTap,
          child: InkWell(
            excludeFromSemantics: true,
            onTap: onTap,
            child: Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: context.colors.muted,
                  borderRadius: BorderRadius.circular(SafeRadius.pill),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TrackerDetails extends StatelessWidget {
  const _TrackerDetails({
    required this.repo,
    required this.place,
    required this.onPair,
    required this.onPlaces,
  });
  final MockTrackerRepository repo;
  final SavedPlace? place;
  final VoidCallback onPair;
  final VoidCallback onPlaces;

  @override
  Widget build(BuildContext context) {
    final s = context.strings;
    final sample = repo.location;
    final status = repo.status;
    final battery = repo.battery;
    final connectionColor = repo.isOffline
        ? context.colors.offline
        : context.colors.success;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            CircleAvatar(
              backgroundColor: context.colors.primaryContainer,
              foregroundColor: context.colors.primary,
              child: Icon(Icons.person_outline_rounded),
            ),
            const SizedBox(width: SafeSpace.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    repo.hasTracker ? s.ayan : s.empty,
                    style: context.type.headlineSmall,
                  ),
                  if (repo.hasDeviceData)
                    Text(
                      networkLabel(s, repo),
                      style: context.type.bodySmall?.copyWith(
                        color: connectionColor,
                      ),
                    ),
                ],
              ),
            ),
            if (battery != null) ...[
              const SizedBox(width: SafeSpace.sm),
              Semantics(
                label: s.sampleBattery,
                child: Tag(
                  '$battery%',
                  battery < 20 ? SafeIcons.batteryAlert : SafeIcons.battery,
                  accent: battery < 20
                      ? context.colors.warning
                      : context.colors.primary,
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: SafeSpace.md),
        if (repo.alert case final alert?) ...[
          Semantics(
            liveRegion: true,
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(
                Icons.notifications_outlined,
                color: trackerEventColor(context, alert.kind),
              ),
              title: Text(trackerEventTitle(s, alert.kind)),
              subtitle: Text(sampleTime(context, alert.at)),
              trailing: IconButton(
                tooltip: s.close,
                onPressed: repo.dismissAlert,
                icon: const Icon(Icons.close),
              ),
            ),
          ),
          const SizedBox(height: SafeSpace.sm),
        ],
        if (sample != null) ...[
          Text(s.sample, style: context.type.labelLarge),
          Wrap(
            spacing: 12,
            runSpacing: 4,
            children: [
              Tooltip(
                message: sampleTime(context, sample.observedAt),
                child: Text(
                  relativeSampleTime(s, repo.now, sample.observedAt),
                  style: context.type.bodySmall,
                ),
              ),
              Text(
                s.gpsAccuracy('±${sample.accuracy} ${s.metersUnit}'),
                style: context.type.bodySmall,
              ),
            ],
          ),
          if (status != TrackerStatus.fresh || sample.isStale)
            Padding(
              padding: const EdgeInsets.only(top: SafeSpace.sm),
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: StatusTag(
                  sample.isStale && !repo.isOffline
                      ? TrackerStatus.stale
                      : status,
                ),
              ),
            ),
          const SizedBox(height: SafeSpace.md),
          FilledButton.icon(
            onPressed: () => showDirections(context, MapPoint.demo(sample)),
            icon: const Icon(Icons.directions_outlined, size: 20),
            label: Text(s.directions),
          ),
        ] else ...[
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: StatusTag(status),
          ),
          const SizedBox(height: SafeSpace.sm),
          Text(status.detail(s)),
          if (status == TrackerStatus.empty)
            FilledButton(onPressed: onPair, child: Text(s.pairTracker)),
          if (status == TrackerStatus.error)
            OutlinedButton(
              onPressed: () => repo.select(TrackerStatus.fresh),
              child: Text(s.retry),
            ),
        ],
        const Divider(height: SafeSpace.xxl),
        if (repo.hasDeviceData)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(
              Icons.schedule_outlined,
              color: context.colors.primary,
            ),
            title: Text(s.updateDetails),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => showDialog<void>(
              context: context,
              builder: (dialog) => AlertDialog(
                scrollable: true,
                title: Text(s.updateDetails),
                content: Text(
                  [
                    if (sample != null)
                      '${s.sample}: ${sampleTime(context, sample.observedAt)}',
                    s.sampleLastContact(
                      sampleTime(context, repo.lastContactAt),
                    ),
                  ].join('\n\n'),
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(dialog),
                    child: Text(s.close),
                  ),
                ],
              ),
            ),
          ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: Icon(
            Icons.crop_square_rounded,
            color: context.colors.primary,
          ),
          title: Text(
            place == null || place!.name.isEmpty ? s.safeZone : place!.name,
          ),
          subtitle: Text(
            place == null
                ? s.addZone
                : zoneLabel(context, place!.zone.positionOf(sample)),
          ),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: onPlaces,
        ),
      ],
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
    this.edgeToEdge = false,
    this.overlayTop = 12,
  });
  final LocationSample? sample;
  final TrackerStatus status;
  final SafeZone? zone;
  final List<SafeZone> additionalZones;
  final MapPoint? cameraCenter;
  final ValueChanged<MapPoint>? onPick;
  final bool showControls;
  final bool edgeToEdge;
  final double overlayTop;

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
      borderRadius: BorderRadius.circular(
        widget.edgeToEdge ? 0 : SafeRadius.map,
      ),
      child: ColoredBox(
        color: context.colors.mapBackground,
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
                                  colors: context.colors,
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
                                      color: context.colors.primary,
                                      width: 3,
                                    ),
                                    shape: BoxShape.circle,
                                    color: context.colors.onPrimary,
                                    boxShadow: const [
                                      BoxShadow(
                                        color: Color(0x30000000),
                                        blurRadius: 8,
                                        offset: Offset(0, 3),
                                      ),
                                    ],
                                  ),
                                  child: SizedBox.square(
                                    dimension: 42,
                                    child: Icon(
                                      Icons.person,
                                      size: 22,
                                      color: context.colors.ink,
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
                    top: widget.overlayTop,
                    left: 12,
                    right: 68,
                    child: Align(
                      alignment: Alignment.topLeft,
                      child: Material(
                        color: context.colors.surface,
                        borderRadius: BorderRadius.circular(
                          widget.edgeToEdge ? 0 : SafeRadius.map,
                        ),
                        child: Tag(s.demoModeLabel, SafeIcons.demo),
                      ),
                    ),
                  ),
                if (widget.showControls)
                  Positioned(
                    top: widget.overlayTop,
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
                      color: context.colors.surface,
                      child: Padding(
                        padding: const EdgeInsets.all(18),
                        child: Icon(
                          widget.status.icon,
                          color: widget.status.accent(context),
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
    required this.colors,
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

  final SalvusColors colors;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 360, size.height / 380);
    final paint = Paint()..color = colors.mapBackground;
    canvas.drawRect(const Rect.fromLTWH(-80, -90, 520, 560), paint);
    canvas.save();
    canvas.translate(182, 174);
    canvas.rotate(-.26);
    for (var row = -5; row < 7; row++) {
      for (var col = -5; col < 6; col++) {
        final x = col * 64.0;
        final y = row * 47.0;
        paint.color = (row + col) % 3 == 0
            ? (colors.isLight
                  ? const Color(0xffe1ebe8)
                  : const Color(0xff172b2e))
            : (colors.isLight
                  ? const Color(0xffe9f0ee)
                  : const Color(0xff192e31));
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(x + 5, y + 5, 54, 37),
            const Radius.circular(5),
          ),
          paint,
        );
        paint.color = (colors.isLight
            ? const Color(0xffc6d8d4)
            : const Color(0xff21383b));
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
      ..color = (colors.isLight
          ? const Color(0xffa7c0bd)
          : const Color(0xff365155))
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
    paint.color = (colors.isLight
        ? const Color(0xffcde4d4)
        : const Color(0xff1b3430));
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
      ..color = (colors.isLight
          ? const Color(0xff8ebdc6)
          : const Color(0xff254b53));
    canvas.drawPath(river, paint);
    final avenue = Path()
      ..moveTo(-80, 302)
      ..cubicTo(40, 249, 80, 222, 153, 214)
      ..cubicTo(260, 201, 319, 214, 430, 128);
    paint
      ..strokeWidth = 13
      ..color = (colors.isLight
          ? const Color(0xffb9d2ce)
          : const Color(0xff263e42));
    canvas.drawPath(avenue, paint);
    paint
      ..strokeWidth = 9
      ..color = (colors.isLight
          ? const Color(0xff7faaa4)
          : const Color(0xff516e70));
    canvas.drawPath(avenue, paint);
    paint.style = PaintingStyle.fill;
    canvas.restore();
    for (final area in [?zone, ...additionalZones]) {
      final path = Path()
        ..addPolygon(area.outline.map(projection.project).toList(), true);
      canvas.drawPath(
        path,
        Paint()
          ..color = (colors.isLight
              ? const Color(0x3814796e)
              : const Color(0x3870c9ba)),
      );
      canvas.drawPath(
        path,
        Paint()
          ..color = colors.primary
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
          style: TextStyle(
            color: (colors.isLight
                ? const Color(0xff425e60)
                : const Color(0xffabbdbd)),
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
        Paint()
          ..color = (colors.isLight
              ? const Color(0x2914796e)
              : const Color(0x2970c9ba)),
      );
      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..color = colors.primary
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
    }
  }

  @override
  bool shouldRepaint(_MapPainter oldDelegate) =>
      oldDelegate.colors.isLight != colors.isLight ||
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
