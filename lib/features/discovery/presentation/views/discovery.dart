import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/brand.dart';
import '../../../../core/widgets/controls.dart';
import '../../../../core/widgets/motion.dart';
import '../../../location/domain/locality.dart';
import '../../../location/presentation/location_editor.dart';
import '../../domain/search.dart';
import 'filters.dart';
import 'quick_filters.dart';
import 'results.dart';
import 'skyline.dart';

class Discovery extends StatefulWidget {
  const Discovery({
    super.key,
    required this.search,
    required this.locator,
    required this.local,
  });
  final OfferSearch search;
  final AreaLocator locator;
  final bool local;

  @override
  State<Discovery> createState() => _DiscoveryState();
}

class _DiscoveryState extends State<Discovery> {
  Locality _area = Locality.gachibowli;
  int _radius = 5;
  int? _budget;
  DateTime? _date;
  String? _style;

  Future<void> _pickArea() async {
    final area = await editor<Locality>(
      context,
      'Where in Hyderabad?',
      LocationEditor(widget.locator),
    );
    if (mounted && area != null) setState(() => _area = area);
  }

  Future<void> _pickDate() async {
    final now = indiaTime(DateTime.now());
    final first = DateTime(now.year, now.month, now.day + 1);
    final date = await showDatePicker(
      context: context,
      firstDate: first,
      currentDate: DateTime(now.year, now.month, now.day),
      initialDate: _date == null || _date!.isBefore(first) ? first : _date,
      lastDate: DateTime(first.year + 1, first.month, first.day),
      helpText: 'Session date in India · 24 hours ahead',
    );
    if (mounted && date != null) setState(() => _date = date);
  }

  Future<void> _pickRadius() async {
    final km = await editor<int>(
      context,
      'Search radius',
      RadiusEditor(_radius),
    );
    if (mounted && km != null) setState(() => _radius = km);
  }

  Future<void> _pickBudget() async {
    final amount = await editor<int>(context, 'Budget', BudgetEditor(_budget));
    if (mounted && amount != null) {
      setState(() => _budget = amount == 0 ? null : amount);
    }
  }

  void _reset() => setState(() {
    _radius = 5;
    _date = null;
    _budget = null;
    _style = null;
  });

  Future<void> _submit() async {
    final criteria = Criteria(
      area: _area,
      radiusKm: _radius,
      date: _date,
      budgetPaise: _budget,
      style: _style,
    );
    final result = await Navigator.of(context).push<SearchExit>(
      MaterialPageRoute(
        builder: (_) => Results(
          criteria: criteria,
          search: widget.search,
          local: widget.local,
        ),
      ),
    );
    if (mounted && result == SearchExit.reset) _reset();
  }

  @override
  Widget build(BuildContext context) {
    final type = Theme.of(context).textTheme;
    final pin =
        MediaQuery.sizeOf(context).height >= 560 &&
        MediaQuery.textScalerOf(context).scale(16) <= 21;
    final action = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        PrimaryAction(
          'Find photographers',
          icon: Icons.search,
          onPressed: _submit,
        ),
        const SizedBox(height: Space.sm),
        const Text(
          'Travel included. Pay the photographer directly.',
          textAlign: TextAlign.center,
        ),
      ],
    );
    return Scaffold(
      bottomNavigationBar: pin
          ? SafeArea(
              top: false,
              child: Align(
                heightFactor: 1,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: Space.column),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: Space.edge,
                      vertical: Space.sm,
                    ),
                    child: action,
                  ),
                ),
              ),
            )
          : null,
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: Column(
            children: [
              const _Masthead(),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: Space.column),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    Space.edge,
                    Space.sm,
                    Space.edge,
                    Space.sm,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      FormRow(
                        label: 'Where in Hyderabad?',
                        value: _area.label,
                        icon: Icons.location_on_outlined,
                        onTap: _pickArea,
                      ),
                      const Divider(),
                      Row(
                        children: [
                          Expanded(
                            child: FormRow(
                              label: 'Session date',
                              icon: Icons.calendar_today_outlined,
                              value: _date == null
                                  ? 'Any date'
                                  : DateFormat(
                                      'EEE, d MMM y',
                                      'en_US',
                                    ).format(_date!),
                              onTap: _pickDate,
                            ),
                          ),
                          if (_date != null)
                            IconButton(
                              onPressed: () => setState(() => _date = null),
                              tooltip: 'Clear date',
                              icon: const Icon(Icons.close),
                            ),
                        ],
                      ),
                      QuickDates(
                        today: indiaTime(DateTime.now()),
                        selected: _date,
                        onChanged: (day) => setState(() => _date = day),
                      ),
                      const SizedBox(height: Space.md),
                      const Divider(),
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final radius = FormRow(
                            label: 'Radius',
                            value: '$_radius km',
                            icon: Icons.radar,
                            onTap: _pickRadius,
                          );
                          final budget = FormRow(
                            label: 'Budget',
                            value: _budget == null
                                ? 'No limit'
                                : price(_budget!),
                            icon: Icons.currency_rupee,
                            onTap: _pickBudget,
                          );
                          if (constraints.maxWidth < 338 ||
                              (_budget ?? 0) >= 10000000 ||
                              MediaQuery.textScalerOf(context).scale(16) > 18) {
                            return Column(
                              children: [radius, const Divider(), budget],
                            );
                          }
                          return Row(
                            children: [
                              Expanded(child: radius),
                              const SizedBox(width: Space.lg),
                              Expanded(child: budget),
                            ],
                          );
                        },
                      ),
                      const Divider(),
                      ConstrainedBox(
                        constraints: const BoxConstraints(
                          minHeight: Space.target,
                        ),
                        child: Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          runAlignment: WrapAlignment.center,
                          children: [
                            Text('Portrait style', style: type.titleMedium),
                            if (_date != null ||
                                _budget != null ||
                                _radius != 5 ||
                                _style != null)
                              TextButton(
                                onPressed: _reset,
                                child: const Text('Reset filters'),
                              ),
                          ],
                        ),
                      ),
                      StylePicker(
                        selected: _style,
                        onChanged: (style) => setState(() => _style = style),
                      ),
                      if (!pin) ...[const SizedBox(height: Space.lg), action],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Masthead extends StatelessWidget {
  const _Masthead();

  @override
  Widget build(BuildContext context) {
    final type = Theme.of(context).textTheme;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: ColoredBox(
        color: Brand.deep,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: Space.column),
            child: SafeArea(
              bottom: false,
              child: Stack(
                alignment: Alignment.bottomCenter,
                children: [
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    height: 106,
                    child: RepaintBoundary(
                      child: TweenAnimationBuilder<double>(
                        tween: Tween(
                          begin: MediaQuery.disableAnimationsOf(context)
                              ? 1.0
                              : 0.0,
                          end: 1.0,
                        ),
                        duration: motion(
                          context,
                          const Duration(milliseconds: 850),
                        ),
                        curve: Curves.easeOutCubic,
                        builder: (_, progress, _) =>
                            CustomPaint(painter: LakeBridge(progress)),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: Space.edge),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const CustomPaint(
                              size: Size.square(28),
                              painter: Monogram(),
                            ),
                            const SizedBox(width: Space.sm),
                            Expanded(
                              child: Text(
                                'Mithravo',
                                style: type.titleLarge?.copyWith(
                                  color: Colors.white,
                                ),
                              ),
                            ),
                            IconButton(
                              tooltip: 'How it works',
                              color: Colors.white,
                              onPressed: () => editor<void>(
                                context,
                                'How it works',
                                const Text(
                                  'The Hyderabad pilot covers Gachibowli and Madhapur. '
                                  'Choose an area, even if you’re visiting later.\n\n'
                                  'Look for daytime portraits in public places for adults. '
                                  'Sessions need at least 24 hours’ notice. Times are in India.\n\n'
                                  'Prices include travel. A request only becomes a booking when '
                                  'the photographer accepts. Booking isn’t open in this build.',
                                ),
                              ),
                              icon: const Icon(Icons.help_outline),
                            ),
                          ],
                        ),
                        const SizedBox(height: Space.sm),
                        Semantics(
                          header: true,
                          child: Text(
                            'Portraits in\nHyderabad',
                            style: type.headlineLarge?.copyWith(
                              color: Brand.paper,
                            ),
                          ),
                        ),
                        SizedBox(
                          height:
                              MediaQuery.textScalerOf(context).scale(16) > 18 ||
                                  MediaQuery.sizeOf(context).width < 350
                              ? 106
                              : 76,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
