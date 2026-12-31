import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../core/theme/brand.dart';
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

  var _working = false;
  var _tab = _Tab.explore;

  void _switch(bool working) {
    if (working == _working) return;
    HapticFeedback.selectionClick();
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _working = working;
      // Account belongs to both sides, so it stays open.
      if (_tab != _Tab.account) _tab = working ? _Tab.jobs : _Tab.explore;
    });
  }

  Widget _page(_Tab tab, Services? api) {
    if (tab == _Tab.explore) return widget.explore;
    if (tab == _Tab.account) return widget.account;
    // Built when opened, so these always start with the current state.
    if (api == null || tab != _tab) return const SizedBox.shrink();
    if (api.account.current == null) {
      return SignedOutBookings(
        working: _working,
        onSignIn: () => setState(() => _tab = _Tab.account),
      );
    }
    return switch (tab) {
      _Tab.jobs => const Dashboard(working: true),
      _Tab.availability => const SchedulePage(),
      _Tab.earnings => const EarningsPage(),
      _ => const Dashboard(),
    };
  }

  @override
  Widget build(BuildContext context) {
    final api = Services.maybe(context);
    final tabs = [
      if (_working) ...[
        _Tab.jobs,
        _Tab.availability,
        _Tab.earnings,
      ] else ...[
        _Tab.explore,
        if (api != null) _Tab.bookings,
      ],
      _Tab.account,
    ];
    final pages = IndexedStack(
      index: _tab.index,
      children: [
        for (final tab in _Tab.values)
          AnimatedSlide(
            duration: motion(context),
            curve: Curves.easeOutCubic,
            offset: _tab == tab
                ? Offset.zero
                : Offset(tab.index < _tab.index ? -.05 : .05, 0),
            child: TickerMode(enabled: _tab == tab, child: _page(tab, api)),
          ),
      ],
    );
    return PopScope(
      canPop: _tab == tabs.first,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) setState(() => _tab = tabs.first);
      },
      child: Scaffold(
        body: api == null
            ? pages
            : Column(
                children: [
                  _ModeSwitch(working: _working, onChanged: _switch),
                  Expanded(
                    child: MediaQuery.removePadding(
                      context: context,
                      removeTop: true,
                      child: pages,
                    ),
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
            selectedIndex: tabs.indexOf(_tab),
            onDestinationSelected: (index) {
              FocusManager.instance.primaryFocus?.unfocus();
              setState(() => _tab = tabs[index]);
            },
            destinations: [
              for (final tab in tabs)
                NavigationDestination(
                  icon: Icon(tab.icon),
                  selectedIcon: Icon(tab.selected),
                  label: tab.label,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

enum _Tab {
  explore('Explore', Icons.search, Icons.search),
  bookings('Bookings', Icons.event_note_outlined, Icons.event_note),
  jobs('Jobs', Icons.photo_camera_outlined, Icons.photo_camera),
  availability(
    'Availability',
    Icons.event_available_outlined,
    Icons.event_available,
  ),
  earnings('Earnings', Icons.payments_outlined, Icons.payments),
  account('Account', Icons.person_outline, Icons.person);

  const _Tab(this.label, this.icon, this.selected);
  final String label;
  final IconData icon, selected;
}

/// Swaps the whole app between booking a session and offering one.
class _ModeSwitch extends StatelessWidget {
  const _ModeSwitch({required this.working, required this.onChanged});
  final bool working;
  final ValueChanged<bool> onChanged;

  Widget _side(BuildContext context, String label, bool value) {
    final selected = working == value;
    return Expanded(
      child: Semantics(
        button: true,
        selected: selected,
        inMutuallyExclusiveGroup: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => onChanged(value),
          child: AnimatedContainer(
            duration: motion(context),
            curve: Curves.easeOutCubic,
            constraints: const BoxConstraints(minHeight: 40),
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(
              horizontal: Space.sm,
              vertical: Space.xs,
            ),
            decoration: BoxDecoration(
              color: selected ? Brand.paper : Brand.paper.withValues(alpha: 0),
              borderRadius: BorderRadius.circular(Space.edge),
            ),
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w700,
                color: selected ? Brand.deep : Brand.paper,
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: SystemUiOverlayStyle.light,
    child: ColoredBox(
      color: Brand.deep,
      child: SafeArea(
        bottom: false,
        child: Center(
          heightFactor: 1,
          child: Container(
            constraints: const BoxConstraints(maxWidth: 420),
            margin: const EdgeInsets.fromLTRB(
              Space.edge,
              Space.sm,
              Space.edge,
              Space.md,
            ),
            padding: const EdgeInsets.all(Space.xs),
            decoration: BoxDecoration(
              color: Brand.paper.withValues(alpha: .16),
              borderRadius: BorderRadius.circular(Space.xl),
            ),
            child: Row(
              children: [
                _side(context, 'Book a session', false),
                _side(context, 'Offer services', true),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
