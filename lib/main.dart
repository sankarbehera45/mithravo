import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'app/firebase.dart';
import 'features/marketplace/data/firebase_market.dart';
import 'app/mithravo.dart';
import 'features/discovery/data/firebase_search.dart';
import 'features/provider/data/firebase_applications.dart';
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
      const port = int.fromEnvironment('FUNCTIONS_PORT', defaultValue: 5001);
      return Uri.http('$host:$port', '/demo-mithravo/asia-south1/$function');
    }
    final remote = Uri.tryParse(configured);
    return remote != null && remote.isScheme('https') && remote.host.isNotEmpty
        ? remote
        : null;
  }

  final account = await connectAccounts(local: local, host: host);
  final applicationUri = endpoint(
    'providerApplication',
    const String.fromEnvironment('APPLICATION_URL'),
  );
  FirebaseMarket? service(String name, String configured) {
    final uri = endpoint(name, configured);
    return account == null || uri == null
        ? null
        : FirebaseMarket(uri, account.idToken);
  }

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
      photos: service(
        'portfolioPhoto',
        const String.fromEnvironment('PHOTO_URL'),
      ),
      market: service(
        'marketplace',
        const String.fromEnvironment('MARKET_URL'),
      ),
      operations: service(
        'operations',
        const String.fromEnvironment('OPERATIONS_URL'),
      ),
      applications: account == null || applicationUri == null
          ? null
          : FirebaseApplications(applicationUri, account.idToken),
      local: local,
    ),
  );
}
