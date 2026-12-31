import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'app/mithravo.dart';
import 'features/discovery/data/firebase_search.dart';
import 'features/location/data/foreground_locator.dart';

void main() {
  const local =
      kDebugMode && bool.fromEnvironment('EMULATORS', defaultValue: true);
  const configured = String.fromEnvironment('SEARCH_URL');
  final host = defaultTargetPlatform == TargetPlatform.android
      ? '10.0.2.2'
      : '127.0.0.1';
  final remote = Uri.tryParse(configured);
  final endpoint = local
      ? Uri.http('$host:5001', '/demo-mithravo/asia-south1/searchOffers')
      : remote != null && remote.isScheme('https') && remote.host.isNotEmpty
      ? remote
      : null;
  runApp(
    Mithravo(
      search: FirebaseSearch(endpoint),
      locator: const ForegroundLocator(),
      local: local,
    ),
  );
}
