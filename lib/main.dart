import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'app/firebase.dart';
import 'app/mithravo.dart';
import 'features/discovery/data/firebase_search.dart';
import 'features/location/data/foreground_locator.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  const local =
      kDebugMode && bool.fromEnvironment('EMULATORS', defaultValue: true);
  final host = defaultTargetPlatform == TargetPlatform.android
      ? '10.0.2.2'
      : '127.0.0.1';
  Uri? endpoint(String function, String configured) {
    if (local) {
      return Uri.http('$host:5001', '/demo-mithravo/asia-south1/$function');
    }
    final remote = Uri.tryParse(configured);
    return remote != null && remote.isScheme('https') && remote.host.isNotEmpty
        ? remote
        : null;
  }

  final account = await connectAccounts(local: local, host: host);
  runApp(
    Mithravo(
      search: FirebaseSearch(
        endpoint('searchOffers', const String.fromEnvironment('SEARCH_URL')),
        detailsEndpoint: endpoint(
          'offerDetails',
          const String.fromEnvironment('DETAILS_URL'),
        ),
      ),
      locator: const ForegroundLocator(),
      account: account,
      local: local,
    ),
  );
}
