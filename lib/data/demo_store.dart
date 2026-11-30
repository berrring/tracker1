import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'demo_store_stub.dart'
    if (dart.library.js_interop) 'demo_store_web.dart'
    as platform;

abstract interface class DemoStore {
  String? read(String key);
  void write(String key, String value);
}

DemoStore browserDemoStore() => platform.createDemoStore();

Future<DemoStore> openDemoStore() async {
  if (!kIsWeb) {
    try {
      return _PreferencesStore(await SharedPreferences.getInstance());
    } catch (_) {
      // The current session can still run without platform storage.
    }
  }
  return browserDemoStore();
}

class _PreferencesStore implements DemoStore {
  const _PreferencesStore(this.preferences);
  final SharedPreferences preferences;

  @override
  String? read(String key) => preferences.getString('safetrack.demo.v1.$key');

  @override
  void write(String key, String value) {
    unawaited(_write(key, value));
  }

  Future<void> _write(String key, String value) async {
    try {
      await preferences.setString('safetrack.demo.v1.$key', value);
    } catch (_) {
      // An unavailable platform store leaves the in-memory state usable.
    }
  }
}
