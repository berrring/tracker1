import 'dart:convert';
import 'dart:math' as math;

import 'mock_tracker_repository.dart';

class MapPoint {
  const MapPoint(this.latitude, this.longitude);

  static const bishkek = MapPoint(42.8757, 74.6026);
  static const demoLatitudeSpan = .015;
  static const demoLongitudeSpan = .020;

  factory MapPoint.demo(LocationSample? sample) =>
      sample == null ? bishkek : MapPoint.fromDemoPosition(sample.x, sample.y);

  factory MapPoint.fromDemoPosition(double x, double y) => MapPoint(
    bishkek.latitude + (.5 - y) * demoLatitudeSpan,
    bishkek.longitude + (x - .5) * demoLongitudeSpan,
  );

  final double latitude;
  final double longitude;

  bool get isValid =>
      latitude.isFinite &&
      longitude.isFinite &&
      latitude.abs() <= 85 &&
      longitude.abs() <= 180;

  Uri get googleMapsUrl => Uri.https('www.google.com', '/maps/search/', {
    'api': '1',
    'query': '${latitude.toStringAsFixed(6)},${longitude.toStringAsFixed(6)}',
  });
}

enum ZonePosition { inside, outside, boundary, unknown }

class SafeZone {
  const SafeZone({required this.center, required this.sideMeters});

  static const minSide = 100;
  static const maxSide = 1000;
  static const defaultSide = 400;
  static const _metersPerLatitudeDegree = 111320.0;

  final MapPoint center;
  final int sideMeters;

  double get _metersPerLongitudeDegree =>
      _metersPerLatitudeDegree * math.cos(center.latitude * math.pi / 180);

  List<MapPoint> get outline {
    final dy = sideMeters / 2 / _metersPerLatitudeDegree;
    final dx = sideMeters / 2 / _metersPerLongitudeDegree;
    final south = center.latitude - dy;
    final north = center.latitude + dy;
    final west = center.longitude - dx;
    final east = center.longitude + dx;
    return [
      MapPoint(south, west),
      MapPoint(south, east),
      MapPoint(north, east),
      MapPoint(north, west),
      MapPoint(south, west),
    ];
  }

  ZonePosition positionOf(LocationSample? sample) {
    if (sample == null) return ZonePosition.unknown;
    final point = MapPoint.demo(sample);
    final dy =
        (point.latitude - center.latitude).abs() * _metersPerLatitudeDegree;
    final longitudeDistance = (point.longitude - center.longitude).abs();
    final dx =
        math.min(longitudeDistance, 360 - longitudeDistance) *
        _metersPerLongitudeDegree;
    final half = sideMeters / 2;
    final distanceOutside = math.sqrt(
      math.pow(math.max(0, dx - half), 2) + math.pow(math.max(0, dy - half), 2),
    );
    if (distanceOutside > sample.accuracy) return ZonePosition.outside;
    if (math.max(dx, dy) + sample.accuracy < half) return ZonePosition.inside;
    return ZonePosition.boundary;
  }

  String encode() =>
      jsonEncode([center.latitude, center.longitude, sideMeters]);

  static SafeZone? decode(String? value) {
    if (value == null || value.isEmpty) return null;
    try {
      final data = jsonDecode(value);
      if (data case [final num latitude, final num longitude, final int side]) {
        final center = MapPoint(latitude.toDouble(), longitude.toDouble());
        if (center.isValid && side >= minSide && side <= maxSide) {
          return SafeZone(center: center, sideMeters: side);
        }
      }
    } on FormatException {
      // Recover by letting the parent create a new demo zone.
    }
    return null;
  }
}

class SavedPlace {
  const SavedPlace({required this.id, required this.name, required this.zone});

  final String id;
  final String name;
  final SafeZone zone;

  static String encodeAll(List<SavedPlace> places) => jsonEncode([
    for (final place in places) [place.id, place.name, place.zone.encode()],
  ]);

  static List<SavedPlace> restore(String? value, String? legacyZone) {
    if (value == null) {
      final zone = SafeZone.decode(legacyZone);
      return zone == null
          ? []
          : [SavedPlace(id: 'original', name: '', zone: zone)];
    }
    try {
      final data = jsonDecode(value);
      if (data is! List) return [];
      final places = <String, SavedPlace>{};
      for (final entry in data) {
        if (entry case [
          final String id,
          final String name,
          final String encoded,
        ]) {
          final zone = SafeZone.decode(encoded);
          if (zone != null) {
            places[id] = SavedPlace(id: id, name: name, zone: zone);
          }
        }
      }
      return places.values.toList();
    } on FormatException {
      return [];
    }
  }
}
