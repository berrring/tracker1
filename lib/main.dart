import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app/app.dart';
import 'data/account_repository.dart';
import 'data/demo_store.dart';
import 'data/family_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final url = const String.fromEnvironment('SUPABASE_URL').trim();
  final key = const String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY').trim();
  final uri = Uri.tryParse(url);
  final configured =
      uri != null &&
      uri.host.isNotEmpty &&
      uri.userInfo.isEmpty &&
      !uri.hasQuery &&
      !uri.hasFragment &&
      (uri.scheme == 'https' ||
          (uri.scheme == 'http' &&
              const {'localhost', '127.0.0.1'}.contains(uri.host))) &&
      isSupabaseClientKey(key);
  runApp(
    SafeTrackApp(
      store: await openDemoStore(),
      interactiveMaps: true,
      connectAccounts: configured
          ? () async {
              final supabase = await Supabase.initialize(
                url: url,
                publishableKey: key,
                debug: false,
              );
              return (
                accounts: SupabaseAccountRepository(supabase.client),
                families: SupabaseFamilyRepository(supabase.client),
              );
            }
          : null,
    ),
  );
}

bool isSupabaseClientKey(String key) {
  if (RegExp(r'^sb_publishable_[A-Za-z0-9_-]+$').hasMatch(key)) return true;
  // Supabase still supports legacy anonymous JWT keys.
  final parts = key.split('.');
  if (parts.length != 3) return false;
  try {
    final claims = jsonDecode(
      utf8.decode(base64Url.decode(base64Url.normalize(parts[1]))),
    );
    return claims is Map && claims['role'] == 'anon';
  } on FormatException {
    return false;
  }
}
