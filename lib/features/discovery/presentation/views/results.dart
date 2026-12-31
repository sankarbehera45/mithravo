import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/brand.dart';
import '../../../../core/widgets/controls.dart';
import '../../../../core/widgets/feedback.dart';
import '../../../../core/widgets/motion.dart';
import '../../domain/search.dart';
import '../view_models/results_view_model.dart';
import 'details.dart';
import 'comparison.dart';
import 'portrait.dart';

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
      appBar: AppBar(
        title: const Text('Portrait sessions'),
        actions: [
          ListenableBuilder(
            listenable: _model,
            builder: (context, _) {
              final items = _model.items;
              if (items.isEmpty) return const SizedBox.shrink();
              return PopupMenuButton<String>(
                tooltip: 'View options',
                onSelected: (mode) async {
                  final offer = await Navigator.push<Offer>(
                    context,
                    MaterialPageRoute(
                      builder: (_) => mode == 'map'
                          ? AreaMap(filters, items)
                          : ComparePage(items),
                    ),
                  );
                  if (mounted && offer != null) await _open(offer);
                },
                itemBuilder: (_) => [
                  const PopupMenuItem(value: 'map', child: Text('Area map')),
                  if (items.length > 1)
                    const PopupMenuItem(
                      value: 'compare',
                      child: Text('Compare sessions'),
                    ),
                ],
              );
            },
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: Space.column),
            child: ListenableBuilder(
              listenable: _model,
              builder: (context, _) {
                final items = _model.items;
                return ListView.builder(
                  padding: const EdgeInsets.all(Space.edge),
                  itemCount: items.length + 2,
                  itemBuilder: (context, index) {
                    if (index == 0) {
                      return _SearchSummary(
                        filters,
                        local: widget.local,
                        model: _model,
                      );
                    }
                    if (index > items.length) {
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
                    final item = items[index - 1];
                    return Column(
                      children: [
                        _Package(
                          item,
                          filters.service.styles[item.style] ?? item.style,
                          local: widget.local,
                          onTap: () => _open(item),
                        ),
                        const Divider(),
                      ],
                    );
                  },
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _SearchSummary extends StatelessWidget {
  const _SearchSummary(
    this.filters, {
    required this.local,
    required this.model,
  });
  final ResultsViewModel model;
  final Criteria filters;
  final bool local;

  @override
  Widget build(BuildContext context) {
    final type = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              filters.area.label,
              style: type.headlineLarge?.copyWith(fontSize: 26),
            ),
            TextButton.icon(
              onPressed: () => Navigator.pop(context),
              icon: const Icon(Icons.tune, size: 18),
              label: const Text('Edit search'),
            ),
          ],
        ),
        Text(
          [
            'Within ${filters.radiusKm} km',
            if (filters.preferences['period'] case final period?) '$period',
            if (filters.preferences['language'] case final language?)
              '$language',
            if (filters.preferences['experience'] case final years?)
              '$years+ years',
            if (filters.preferences['rating'] case final rating?)
              '$rating+ stars',
            if (filters.date case final date?)
              DateFormat('d MMM y', 'en_US').format(date)
            else
              'Any date',
            if (filters.budgetPaise case final budget?)
              'Up to ${price(budget)}',
            if (filters.style case final style?) filters.service.styles[style]!,
          ].join(' · '),
        ),
        const SizedBox(height: Space.sm),
        if (model.items.isNotEmpty)
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                local ? 'Samples · Travel included' : 'Travel included',
                style: type.bodyMedium,
              ),
              if (model.items.length > 1 && !model.hasMore)
                PopupMenuButton<SessionOrder>(
                  tooltip: 'Sort sessions',
                  initialValue: model.order,
                  onSelected: model.sort,
                  itemBuilder: (_) => [
                    for (final option in SessionOrder.values)
                      PopupMenuItem(value: option, child: Text(option.label)),
                  ],
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: Space.target),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: Text(
                            model.order.label,
                            style: type.labelLarge?.copyWith(color: Brand.teal),
                          ),
                        ),
                        const Icon(Icons.expand_more, color: Brand.teal),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        const SizedBox(height: Space.sm),
        const Divider(),
      ],
    );
  }
}

class _Package extends StatelessWidget {
  const _Package(
    this.offer,
    this.style, {
    required this.local,
    required this.onTap,
  });
  final Offer offer;
  final String style;
  final bool local;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final type = Theme.of(context).textTheme;
    final photo = samplePhoto(offer, local);
    final next = DateFormat(
      'EEE, d MMM',
      'en_US',
    ).format(indiaTime(offer.nextStart));
    final copy = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          spacing: Space.sm,
          children: [
            Text(offer.name, style: type.titleLarge),
            Text(
              price(offer.totalPaise),
              style: type.titleMedium?.copyWith(color: Brand.deep),
            ),
          ],
        ),
        const SizedBox(height: Space.xs),
        Text(
          '$style · ${offer.durationMinutes} min · ${(offer.distanceM / 1000).toStringAsFixed(1)} km',
        ),
        const SizedBox(height: Space.md),
        Text(
          '$next · ${sessionTime(offer.nextStart)} IST',
          style: type.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: Space.sm),
        Row(
          children: [
            Flexible(
              child: Text(
                'See ${offer.name}’s times',
                style: type.labelLarge?.copyWith(
                  color: Brand.teal,
                  fontSize: 15,
                ),
              ),
            ),
            const SizedBox(width: Space.sm),
            const Icon(
              Icons.arrow_forward_rounded,
              size: 18,
              color: Brand.teal,
            ),
          ],
        ),
      ],
    );
    return Semantics(
      button: true,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: Space.lg),
          child: LayoutBuilder(
            builder: (context, bounds) {
              final narrow =
                  bounds.maxWidth < 300 ||
                  MediaQuery.textScalerOf(context).scale(16) > 19;
              if (narrow) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (photo != null) ...[
                      AspectRatio(aspectRatio: 1.6, child: Portrait(photo)),
                      const SizedBox(height: Space.md),
                    ],
                    copy,
                  ],
                );
              }
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (photo != null)
                    SizedBox(
                      width: bounds.maxWidth * .32,
                      height: 124,
                      child: Portrait(photo),
                    )
                  else
                    Avatar(offer.name),
                  const SizedBox(width: Space.lg),
                  Expanded(child: copy),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
