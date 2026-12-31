import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/brand.dart';
import '../../../../core/widgets/controls.dart';
import '../../../../core/widgets/feedback.dart';
import '../../../../core/widgets/motion.dart';
import '../../domain/search.dart';
import '../view_models/details_view_model.dart';
import 'portrait.dart';
import '../../../marketplace/presentation/portfolio.dart';
import '../../../marketplace/domain/market.dart';
import '../../../marketplace/presentation/profile.dart';
import '../../../marketplace/presentation/services.dart';
import '../../../marketplace/presentation/request_page.dart';

enum DetailsExit { withdrawn }

class Details extends StatefulWidget {
  const Details({
    super.key,
    required this.offer,
    required this.criteria,
    required this.search,
    required this.local,
    this.source = 'search',
  });
  final Offer offer;
  final Criteria criteria;
  final OfferSearch search;
  final bool local;
  final String source;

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
    final enabled = Services.maybe(context) != null;
    final withdrawn = _model.withdrawn;
    final offer = _model.offer;
    return PopScope<DetailsExit>(
      canPop: !withdrawn,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) Navigator.of(context).pop(DetailsExit.withdrawn);
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Session details'),
          actions: [
            if (enabled && details != null) ...[
              IconButton(
                tooltip: 'Save favourite',
                onPressed: () =>
                    saveProfile(context, listingKey(widget.criteria, offer)),
                icon: const Icon(Icons.favorite_border),
              ),
              IconButton(
                tooltip: 'Copy profile link',
                onPressed: () =>
                    shareProfile(context, listingKey(widget.criteria, offer)),
                icon: const Icon(Icons.link),
              ),
            ],
          ],
        ),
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
                            Text(
                              'Sample listing and photo',
                              style: Theme.of(context).textTheme.bodyMedium
                                  ?.copyWith(color: Brand.warning),
                            ),
                            const SizedBox(height: Space.sm),
                          ],
                          if (samplePhoto(offer, widget.local)
                              case final path?) ...[
                            SessionCover(path),
                            const SizedBox(height: Space.lg),
                          ],
                          if (details != null &&
                              details.portfolio.isNotEmpty &&
                              Services.maybe(context)?.photos != null) ...[
                            SizedBox(
                              height: 230,
                              child: PageView.builder(
                                itemCount: details.portfolio.length,
                                itemBuilder: (context, index) => PortfolioPhoto(
                                  key: ValueKey(details.portfolio[index]),
                                  guest: true,
                                  item: {
                                    ...listingKey(widget.criteria, offer),
                                    'photo': details.portfolio[index],
                                  },
                                ),
                              ),
                            ),
                            if (details.portfolio.length > 1)
                              Text(
                                'Swipe to see all ${details.portfolio.length} photos',
                              ),
                            const SizedBox(height: Space.lg),
                          ],
                          _Heading(offer, widget.criteria),
                          const SizedBox(height: Space.edge),
                          Smooth(
                            child: KeyedSubtree(
                              key: ValueKey((details != null, _model.issue)),
                              child: details != null
                                  ? _Openings(
                                      details.openings,
                                      widget.criteria.date,
                                    )
                                  : switch (_model.issue) {
                                      final issue? => _problem(issue),
                                      null => const LoadingRows(
                                        label: 'Loading session times',
                                      ),
                                    },
                            ),
                          ),
                          const SizedBox(height: Space.xl),
                          if (enabled &&
                              details != null &&
                              details.openings.isNotEmpty) ...[
                            PrimaryAction(
                              'Request a session',
                              onPressed: () => openPage(
                                context,
                                RequestPage(
                                  widget.criteria,
                                  details,
                                  source: widget.source,
                                ),
                              ),
                            ),
                            const SizedBox(height: Space.xl),
                          ],
                          _Section('Your package'),
                          Fact(
                            Icons.photo_library_outlined,
                            'Included',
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
                          if (details != null) ...[
                            _About(details),
                            const Text(
                              'Identity checked · Photography approved',
                            ),
                            if (details.rating == null)
                              const Text('No verified reviews yet')
                            else
                              ExpansionTile(
                                tilePadding: EdgeInsets.zero,
                                title: Text(
                                  '${details.rating!.toStringAsFixed(1)} / 5 · ${details.count} verified reviews',
                                ),
                                children: [
                                  for (final review in details.reviews)
                                    ListTile(
                                      title: Text(review.body),
                                      subtitle: Text('${review.stars} / 5'),
                                    ),
                                ],
                              ),
                          ],
                          const _Rule(),
                          Fact(
                            Icons.payments_outlined,
                            'Payment',
                            enabled ? 'Pay the photographer directly.' : 'Booking isn’t open yet. Once available, you’ll pay the photographer directly.',
                          ),
                          const SizedBox(height: Space.sm),
                          PrimaryAction(
                            'Back to photographers',
                            icon: Icons.arrow_back,
                            onPressed: () => Navigator.pop(context),
                          ),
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
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: Space.md,
          runSpacing: Space.xs,
          children: [
            Semantics(
              header: true,
              child: Text(
                offer.name,
                style: type.headlineLarge?.copyWith(fontSize: 27),
              ),
            ),
            Text(
              '${price(offer.totalPaise)} total',
              style: type.titleLarge?.copyWith(color: Brand.teal),
            ),
          ],
        ),
        const SizedBox(height: Space.sm),
        SessionSummary(offer, '$style portraits'),
        const SizedBox(height: Space.xs),
        Text('Near ${criteria.area.label} · Travel included'),
      ],
    );
  }
}

class _Section extends StatelessWidget {
  const _Section(this.title);
  final String title;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: Space.lg),
    child: Semantics(
      header: true,
      child: Text(title, style: Theme.of(context).textTheme.titleLarge),
    ),
  );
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
    if (facts.isEmpty && details.about == null) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _Rule(),
        _Section('About ${details.offer.name}'),
        if (details.about case final about?) ...[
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

class _Openings extends StatefulWidget {
  const _Openings(this.openings, this.requested);
  final List<DateTime> openings;
  final DateTime? requested;
  @override
  State<_Openings> createState() => _OpeningsState();
}

class _OpeningsState extends State<_Openings> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final type = Theme.of(context).textTheme;
    final days = <String, List<String>>{};
    final requested = widget.requested;
    String? match;
    for (final start in widget.openings.toList()..sort()) {
      if (requested != null &&
          DateUtils.isSameDay(indiaTime(start), requested)) {
        match = sessionDay(start);
      }
      days.putIfAbsent(sessionDay(start), () => []).add(sessionTime(start));
    }
    final alternatives = days.entries.where((day) => day.key != match).toList();
    final limit = requested == null ? 2 : 0;
    final showMore = alternatives.length > limit;
    final visible = [
      if (match != null) MapEntry(match, days[match]!),
      if (_expanded) ...alternatives else ...alternatives.take(limit),
    ];
    return AnimatedSize(
      duration: motion(context),
      curve: Curves.easeOutCubic,
      alignment: Alignment.topCenter,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: Brand.wash,
          borderRadius: BorderRadius.circular(Space.radius),
        ),
        child: Padding(
          padding: const EdgeInsets.all(Space.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: Space.sm,
                children: [
                  Semantics(
                    header: true,
                    child: Text('Open times', style: type.titleMedium),
                  ),
                  Text('India time', style: type.bodyMedium),
                ],
              ),
              const SizedBox(height: Space.md),
              if (days.isEmpty)
                const Text('No upcoming times listed.')
              else if (requested != null && match == null)
                const Text('Your selected day is no longer available.')
              else if (match != null)
                const Padding(
                  padding: EdgeInsets.only(bottom: Space.xs),
                  child: Text('Your selected date'),
                ),
              for (final (index, entry) in visible.indexed) ...[
                if (index > 0)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: Space.md),
                    child: Divider(),
                  ),
                MergeSemantics(
                  child: Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    spacing: Space.sm,
                    runSpacing: Space.xs,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(entry.key, style: type.bodyLarge),
                      Text(
                        entry.value.join(', '),
                        style: type.bodyLarge?.copyWith(
                          color: Brand.deep,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              if (showMore)
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: () => setState(() => _expanded = !_expanded),
                    icon: Icon(
                      _expanded ? Icons.expand_less : Icons.expand_more,
                    ),
                    label: Text(
                      _expanded ? 'Show fewer dates' : 'See other dates',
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
