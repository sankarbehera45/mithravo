import 'package:material_ui/material_ui.dart';

import '../core/widgets/motion.dart';

/// The two places a person can always return to.
class Home extends StatefulWidget {
  const Home({super.key, required this.explore, required this.account});
  final Widget explore;
  final Widget account;

  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  var _index = 0;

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
          selectedIndex: _index,
          onDestinationSelected: (index) {
            FocusManager.instance.primaryFocus?.unfocus();
            setState(() => _index = index);
          },
          destinations: const [
            NavigationDestination(icon: Icon(Icons.search), label: 'Explore'),
            NavigationDestination(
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
