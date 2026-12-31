import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/brand.dart';
import '../../../../core/widgets/controls.dart';
import '../../../location/domain/locality.dart';
import '../../domain/search.dart';

class ComparePage extends StatefulWidget {
  const ComparePage(this.items, {super.key});
  final List<Offer> items;
  @override
  State<ComparePage> createState() => _ComparePageState();
}

class _ComparePageState extends State<ComparePage> {
  late final selected = widget.items.take(3).toSet();
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Compare sessions')),
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(Space.edge),
        children: [
          const Text(
            'Choose up to three photographers. Prices include travel.',
          ),
          Wrap(
            spacing: Space.sm,
            children: [
              for (final o in widget.items)
                FilterChip(
                  label: Text(o.name),
                  selected: selected.contains(o),
                  onSelected: !selected.contains(o) && selected.length == 3
                      ? null
                      : (active) => setState(() {
                          if (active) {
                            selected.add(o);
                          } else {
                            selected.remove(o);
                          }
                        }),
                ),
            ],
          ),
          const SizedBox(height: Space.lg),
          if (selected.isNotEmpty)
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Table(
                defaultColumnWidth: FixedColumnWidth(
                  math.max(158, MediaQuery.textScalerOf(context).scale(156)),
                ),
                border: const TableBorder(
                  horizontalInside: BorderSide(color: Brand.rule),
                ),
                children: [
                  TableRow(
                    children: [
                      for (final o in selected)
                        TextButton(
                          onPressed: () => Navigator.pop(context, o),
                          child: Text(o.name),
                        ),
                    ],
                  ),
                  for (final label in [
                    'Total',
                    'Session',
                    'Distance',
                    'Next opening',
                    'Included',
                    'Excluded',
                    'Delivery',
                  ])
                    TableRow(
                      children: [
                        for (final o in selected)
                          Padding(
                            padding: const EdgeInsets.all(Space.sm),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  label,
                                  style: Theme.of(context).textTheme.bodyMedium,
                                ),
                                Text(switch (label) {
                                  'Total' => price(o.totalPaise),
                                  'Session' =>
                                    '${photography.styles[o.style] ?? o.style} · ${o.durationMinutes} min',
                                  'Distance' =>
                                    '${(o.distanceM / 1000).toStringAsFixed(1)} km',
                                  'Next opening' =>
                                    '${sessionDay(o.nextStart)}\n${sessionTime(o.nextStart)} IST',
                                  'Included' => o.inclusions,
                                  'Excluded' => o.exclusions,
                                  _ => 'Within ${o.deliveryDays} days',
                                }, style: Theme.of(context).textTheme.bodyLarge),
                              ],
                            ),
                          ),
                      ],
                    ),
                ],
              ),
            ),
          const SizedBox(height: Space.lg),
          if (selected.isNotEmpty)
            const Text(
              'Tap a name to see current openings. Swipe across to see more columns.',
            ),
        ],
      ),
    ),
  );
}

class AreaMap extends StatelessWidget {
  const AreaMap(this.criteria, this.items, {super.key});
  final Criteria criteria;
  final List<Offer> items;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Search area')),
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(Space.edge),
        children: [
          Text(
            'Within ${criteria.radiusKm} km of ${criteria.area.label}',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: Space.md),
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 320),
            child: AspectRatio(
              aspectRatio: 1,
              child: ColoredBox(
                color: Brand.wash,
                child: LayoutBuilder(
                  builder: (context, box) {
                    final centre = criteria.area;
                    final scale =
                        math.min(box.maxWidth, box.maxHeight) *
                        .40 /
                        criteria.radiusKm;
                    return Stack(
                      alignment: Alignment.center,
                      children: [
                        for (final radius in [
                          criteria.radiusKm,
                          ...items.map((o) => o.distanceM / 1000).toSet(),
                        ])
                          Container(
                            width: radius * scale * 2,
                            height: radius * scale * 2,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: radius == criteria.radiusKm
                                    ? Brand.teal
                                    : Brand.teal.withValues(alpha: .35),
                              ),
                            ),
                          ),
                        const Positioned(
                          top: Space.sm,
                          right: Space.sm,
                          child: Text('↑ N'),
                        ),
                        for (final area in Locality.values)
                          if (area == centre ||
                              (criteria.radiusKm >= 5 &&
                                  criteria.radiusKm <= 9))
                            Transform.translate(
                              offset: Offset(
                                (area.longitude - centre.longitude) *
                                    106 *
                                    scale,
                                (centre.latitude - area.latitude) * 111 * scale,
                              ),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.location_on,
                                    color: area == centre
                                        ? Brand.teal
                                        : Brand.brick,
                                  ),
                                  Text(
                                    area.label,
                                    style: Theme.of(context)
                                        .textTheme
                                        .labelLarge,
                                  ),
                                ],
                              ),
                            ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
          const SizedBox(height: Space.md),
          const Text(
            'Rings show approximate distances from the area centre. Photographers’ exact locations are private.',
          ),
          for (final o in items)
            FormRow(
              label:
                  '${(o.distanceM / 1000).toStringAsFixed(1)} km · ${price(o.totalPaise)}',
              value: o.name,
              icon: Icons.trip_origin,
              onTap: () => Navigator.pop(context, o),
            ),
        ],
      ),
    ),
  );
}
