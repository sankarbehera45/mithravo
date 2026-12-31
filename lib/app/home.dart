import 'package:material_ui/material_ui.dart';

import '../core/widgets/motion.dart';

import '../features/marketplace/presentation/services.dart';
import '../features/marketplace/presentation/dashboard.dart';
import '../features/marketplace/presentation/profile.dart';

class Home extends StatefulWidget {
  const Home({super.key, required this.explore, required this.account});
  final Widget explore;
  final Widget account;

  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final route = WidgetsBinding.instance.platformDispatcher.defaultRouteName;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && route.startsWith('mithravo://profile/')) {
        _link(Uri.tryParse(route));
      }
    });
  }

  void _link(Uri? uri) {
    if (Services.maybe(context) != null) followProfile(context, uri);
  }

  @override
  Future<bool> didPushRouteInformation(
    RouteInformation routeInformation,
  ) async {
    if (routeInformation.uri.scheme != 'mithravo') return false;
    _link(routeInformation.uri);
    return true;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  var _index = 0;
  Future<void> _bookings(Services api) async {
    if (api.account.current == null && !await api.verify(context)) return;
    if (mounted) await openPage(context, const Dashboard());
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: _index == 0,
    onPopInvokedWithResult: (popped, _) {
      if (!popped) setState(() => _index = 0);
    },
    child: Scaffold(
      body: IndexedStack(
        index: _index,
        children: [
          for (final (i, page) in [widget.explore, widget.account].indexed)
            AnimatedSlide(
              duration: motion(context),
              curve: Curves.easeOutCubic,
              offset: _index == i
                  ? Offset.zero
                  : Offset(i == 0 ? -.05 : .05, 0),
              child: TickerMode(enabled: _index == i, child: page),
            ),
        ],
      ),
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(
            top: BorderSide(color: Theme.of(context).dividerTheme.color!),
          ),
        ),
        child: NavigationBar(
          selectedIndex: _index == 1 && Services.maybe(context) != null
              ? 2
              : _index,
          onDestinationSelected: (index) {
            FocusManager.instance.primaryFocus?.unfocus();
            final api = Services.maybe(context);
            if (api != null && index == 1) {
              _bookings(api);
              return;
            }
            setState(() => _index = index == 0 ? 0 : 1);
          },
          destinations: [
            const NavigationDestination(
              icon: Icon(Icons.search),
              label: 'Explore',
            ),
            if (Services.maybe(context) != null)
              const NavigationDestination(
                icon: Icon(Icons.event_note),
                label: 'Bookings',
              ),
            const NavigationDestination(
              icon: Icon(Icons.person_outline),
              selectedIcon: Icon(Icons.person),
              label: 'Account',
            ),
          ],
        ),
      ),
    ),
  );
}
