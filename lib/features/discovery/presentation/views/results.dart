import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/brand.dart';
import '../../../../core/widgets/controls.dart';
import '../../../../core/widgets/feedback.dart';
import '../../../../core/widgets/motion.dart';
import '../../domain/search.dart';
import '../view_models/results_view_model.dart';
import 'details.dart';

enum SearchExit { reset }

class Results extends StatefulWidget {
  const Results({
    super.key,
    required this.criteria,
    required this.search,
    required this.local,
  });
  final Criteria criteria;
  final OfferSearch search;
  final bool local;

  @override
  State<Results> createState() => _ResultsState();
}

class _ResultsState extends State<Results> {
  late final _model = ResultsViewModel(widget.search, widget.criteria);

  @override
  void initState() {
    super.initState();
    _model.load();
  }

  @override
  void dispose() {
    _model.dispose();
    super.dispose();
  }

  Future<void> _open(Offer offer) async {
    final exit = await Navigator.of(context).push<DetailsExit>(
      MaterialPageRoute(
        builder: (_) => Details(
          offer: offer,
          criteria: widget.criteria,
          search: widget.search,
          local: widget.local,
        ),
      ),
    );
    if (mounted && exit == DetailsExit.withdrawn) {
      _model.remove(offer);
    }
  }

  Widget _footer() {
    if (_model.loading) {
      return const LoadingRows(label: 'Checking availability');
    }
    if (_model.issue case final issue?) {
      final edit =
          issue == SearchIssue.input || issue == SearchIssue.configuration;
      return Notice(
        error: true,
        title: switch (issue) {
          SearchIssue.input => 'Check your search',
          SearchIssue.configuration => 'The pilot isn’t open yet',
          _ => 'We couldn’t check availability',
        },
        detail: switch (issue) {
          SearchIssue.input => 'Change your filters and try again.',
          SearchIssue.configuration =>
            'Live listings are unavailable in this build.',
          SearchIssue.connection =>
            'Check your connection. We’ve kept your filters.',
          SearchIssue.unavailable || SearchIssue.withdrawn =>
            'Please try again in a moment. Your filters are saved here.',
        },
        action: edit ? 'Back to search' : 'Try again',
        onTap: edit ? () => Navigator.pop(context) : _model.load,
      );
    }
    if (_model.hasMore) {
      return TextButton(
        onPressed: _model.load,
        child: Text(
          _model.items.isEmpty
              ? 'Keep looking for matches'
              : 'Show more sessions',
        ),
      );
    }
    if (_model.items.isEmpty) {
      return Notice(
        title: 'No matching sessions',
        detail: 'Try a wider radius, another area or a different date.',
        action: 'Reset filters',
        onTap: () => Navigator.pop(context, SearchExit.reset),
      );
    }
    return const SizedBox.shrink();
  }

  @override
  Widget build(BuildContext context) {
    final filters = widget.criteria;
    return Scaffold(
      appBar: AppBar(title: const Text('Portrait sessions')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: Space.column),
            child: ListenableBuilder(
              listenable: _model,
              builder: (context, _) => ListView.builder(
                padding: const EdgeInsets.all(Space.edge),
                itemCount: _model.items.length + 2,
                itemBuilder: (context, index) {
                  if (index == 0) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (widget.local)
                          const Text(
                            'Local test data · Fictional listings',
                            style: TextStyle(
                              color: Brand.warning,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        const SizedBox(height: Space.sm),
                        Text(
                          '${filters.area.label} · ${filters.radiusKm} km',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        Text(
                          [
                            if (filters.date case final date?)
                              DateFormat('d MMM y', 'en_US').format(date),
                            if (filters.budgetPaise case final budget?)
                              'Up to ${price(budget)}',
                            if (filters.style case final style?)
                              filters.service.styles[style]!,
                            'Nearest first',
                          ].join(' · '),
                        ),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: TextButton.icon(
                            onPressed: () => Navigator.pop(context),
                            icon: const Icon(Icons.tune),
                            label: const Text('Edit search'),
                          ),
                        ),
                        const Divider(),
                      ],
                    );
                  }
                  if (index > _model.items.length) {
                    return Padding(
                      padding: const EdgeInsets.only(top: Space.edge),
                      child: Smooth(
                        child: KeyedSubtree(
                          key: ValueKey((_model.loading, _model.issue)),
                          child: _footer(),
                        ),
                      ),
                    );
                  }
                  final item = _model.items[index - 1];
                  return Column(
                    children: [
                      _Package(
                        item,
                        filters.service.styles[item.style] ?? item.style,
                        onTap: () => _open(item),
                      ),
                      const Divider(),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Package extends StatelessWidget {
  const _Package(this.offer, this.style, {required this.onTap});
  final Offer offer;
  final String style;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final type = Theme.of(context).textTheme;
    return Semantics(
      button: true,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: Space.edge),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Avatar(offer.name),
              const SizedBox(width: Space.lg),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: double.infinity,
                      child: Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        spacing: Space.md,
                        children: [
                          Text(offer.name, style: type.titleMedium),
                          Text(
                            price(offer.totalPaise),
                            style: type.titleMedium?.copyWith(
                              color: Brand.teal,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      '$style · ${offer.durationMinutes} min · '
                      '${(offer.distanceM / 1000).toStringAsFixed(1)} km away',
                    ),
                    const SizedBox(height: Space.sm),
                    Text(offer.inclusions, style: type.bodyLarge),
                    const SizedBox(height: Space.sm),
                    Text(
                      'Next: ${sessionDay(offer.nextStart)}, '
                      '${sessionTime(offer.nextStart)} IST',
                      style: type.bodyMedium?.copyWith(
                        color: Brand.ink,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: Space.md),
                    Text(
                      'See ${offer.name}’s times',
                      style: type.labelLarge?.copyWith(
                        color: Brand.teal,
                        fontSize: 15,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
