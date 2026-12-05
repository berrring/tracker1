import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'demo_store.dart';

enum TrackerStatus {
  fresh,
  stale,
  offline,
  lowBattery,
  sos,
  loading,
  empty,
  unavailable,
  error,
}

enum SosDemoState { ready, preparing, sending, acknowledged, offline }

enum TrackerEventKind { sosAcknowledged, sosUnconfirmed, lowBattery, offline }

enum SampleStop {
  home(.52, .44),
  school(.68, .38),
  sports(.35, .57);

  const SampleStop(this.x, this.y);
  final double x;
  final double y;
}

class LocationSample {
  const LocationSample(
    this.x,
    this.y,
    this.accuracy,
    this.age, {
    this.observedAt,
    this.simulatedStale = false,
  });
  final double x;
  final double y;
  final int accuracy;
  final Duration age;
  final DateTime? observedAt;
  final bool simulatedStale;

  bool get isStale => simulatedStale || age >= const Duration(minutes: 5);
}

class TrackerEvent {
  const TrackerEvent(this.kind, this.at);
  final TrackerEventKind kind;
  final DateTime at;
}

class MockTrackerRepository extends ChangeNotifier {
  MockTrackerRepository({
    DemoStore? store,
    DateTime Function()? clock,
    bool tick = false,
  }) : _store = store,
       _clock = clock ?? DateTime.now {
    if (tick) {
      _ticker = Timer.periodic(
        const Duration(minutes: 1),
        (_) => notifyListeners(),
      );
    }
    final now = this.now;
    _pairedAt = now;
    _contactAt = now;
    _fixAt = now;
    final restored = _restore(store?.read('tracker'));
    if (!restored) {
      _battery = _status == TrackerStatus.lowBattery ? 18 : 82;
      if (_status == TrackerStatus.stale) {
        _fixAt = now.subtract(const Duration(minutes: 24));
        _accuracy = 32;
      } else if (_status == TrackerStatus.offline) {
        _fixAt = _contactAt = now.subtract(const Duration(minutes: 12));
      } else if (_status == TrackerStatus.unavailable || !hasTracker) {
        _fixAt = null;
      }
      if (hasTracker && _fixAt != null) _rememberFix();
      _save(notify: false);
    }
  }

  Timer? _ticker;

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  final DemoStore? _store;
  final DateTime Function() _clock;
  static const trackerId = 'ST-042';
  static const pairingCode = 'ST-042-719';

  TrackerStatus _status = TrackerStatus.fresh;
  bool _notifyBattery = true;
  bool _notifyNetwork = true;
  late DateTime _pairedAt;
  DateTime? _contactAt;
  DateTime? _fixAt;
  SampleStop _stop = SampleStop.home;
  int _accuracy = 18;
  bool _fixMarkedStale = false;
  int _battery = 82;
  final _visits = <(SampleStop, DateTime)>[];
  final _events = <TrackerEvent>[];
  TrackerEvent? _alert;

  DateTime get now => _clock().toUtc();
  TrackerStatus get scenario => _status;
  TrackerStatus get status =>
      (_status == TrackerStatus.fresh || _status == TrackerStatus.sos) &&
          (location?.isStale ?? false)
      ? TrackerStatus.stale
      : _status;
  bool get notifyBattery => _notifyBattery;
  bool get notifyNetwork => _notifyNetwork;
  bool get sosAcknowledged =>
      _events.any((event) => event.kind == TrackerEventKind.sosAcknowledged);
  List<TrackerEvent> get events => List.unmodifiable(_events.reversed);
  TrackerEvent? get alert => _alert;
  bool get hasTracker => _status != TrackerStatus.empty;
  bool get hasDeviceData =>
      hasTracker &&
      _status != TrackerStatus.loading &&
      _status != TrackerStatus.error;
  bool get isOffline => _status == TrackerStatus.offline;
  bool get canTestSos => hasDeviceData;
  int? get battery => hasDeviceData ? _battery : null;
  DateTime? get lastContactAt => hasDeviceData ? _contactAt : null;
  SampleStop get stop => _stop;

  LocationSample? get location {
    final at = _fixAt;
    if (!hasDeviceData || _status == TrackerStatus.unavailable || at == null) {
      return null;
    }
    final age = now.difference(at);
    return LocationSample(
      _stop.x,
      _stop.y,
      _accuracy,
      age.isNegative ? Duration.zero : age,
      observedAt: at,
      simulatedStale: _fixMarkedStale,
    );
  }

  void select(TrackerStatus value) {
    if (value == TrackerStatus.empty) {
      remove();
      return;
    }
    final previous = _status;
    final time = now;
    _status = value == TrackerStatus.sos ? TrackerStatus.fresh : value;
    if (previous == TrackerStatus.empty) {
      _pairedAt = time;
      _stop = SampleStop.home;
    }
    switch (_status) {
      case TrackerStatus.fresh:
      case TrackerStatus.lowBattery:
        _battery = _status == TrackerStatus.lowBattery ? 18 : 82;
        _recordFix(time);
      case TrackerStatus.stale:
        _contactAt = time;
        // A stale scenario refreshes the heartbeat while retaining the fix.
        _fixMarkedStale = true;
      case TrackerStatus.unavailable:
        _contactAt = time;
        _fixAt = null;
      case TrackerStatus.offline:
        // Keep the last contact and fix while the tracker is disconnected.
        break;
      default:
        break;
    }
    if (previous != _status) {
      if (_status == TrackerStatus.lowBattery && _notifyBattery) {
        _recordEvent(TrackerEventKind.lowBattery);
      } else if (isOffline && _notifyNetwork) {
        _recordEvent(TrackerEventKind.offline);
      }
    }
    _save();
  }

  bool get canAdvanceLocation =>
      _status == TrackerStatus.fresh || _status == TrackerStatus.lowBattery;

  void advanceLocation() {
    if (!canAdvanceLocation) return;
    _stop = SampleStop.values[(_stop.index + 1) % SampleStop.values.length];
    _recordFix(now);
    _save();
  }

  void _recordFix(DateTime time) {
    _contactAt = _fixAt = time;
    _fixMarkedStale = false;
    _accuracy = 18;
    _rememberFix();
  }

  void _rememberFix() {
    _visits.add((_stop, _fixAt!));
    if (_visits.length > 250) _visits.removeAt(0);
  }

  List<(SampleStop, DateTime)> visitsOn(DateTime date) {
    if (!hasTracker) return [];
    final localStart = DateTime(date.year, date.month, date.day);
    final localEnd = DateTime(date.year, date.month, date.day + 1);
    final day = DateTime.utc(date.year, date.month, date.day);
    final anchor = _pairedAt.toLocal();
    final offset = DateTime.utc(
      anchor.year,
      anchor.month,
      anchor.day,
    ).difference(day).inDays;
    final visits = <(SampleStop, DateTime)>[
      if (offset > 0 && offset < 14) ...[
        (SampleStop.home, localStart.add(const Duration(hours: 8)).toUtc()),
        if (offset % 7 < 5)
          (
            SampleStop.school,
            localStart.add(const Duration(hours: 10)).toUtc(),
          ),
        if (offset.isEven)
          (
            SampleStop.sports,
            localStart.add(const Duration(hours: 16)).toUtc(),
          ),
        (SampleStop.home, localStart.add(const Duration(hours: 18)).toUtc()),
      ],
      ..._visits.where(
        (visit) =>
            !visit.$2.isBefore(localStart) && visit.$2.isBefore(localEnd),
      ),
    ]..sort((a, b) => a.$2.compareTo(b.$2));
    final stops = <(SampleStop, DateTime)>[];
    for (final visit in visits) {
      if (stops.lastOrNull?.$1 != visit.$1) stops.add(visit);
    }
    return stops;
  }

  static bool isPairingCodeValid(String code) =>
      code.trim().toUpperCase() == pairingCode;

  bool pair(String code) {
    if (!isPairingCodeValid(code)) return false;
    select(TrackerStatus.fresh);
    return true;
  }

  void resetDemo() {
    _status = TrackerStatus.fresh;
    _pairedAt = now;
    _stop = SampleStop.home;
    _battery = 82;
    _notifyBattery = true;
    _notifyNetwork = true;
    _visits.clear();
    _events.clear();
    _alert = null;
    _recordFix(_pairedAt);
    _save();
  }

  void remove() {
    _status = TrackerStatus.empty;
    _contactAt = _fixAt = null;
    _visits.clear();
    _events.clear();
    _alert = null;
    _save();
  }

  SosDemoState startSos() {
    if (canTestSos && !isOffline) return SosDemoState.preparing;
    if (hasTracker) _finishSos(TrackerEventKind.sosUnconfirmed);
    return SosDemoState.offline;
  }

  SosDemoState advanceSos(SosDemoState current) {
    if (current != SosDemoState.preparing && current != SosDemoState.sending) {
      return current;
    }
    if (!canTestSos || isOffline) {
      if (hasTracker) _finishSos(TrackerEventKind.sosUnconfirmed);
      return SosDemoState.offline;
    }
    if (current == SosDemoState.preparing) return SosDemoState.sending;
    _contactAt = now;
    _finishSos(TrackerEventKind.sosAcknowledged);
    return SosDemoState.acknowledged;
  }

  void _finishSos(TrackerEventKind kind) {
    _recordEvent(kind);
    _save();
  }

  void _recordEvent(TrackerEventKind kind) {
    final event = TrackerEvent(kind, now);
    _events.add(event);
    if (_events.length > 100) _events.removeAt(0);
    _alert = event;
  }

  void dismissAlert() {
    _alert = null;
    _save();
  }

  void changePreferences({bool? battery, bool? network}) {
    _notifyBattery = battery ?? _notifyBattery;
    _notifyNetwork = network ?? _notifyNetwork;
    if ((_alert?.kind == TrackerEventKind.lowBattery && !_notifyBattery) ||
        (_alert?.kind == TrackerEventKind.offline && !_notifyNetwork)) {
      _alert = null;
    }
    _save();
  }

  bool _restore(String? saved) {
    if (saved == null) return false;
    try {
      final data = jsonDecode(saved);
      if (data is! Map<String, dynamic>) return false;
      _status = TrackerStatus.values.byName(data['status'] as String);
      if (_status == TrackerStatus.sos) _status = TrackerStatus.fresh;
      _notifyBattery = data['notifyBattery'] != false;
      _notifyNetwork = data['notifyNetwork'] != false;
      if (data['version'] != 2) return false;
      DateTime? time(Object? raw) =>
          raw is String ? DateTime.tryParse(raw) : null;
      _pairedAt = time(data['pairedAt']) ?? _pairedAt;
      _contactAt = time(data['lastSeenAt']);
      _fixAt = time(data['fixAt']);
      _stop = SampleStop.values.byName(data['stop'] as String);
      _accuracy = data['accuracy'] as int;
      _fixMarkedStale = data['fixMarkedStale'] == true;
      _battery =
          data['battery'] as int? ??
          (_status == TrackerStatus.lowBattery ? 18 : 82);
      for (final row in data['visits'] as List) {
        if (row case [final String name, final String at]) {
          final parsed = time(at);
          if (parsed != null) {
            _visits.add((SampleStop.values.byName(name), parsed));
          }
        }
      }
      for (final row in data['events'] as List) {
        if (row case [final String name, final String at]) {
          final parsed = time(at);
          if (parsed != null) {
            _events.add(
              TrackerEvent(TrackerEventKind.values.byName(name), parsed),
            );
          }
        }
      }
      if (data['showAlert'] == true) _alert = _events.lastOrNull;
      return true;
    } on FormatException {
      return false;
    } on ArgumentError {
      return false;
    } on TypeError {
      return false;
    }
  }

  void _save({bool notify = true}) {
    _store?.write(
      'tracker',
      jsonEncode({
        'version': 2,
        'status': _status.name,
        'notifyBattery': _notifyBattery,
        'notifyNetwork': _notifyNetwork,
        'pairedAt': _pairedAt.toIso8601String(),
        'lastSeenAt': _contactAt?.toIso8601String(),
        'fixAt': _fixAt?.toIso8601String(),
        'stop': _stop.name,
        'accuracy': _accuracy,
        'fixMarkedStale': _fixMarkedStale,
        'battery': _battery,
        'visits': [
          for (final (stop, at) in _visits) [stop.name, at.toIso8601String()],
        ],
        'events': [
          for (final event in _events)
            [event.kind.name, event.at.toIso8601String()],
        ],
        'showAlert': _alert != null,
      }),
    );
    if (notify) notifyListeners();
  }
}
