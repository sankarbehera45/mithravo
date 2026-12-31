import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/brand.dart';
import '../../../../core/widgets/controls.dart';
import '../../../../core/widgets/feedback.dart';
import '../../../../core/widgets/motion.dart';
import '../../domain/search.dart';
import '../view_models/details_view_model.dart';

enum DetailsExit { withdrawn }

class Details extends StatefulWidget {
  const Details({
    super.key,
    required this.offer,
    required this.criteria,
    required this.search,
    required this.local,
  });
  final Offer offer;
  final Criteria criteria;
  final OfferSearch search;
  final bool local;

  @override
  State<Details> createState() => _DetailsState();
}

class _DetailsState extends State<Details> {
  late final _model = DetailsViewModel(
    widget.search,
    widget.criteria,
    widget.offer,
  );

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

  Widget _problem(SearchIssue issue) {
    final retry =
        issue == SearchIssue.connection || issue == SearchIssue.unavailable;
    return Notice(
      error: true,
      title: retry
          ? 'We couldn’t load the latest times'
          : 'Session times aren’t available',
      detail: switch (issue) {
        SearchIssue.connection => 'Check your connection and try again.',
        SearchIssue.unavailable => 'Please try again in a moment.',
        _ => 'Go back to choose another session.',
      },
      action: retry ? 'Try again' : 'Back to results',
      onTap: retry ? _model.load : () => Navigator.pop(context),
    );
  }

  @override
  Widget build(BuildContext context) =>
      ListenableBuilder(listenable: _model, builder: (_, _) => _page());

  Widget _page() {
    final details = _model.details;
    final withdrawn = _model.withdrawn;
    final offer = _model.offer;
    return PopScope<DetailsExit>(
      canPop: !withdrawn,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) Navigator.of(context).pop(DetailsExit.withdrawn);
      },
      child: Scaffold(
        appBar: AppBar(title: const Text('Session details')),
        body: SafeArea(
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: Space.column),
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(Space.edge),
                child: withdrawn
                    ? Notice(
                        title: 'This session is no longer available',
                        detail:
                            '${offer.name} may have changed the times or terms.',
                        action: 'Back to results',
                        onTap: () =>
                            Navigator.pop(context, DetailsExit.withdrawn),
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (widget.local) ...[
                            const Text(
                              'Local test data · Fictional listing',
                              style: TextStyle(
                                color: Brand.warning,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: Space.sm),
                          ],
                          _Heading(offer, widget.criteria),
                          if (details != null) _About(details),
                          const _Rule(),
                          Smooth(
                            child: KeyedSubtree(
                              key: ValueKey((details != null, _model.issue)),
                              child: details != null
                                  ? _Openings(details.openings)
                                  : switch (_model.issue) {
                                      final issue? => _problem(issue),
                                      null => const LoadingRows(
                                        label: 'Loading session times',
                                      ),
                                    },
                            ),
                          ),
                          const _Rule(),
                          Fact(
                            Icons.photo_library_outlined,
                            'What you get',
                            offer.inclusions,
                          ),
                          Fact(
                            Icons.schedule,
                            'Delivery',
                            'Within ${offer.deliveryDays} '
                                '${offer.deliveryDays == 1 ? 'day' : 'days'} '
                                'of the session',
                          ),
                          Fact(
                            Icons.remove_circle_outline,
                            'Not included',
                            offer.exclusions,
                          ),
                          const Fact(
                            Icons.payments_outlined,
                            'Payment',
                            'Travel is included. Pay the photographer directly.',
                          ),
                          const Text('Booking isn’t open in this build.'),
                        ],
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Rule extends StatelessWidget {
  const _Rule();

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.symmetric(vertical: Space.edge),
    child: Divider(),
  );
}

class _Heading extends StatelessWidget {
  const _Heading(this.offer, this.criteria);
  final Offer offer;
  final Criteria criteria;

  @override
  Widget build(BuildContext context) {
    final type = Theme.of(context).textTheme;
    final style = criteria.service.styles[offer.style] ?? offer.style;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Avatar(offer.name, size: 64),
        const SizedBox(height: Space.md),
        Semantics(
          header: true,
          child: Text(offer.name, style: type.headlineLarge),
        ),
        const SizedBox(height: Space.xs),
        Text(
          '$style portraits · ${offer.durationMinutes} min',
          style: type.bodyLarge,
        ),
        Text(
          'About ${(offer.distanceM / 1000).toStringAsFixed(1)} km '
          'from ${criteria.area.label}',
        ),
        const SizedBox(height: Space.md),
        Text(
          '${price(offer.totalPaise)} total',
          style: type.titleLarge?.copyWith(color: Brand.teal),
        ),
      ],
    );
  }
}

class _About extends StatelessWidget {
  const _About(this.details);
  final OfferDetails details;

  @override
  Widget build(BuildContext context) {
    final years = details.experienceYears;
    final facts = [
      if (years != null)
        '$years ${years == 1 ? 'year' : 'years'} of experience',
      if (details.languages.isNotEmpty)
        'Speaks ${details.languages.join(', ')}',
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (details.about case final about?) ...[
          const SizedBox(height: Space.lg),
          Text(about, style: Theme.of(context).textTheme.bodyLarge),
        ],
        if (facts.isNotEmpty) ...[
          const SizedBox(height: Space.sm),
          Text(facts.join(' · ')),
        ],
      ],
    );
  }
}

class _Openings extends StatelessWidget {
  const _Openings(this.openings);
  final List<DateTime> openings;

  @override
  Widget build(BuildContext context) {
    final type = Theme.of(context).textTheme;
    final days = <String, List<String>>{};
    for (final start in openings) {
      days.putIfAbsent(sessionDay(start), () => []).add(sessionTime(start));
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text('Open times', style: type.titleMedium),
        ),
        const Text('India time. Times can change until a booking is accepted.'),
        for (final MapEntry(key: day, value: times) in days.entries)
          Padding(
            padding: const EdgeInsets.only(top: Space.md),
            child: MergeSemantics(
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                spacing: Space.lg,
                children: [
                  Text(day, style: type.bodyLarge),
                  Text(
                    times.join(', '),
                    style: type.bodyLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
