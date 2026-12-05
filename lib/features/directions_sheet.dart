import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pointer_interceptor/pointer_interceptor.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app/design.dart';
import '../data/safe_zone.dart';

enum MapsProvider { twoGis, google, apple }

Uri twoGisWalkingRoute(
  MapPoint origin,
  MapPoint destination, {
  bool app = false,
}) {
  String coordinates(MapPoint point) =>
      '${point.longitude.toStringAsFixed(6)},${point.latitude.toStringAsFixed(6)}';
  final path =
      '/routeSearch/rsType/pedestrian'
      '/from/${coordinates(origin)}/to/${coordinates(destination)}';
  return app
      ? Uri(scheme: 'dgis', host: '2gis.ru', path: path)
      : Uri.https('2gis.ru', '/bishkek$path');
}

Future<void> showDirections(BuildContext context, MapPoint destination) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) =>
          PointerInterceptor(child: _DirectionsSheet(destination: destination)),
    );

class _DirectionsSheet extends StatefulWidget {
  const _DirectionsSheet({required this.destination});
  final MapPoint destination;

  @override
  State<_DirectionsSheet> createState() => _DirectionsSheetState();
}

class _DirectionsSheetState extends State<_DirectionsSheet> {
  Uri? failedLink;
  bool opening = false;

  String label(MapsProvider provider) => switch (provider) {
    MapsProvider.twoGis => '2GIS',
    MapsProvider.google => context.strings.googleMaps,
    MapsProvider.apple => context.strings.appleMaps,
  };

  Future<void> open(MapsProvider provider) async {
    if (opening) return;
    final destination = widget.destination;
    // Use a second fictional point for the origin. No location permission
    // or current device position is needed to preview these directions.
    final home = MapPoint.fromDemoPosition(.52, .44);
    final origin =
        destination.latitude == home.latitude &&
            destination.longitude == home.longitude
        ? MapPoint.fromDemoPosition(.35, .57)
        : home;
    String coordinates(MapPoint point) =>
        '${point.latitude.toStringAsFixed(6)},${point.longitude.toStringAsFixed(6)}';
    final link = switch (provider) {
      MapsProvider.twoGis => twoGisWalkingRoute(origin, destination),
      MapsProvider.google => Uri.https('www.google.com', '/maps/dir/', {
        'api': '1',
        'origin': coordinates(origin),
        'destination': coordinates(destination),
        'travelmode': 'walking',
      }),
      MapsProvider.apple => Uri.https('maps.apple.com', '/', {
        'saddr': coordinates(origin),
        'daddr': coordinates(destination),
        'dirflg': 'w',
      }),
    };
    setState(() {
      opening = true;
      failedLink = null;
    });
    Future<bool> launch(Uri uri) async {
      try {
        return await launchUrl(uri, mode: LaunchMode.externalApplication);
      } catch (_) {
        return false;
      }
    }

    final mobile =
        !kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.android ||
            defaultTargetPlatform == TargetPlatform.iOS);
    final launched =
        (provider == MapsProvider.twoGis &&
            mobile &&
            await launch(twoGisWalkingRoute(origin, destination, app: true))) ||
        await launch(link);
    if (!mounted) return;
    if (launched && provider != MapsProvider.twoGis) {
      Navigator.pop(context);
    } else {
      setState(() {
        opening = false;
        failedLink = launched ? null : link;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.strings;
    final options = [
      MapsProvider.twoGis,
      MapsProvider.google,
      if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS)
        MapsProvider.apple,
    ];
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(s.directions, style: context.type.headlineSmall),
            const SizedBox(height: SafeSpace.sm),
            Text(s.directionsDemoHint),
            const SizedBox(height: SafeSpace.lg),
            for (final provider in options)
              ListTile(
                enabled: !opening,
                contentPadding: EdgeInsets.zero,
                leading: switch (provider) {
                  MapsProvider.twoGis => const CircleAvatar(
                    backgroundColor: Color(0xffd9f69a),
                    foregroundColor: Color(0xff283918),
                    child: Text(
                      '2',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                  MapsProvider.google => const CircleAvatar(
                    backgroundColor: Color(0xffe8f0fe),
                    foregroundColor: Color(0xff174ea6),
                    child: Icon(Icons.location_on_rounded),
                  ),
                  MapsProvider.apple => const CircleAvatar(
                    backgroundColor: Color(0xffdff5ea),
                    foregroundColor: Color(0xff225646),
                    child: Icon(Icons.navigation_rounded),
                  ),
                },
                title: Text(label(provider)),
                trailing: const Icon(Icons.open_in_new_rounded, size: 18),
                onTap: () => open(provider),
              ),
            if (failedLink case final link?) ...[
              Semantics(liveRegion: true, child: Text(s.directionsUnavailable)),
              TextButton.icon(
                onPressed: () async {
                  try {
                    await Clipboard.setData(
                      ClipboardData(text: link.toString()),
                    );
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context)
                        .showSnackBar(SnackBar(content: Text(s.linkCopied)));
                  } catch (_) {
                    // The selectable URL remains available if clipboard access is blocked.
                  }
                },
                icon: const Icon(Icons.copy_rounded),
                label: Text(s.copyLink),
              ),
              SelectableText(link.toString(), style: context.type.bodySmall),
            ],
          ],
        ),
      ),
    );
  }
}
