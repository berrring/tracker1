import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:safetrack_family/app/app.dart';
import 'package:safetrack_family/data/demo_store.dart';
import 'package:safetrack_family/data/mock_tracker_repository.dart';
import 'package:safetrack_family/data/safe_zone.dart';
import 'package:safetrack_family/features/directions_sheet.dart';
import 'package:safetrack_family/features/map_screen.dart';
import 'package:safetrack_family/maps/tracker_map.dart';

class _Store implements DemoStore {
  _Store({String? mode = 'parent', bool demo = true}) {
    if (mode != null && demo) values['demoMode'] = 'true';
    if (mode != null) values['mode'] = mode;
  }

  final values = <String, String>{'language': 'en'};

  @override
  String? read(String key) => values[key];

  @override
  void write(String key, String value) => values[key] = value;
}

Future<void> _openApp(
  WidgetTester tester, {
  MockTrackerRepository? repo,
  _Store? store,
  Size size = const Size(420, 880),
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.binding.setSurfaceSize(size);
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    SafeTrackApp(repository: repo, store: store ?? _Store()),
  );
  await tester.pumpAndSettle();
}

Future<void> tap(WidgetTester tester, Finder target) async {
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
}

Finder nav(String label) =>
    find.descendant(of: find.byType(NavigationBar), matching: find.text(label));

Future<void> openTrackerTools(WidgetTester tester) async {
  await tap(tester, nav('Settings'));
  await tester.scrollUntilVisible(find.text('Developer tools'), 320);
  await tap(tester, find.text('Developer tools'));
  await tap(tester, find.text('Tracker preview tools'));
}

Future<void> enterPairingCode(WidgetTester tester) async {
  await tester.enterText(
    find.byType(TextField),
    MockTrackerRepository.pairingCode,
  );
  await tap(tester, find.text('Continue'));
}

void main() {
  test('2GIS walking links encode fictional longitude before latitude', () {
    const start = MapPoint(42.8775, 74.6019);
    const finish = MapPoint(42.876611, 74.603);
    const route =
        '/routeSearch/rsType/pedestrian'
        '/from/74.601900,42.877500/to/74.603000,42.876611';
    expect(
      twoGisWalkingRoute(start, finish).toString(),
      'https://2gis.ru/bishkek$route',
    );
    expect(
      twoGisWalkingRoute(start, finish, app: true).toString(),
      'dgis://2gis.ru$route',
    );
  });
  testWidgets('child empty workspace retains role and appearance', (
    tester,
  ) async {
    final store = _Store(mode: 'child', demo: false);
    await _openApp(tester, store: store);
    expect(find.text('No tracker connected'), findsOneWidget);
    expect(find.text('Family account'), findsNothing);
    await tap(tester, find.byTooltip('Appearance'));
    await tap(tester, find.text('Dark'));
    expect(store.read('appearance'), 'dark');
    expect(
      Theme.of(tester.element(find.text('No tracker connected'))).brightness,
      Brightness.dark,
    );
    await tap(tester, find.text('Try demo mode'));
    expect(find.text('Demo mode'), findsOneWidget);
    await tap(tester, find.text('Exit demo mode'));
    expect(find.text('No tracker connected'), findsOneWidget);
    expect(store.read('mode'), 'child');
  });

  testWidgets('onboarding walks through location, zones and role selection', (
    tester,
  ) async {
    final store = _Store(mode: null);
    await _openApp(tester, store: store);

    expect(find.text('Know where they are.'), findsOneWidget);
    await tap(tester, find.text('Continue'));
    expect(find.text('Set a safe zone.'), findsOneWidget);
    await tap(tester, find.byTooltip('Back'));
    expect(find.text('Know where they are.'), findsOneWidget);
    await tap(tester, find.text('Continue'));
    await tap(tester, find.text('Continue'));
    expect(find.text('Who’s using this device?'), findsOneWidget);
    await tap(tester, find.text('Get started'));
    await tap(tester, find.text('Get started').last);
    expect(store.read('mode'), 'parent');
    expect(find.text('No tracker connected'), findsOneWidget);
    expect(find.text('Ayan'), findsNothing);
    expect(find.text('Family account'), findsOneWidget);
    await tap(tester, find.text('Try demo mode'));
    expect(store.read('demoMode'), 'true');
    expect(nav('Map'), findsOneWidget);
    expect(find.text('Demo mode'), findsOneWidget);
  });

  testWidgets('desktop map and sidebar fit the available width', (
    tester,
  ) async {
    await _openApp(tester, size: const Size(1280, 720));
    expect(find.text('Salvus'), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    expect(
      tester.getSize(find.byKey(const ValueKey('desktop-sidebar'))).width,
      248,
    );
    expect(
      tester.getSize(find.byKey(const ValueKey('dashboard-map'))).width,
      greaterThan(600),
    );
  });

  testWidgets('parent map shows a sample position, battery and map handoff', (
    tester,
  ) async {
    await _openApp(tester);
    expect(find.byType(NavigationDestination), findsNWidgets(4));
    expect(nav('Map'), findsOneWidget);
    expect(nav('Places'), findsOneWidget);
    expect(nav('Settings'), findsOneWidget);
    expect(find.text('Last known location'), findsOneWidget);
    expect(find.textContaining('±18 m'), findsOneWidget);
    expect(find.text('82%'), findsOneWidget);
    expect(find.text('Online · LTE'), findsOneWidget);
    final handle = find.byWidgetPredicate(
      (widget) =>
          widget is Semantics &&
          widget.properties.label == 'Expand or collapse tracker details',
    );
    final sheet = tester
        .widget<DraggableScrollableSheet>(find.byType(DraggableScrollableSheet))
        .controller!;
    final before = sheet.size;
    await tester.timedDrag(
      handle,
      const Offset(0, -380),
      const Duration(milliseconds: 450),
    );
    await tester.pumpAndSettle();
    expect(sheet.size, greaterThan(before));
    await tap(tester, find.text('Directions'));
    expect(find.text('Google Maps'), findsOneWidget);
    expect(find.text('2GIS'), findsOneWidget);
    expect(find.text('Apple Maps'), findsNothing);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tap(tester, nav('Settings'));
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Last known location'), findsOneWidget);
  });

  testWidgets('tracker-only pairing validates and waits for access review', (
    tester,
  ) async {
    final repo = MockTrackerRepository()..remove();
    await _openApp(tester, repo: repo);
    await tap(tester, find.text('Pair tracker'));
    await tap(tester, find.text('Tracker only'));
    await tap(tester, find.text('Continue'));
    expect(find.text('Check the pairing code.'), findsOneWidget);
    await enterPairingCode(tester);
    expect(find.text('Review access'), findsOneWidget);
    expect(repo.hasTracker, false);
    await tap(tester, find.text('Confirm pairing'));
    expect(repo.hasTracker, true);
    expect(find.text('Last known location'), findsOneWidget);
  });

  testWidgets('parent can also use the child-phone pairing flow', (
    tester,
  ) async {
    final repo = MockTrackerRepository()..remove();
    await _openApp(tester, repo: repo);
    await tap(tester, find.text('Pair tracker'));
    await tap(tester, find.text('With a child’s phone'));
    await enterPairingCode(tester);
    await tap(tester, find.text('Confirm pairing'));
    expect(repo.hasTracker, true);
    expect(find.text('Sample tracker paired'), findsOneWidget);
    await tap(tester, nav('Settings'));
    expect(find.text('Switch mode'), findsNothing);
  });

  testWidgets(
    'child connection hides the parent workspace and persists separately',
    (tester) async {
      final store = _Store(mode: 'child');
      final repo = MockTrackerRepository()..remove();
      await _openApp(tester, store: store, repo: repo);
      expect(find.byType(TrackerMap), findsNothing);
      expect(find.byType(NavigationBar), findsNothing);
      await tap(tester, find.text('Connect to a parent'));
      await enterPairingCode(tester);
      expect(find.textContaining('A connected parent can see'), findsOneWidget);
      await tap(tester, find.text('Confirm pairing'));
      expect(find.text('Sample connection active'), findsOneWidget);
      expect(store.read('childConnected'), 'true');
      expect(repo.hasTracker, false);

      await tester.pumpWidget(const SizedBox());
      await _openApp(tester, store: store, repo: repo);
      expect(find.text('Sample connection active'), findsOneWidget);
      await tap(tester, find.text('Disconnect'));
      await tap(tester, find.widgetWithText(FilledButton, 'Disconnect'));
      expect(store.read('childConnected'), 'false');
      expect(find.text('Switch mode'), findsNothing);
      expect(store.read('mode'), 'child');
      expect(find.byType(NavigationBar), findsNothing);
    },
  );

  testWidgets(
    'map-picked square saves, appears on parent map and can be removed',
    (tester) async {
      final store = _Store();
      await _openApp(tester, store: store);
      await tap(tester, nav('Places'));
      await tap(tester, find.widgetWithText(FilledButton, 'Set safe zone'));
      await tester.enterText(find.byType(TextField), 'School');
      await tap(tester, find.widgetWithText(OutlinedButton, 'Choose on map'));
      final map = find.byType(DemoMap).last;
      final selected = tester.getCenter(map) + const Offset(22, 20);
      await tester.tapAt(selected);
      await tester.pumpAndSettle();
      expect(find.byType(Slider), findsOneWidget);
      await tap(tester, find.text('Save zone'));

      final zone = SavedPlace.restore(store.read('places'), null).single.zone;
      expect(find.text('School'), findsOneWidget);
      expect(
        SavedPlace.restore(null, zone.encode()).single.zone,
        zoneMatcher(zone),
      );
      await tap(tester, find.widgetWithText(FilledButton, 'Set safe zone'));
      await tester.enterText(find.byType(TextField), 'Sports');
      await tap(tester, find.text('Use last position'));
      await tap(tester, find.text('Save zone'));
      expect(SavedPlace.restore(store.read('places'), null).length, 2);
      expect(
        zone.center.latitude,
        isNot(MapPoint.demo(MockTrackerRepository().location).latitude),
      );
      expect(zone.sideMeters, 400);
      await tap(tester, nav('Map'));
      expect(
        tester
            .widget<TrackerMap>(find.byType(TrackerMap))
            .additionalZones
            .length,
        1,
      );

      await tester.pumpWidget(const SizedBox());
      await _openApp(tester, store: store);
      expect(
        tester
            .widget<TrackerMap>(find.byType(TrackerMap))
            .additionalZones
            .length,
        1,
      );
      await tap(tester, nav('Places'));
      expect(find.text('School'), findsOneWidget);
      expect(find.text('Sports'), findsOneWidget);
      await tap(tester, find.byTooltip('Place actions').first);
      await tap(tester, find.text('Remove safe zone'));
      await tap(tester, find.widgetWithText(FilledButton, 'Remove safe zone'));
      expect(
        SavedPlace.restore(store.read('places'), null).single.name,
        'Sports',
      );
    },
  );

  test('zone geometry handles inside, edge, outside and missing accuracy samples', () {
    const sample = LocationSample(.52, .44, 18, Duration.zero);
    final point = MapPoint.demo(sample);
    final inside = SafeZone(center: point, sideMeters: 400);
    final edge = SafeZone(
      center: MapPoint(point.latitude + .0018, point.longitude),
      sideMeters: 400,
    );
    final outside = SafeZone(
      center: MapPoint(point.latitude + .004, point.longitude),
      sideMeters: 400,
    );
    expect(inside.positionOf(sample), ZonePosition.inside);
    expect(edge.positionOf(sample), ZonePosition.boundary);
    expect(outside.positionOf(sample), ZonePosition.outside);
    expect(inside.positionOf(null), ZonePosition.unknown);
    expect(inside.outline.length, 5);
    expect(SafeZone.decode('[0,0,99]'), isNull);
    expect(point.googleMapsUrl.queryParameters, {
      'api': '1',
      'query':
          '${point.latitude.toStringAsFixed(6)},${point.longitude.toStringAsFixed(6)}',
    });
  });

  test('mock snapshots classify stale positions and accept normalized pairing codes', () {
    final repo = MockTrackerRepository();
    expect(repo.location?.isStale, false);
    expect(repo.battery, 82);
    repo.select(TrackerStatus.stale);
    expect(repo.location?.isStale, true);
    expect(repo.location?.accuracy, 18);
    repo.select(TrackerStatus.lowBattery);
    expect(repo.battery, 18);
    repo.remove();
    expect(repo.location, isNull);
    expect(repo.pair('wrong'), false);
    expect(repo.hasTracker, false);
    expect(
      repo.pair(' ${MockTrackerRepository.pairingCode.toLowerCase()} '),
      true,
    );
    expect(repo.status, TrackerStatus.fresh);
    repo.dispose();
  });

  test(
    'simulation persists readings, route and alerts with their timestamps',
    () {
      final store = _Store();
      var time = DateTime(2026, 12, 5, 12);
      final repo = MockTrackerRepository(store: store, clock: () => time);
      final home = SafeZone(
        center: MapPoint.demo(repo.location),
        sideMeters: 100,
      );
      expect(home.positionOf(repo.location), ZonePosition.inside);
      time = time.add(const Duration(minutes: 1));
      repo.select(TrackerStatus.lowBattery);
      repo.advanceLocation();
      expect(home.positionOf(repo.location), ZonePosition.outside);
      final fix = repo.location!.observedAt;
      final contact = repo.lastContactAt;
      time = time.add(const Duration(minutes: 7));
      repo.select(TrackerStatus.offline);
      expect(repo.location!.observedAt, fix);
      expect(repo.lastContactAt, contact);
      expect(repo.battery, 18);
      expect(repo.location!.isStale, true);
      expect(repo.startSos(), SosDemoState.offline);
      expect(repo.events.first.at, time.toUtc());
      expect(repo.alert?.kind, TrackerEventKind.sosUnconfirmed);
      repo.dispose();

      final restored = MockTrackerRepository(store: store, clock: () => time);
      expect(restored.location!.observedAt, fix);
      expect(restored.events.map((event) => event.kind), [
        TrackerEventKind.sosUnconfirmed,
        TrackerEventKind.offline,
        TrackerEventKind.lowBattery,
      ]);
      expect(restored.visitsOn(time).map((visit) => visit.$1), [
        SampleStop.home,
        SampleStop.school,
      ]);
      restored.dismissAlert();
      restored.select(TrackerStatus.unavailable);
      expect(restored.location, isNull);
      expect(restored.lastContactAt, time.toUtc());
      expect(restored.visitsOn(time).length, 2);
      final reloaded = MockTrackerRepository(store: store, clock: () => time);
      expect(reloaded.alert, isNull);
      expect(reloaded.events.length, 3);
      reloaded.remove();
      expect(reloaded.visitsOn(time), isEmpty);
      expect(reloaded.events, isEmpty);
      restored.dispose();
      reloaded.dispose();
    },
  );

  testWidgets('preview route and SOS alert appear on map and in activity', (
    tester,
  ) async {
    final repo = MockTrackerRepository();
    addTearDown(repo.dispose);
    await _openApp(tester, repo: repo);
    await openTrackerTools(tester);
    await tap(tester, find.text('Simulate next stop'));
    expect(find.text('Sample stop: School'), findsOneWidget);
    final sending = repo.advanceSos(repo.startSos());
    expect(repo.advanceSos(sending), SosDemoState.acknowledged);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tap(tester, nav('Map'));
    expect(find.text('SOS test acknowledged'), findsOneWidget);
    await tap(tester, nav('Activity'));
    expect(find.text('School'), findsWidgets);
    expect(find.text('Daily timeline'), findsOneWidget);
    final outcome = find.text('SOS test acknowledged');
    expect(outcome, findsOneWidget);
    expect(
      tester.getTopLeft(outcome).dy,
      lessThan(tester.getTopLeft(find.text('Days visited by place')).dy),
    );
  });

  testWidgets('demo reset restores fictional defaults and keeps the role', (
    tester,
  ) async {
    final store = _Store();
    final repo = MockTrackerRepository(store: store);
    addTearDown(repo.dispose);
    repo.select(TrackerStatus.lowBattery);
    repo.advanceLocation();
    repo.changePreferences(network: false);
    await _openApp(tester, store: store, repo: repo);
    await tap(tester, nav('Settings'));
    await tester.scrollUntilVisible(find.text('Developer tools'), 320);
    await tap(tester, find.text('Developer tools'));
    await tap(tester, find.text('Reset demo'));
    await tap(tester, find.text('Cancel'));
    expect(repo.battery, 18);
    await tap(tester, find.text('Reset demo'));
    await tap(tester, find.widgetWithText(FilledButton, 'Reset demo'));
    expect(repo.status, TrackerStatus.fresh);
    expect(repo.stop, SampleStop.home);
    expect(repo.battery, 82);
    expect(repo.events, isEmpty);
    expect(repo.notifyNetwork, isTrue);
    expect(SavedPlace.restore(store.read('places'), null), hasLength(3));
    expect(store.read('mode'), 'parent');
    expect(store.read('language'), 'en');
  });

  test('loss of connectivity during SOS prevents acknowledgement', () {
    final repo = MockTrackerRepository();
    final sending = repo.advanceSos(repo.startSos());
    expect(sending, SosDemoState.sending);
    repo.select(TrackerStatus.offline);
    expect(repo.advanceSos(sending), SosDemoState.offline);
    expect(repo.sosAcknowledged, false);
    repo.dispose();
  });

  testWidgets(
    'tracker preview controls update connectivity and preserve SOS behavior',
    (tester) async {
      final repo = MockTrackerRepository();
      await _openApp(tester, repo: repo);
      await openTrackerTools(tester);
      expect(find.text(MockTrackerRepository.trackerId), findsOneWidget);
      await tap(tester, find.byType(DropdownButtonFormField<TrackerStatus>));
      await tap(tester, find.text('Offline').last);
      expect(repo.status, TrackerStatus.offline);
      await tap(tester, find.text('Test SOS'));
      await tap(tester, find.text('Start SOS test'));
      expect(find.text('SOS unconfirmed.'), findsOneWidget);
      expect(find.text('SOS test acknowledged'), findsNothing);
      await tap(tester, find.text('Close'));
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tap(tester, nav('Map'));
      expect(find.textContaining('±18 m'), findsOneWidget);
    },
  );

  testWidgets('connected SOS shows timed test feedback', (tester) async {
    await _openApp(tester);
    await openTrackerTools(tester);
    await tap(tester, find.text('Test SOS'));
    await tester.tap(find.text('Start SOS test'));
    await tester.pump();
    expect(find.text('Preparing'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 750));
    expect(find.text('Sending'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 750));
    await tester.pumpAndSettle();
    expect(find.text('SOS test acknowledged'), findsOneWidget);
    expect(
      find.text(
        'This is a simulation of the interface. No real message was sent.',
      ),
      findsOneWidget,
    );
  });

  testWidgets(
    'loading, empty, unavailable and error remain visible on the map',
    (tester) async {
      final repo = MockTrackerRepository();
      await _openApp(tester, repo: repo);
      for (final (state, label) in [
        (TrackerStatus.loading, 'Loading data'),
        (TrackerStatus.empty, 'No paired tracker'),
        (TrackerStatus.unavailable, 'Location unavailable'),
        (TrackerStatus.error, 'Couldn’t load data'),
      ]) {
        repo.select(state);
        await tester.pump();
        expect(find.text(label), findsWidgets);
      }
      await tap(
        tester,
        find.bySemanticsLabel('Expand or collapse tracker details'),
      );
      await tap(tester, find.text('Try again'));
      expect(find.textContaining('±18 m'), findsOneWidget);
    },
  );

  testWidgets('settings persist preferences and switch language', (
    tester,
  ) async {
    final store = _Store();
    await _openApp(tester, store: store);
    await tap(tester, nav('Settings'));
    await tap(tester, find.text('Low battery'));
    expect(MockTrackerRepository(store: store).notifyBattery, false);
    await tap(tester, find.byTooltip('App language'));
    await tap(tester, find.text('Русский'));
    expect(nav('Карта'), findsOneWidget);
    expect(store.read('language'), 'ru');
    await tap(tester, find.byTooltip('Язык интерфейса'));
    await tap(tester, find.text('Кыргызча'));
    expect(nav('Жөндөөлөр'), findsOneWidget);
    expect(store.read('language'), 'ky');
  });

  testWidgets(
    'map meets accessibility guidelines for targets, labels and contrast',
    (tester) async {
      final semantics = tester.ensureSemantics();
      try {
        await _openApp(tester);
        expect(find.byTooltip('Center on last location'), findsOneWidget);
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
      } finally {
        semantics.dispose();
      }
    },
  );

  testWidgets('compact large text preserves onboarding and parent layout', (
    tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await _openApp(
      tester,
      store: _Store(mode: null),
      size: const Size(320, 650),
    );
    for (var step = 0; step < 2; step++) {
      await tester.scrollUntilVisible(find.text('Continue'), 180);
      await tap(tester, find.text('Continue'));
    }
    await tester.scrollUntilVisible(find.text('Get started'), 180);
    await tap(tester, find.text('Get started'));
    await tap(tester, find.text('Get started').last);
    await tester.scrollUntilVisible(find.text('Try demo mode'), 180);
    await tap(tester, find.text('Try demo mode'));
    for (final label in ['Places', 'Activity', 'Settings', 'Map']) {
      await tap(tester, nav(label));
      expect(tester.takeException(), isNull);
    }
  });
}

Matcher zoneMatcher(SafeZone zone) => isA<SafeZone>().having(
  (restored) => restored.encode(),
  'stored square',
  zone.encode(),
);
