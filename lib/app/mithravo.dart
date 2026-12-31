import 'package:material_ui/material_ui.dart';

import '../core/theme/brand.dart';
import '../features/account/domain/account.dart';
import '../features/discovery/domain/search.dart';
import '../features/discovery/presentation/views/discovery.dart';
import '../features/location/domain/locality.dart';

class Mithravo extends StatelessWidget {
  const Mithravo({
    super.key,
    required this.search,
    required this.locator,
    this.account,
    this.local = false,
  });
  final OfferSearch search;
  final AreaLocator locator;

  /// Null when this build has no account service.
  final AccountGateway? account;
  final bool local;

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Mithravo',
    debugShowCheckedModeBanner: false,
    theme: Brand.light,
    home: Discovery(
      search: search,
      locator: locator,
      account: account,
      local: local,
    ),
  );
}
