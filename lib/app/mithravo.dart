import 'package:material_ui/material_ui.dart';

import '../core/theme/brand.dart';
import '../features/account/domain/account.dart';
import '../features/account/presentation/views/account_page.dart';
import '../features/discovery/domain/search.dart';
import '../features/discovery/presentation/views/discovery.dart';
import '../features/location/domain/locality.dart';
import '../features/provider/domain/application.dart';
import 'home.dart';
import '../features/marketplace/domain/market.dart';
import '../features/marketplace/presentation/services.dart';

class Mithravo extends StatelessWidget {
  const Mithravo({
    super.key,
    required this.search,
    required this.locator,
    this.account,
    this.applications,
    this.photos,
    this.market,
    this.operations,
    this.local = false,
  });

  final OfferSearch search;
  final AreaLocator locator;

  /// Null when this build has no account service.
  final AccountGateway? account;

  /// Null when this build cannot take photographer sign-ups.
  final ApplicationGateway? applications;
  final bool local;
  final Market? market, operations, photos;

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Mithravo',
    initialRoute: '/',
    debugShowCheckedModeBanner: false,
    theme: Brand.light,
    builder: (context, child) => account == null || market == null
        ? child!
        : Services(
            account: account!,
            market: market!,
            photos: photos,
            applications: applications,
            operations: operations,
            search: search,
            local: local,
            child: child!,
          ),
    home: switch (account) {
      null => _explore,
      final account => Home(
        explore: _explore,
        account: AccountPage(account, applications: applications, local: local),
      ),
    },
  );

  Widget get _explore =>
      Discovery(search: search, locator: locator, local: local);
}
