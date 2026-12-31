import 'package:material_ui/material_ui.dart';

import '../../../core/theme/brand.dart';
import '../../../core/widgets/controls.dart';
import '../../../core/widgets/motion.dart';
import '../domain/market.dart';

import '../../discovery/domain/search.dart';
import 'services.dart';
import 'thread.dart';

class RequestPage extends StatefulWidget {
  const RequestPage(
    this.criteria,
    this.details, {
    super.key,
    this.replaces,
    this.source = 'search',
  });
  final Criteria criteria;
  final OfferDetails details;
  final String? replaces;
  final String source;
  @override
  State<RequestPage> createState() => _RequestPageState();
}

class _RequestPageState extends State<RequestPage> {
  DateTime? selected;
  bool adult = false, busy = false, attribute = false;
  String? error;
  final keys = <DateTime, String>{};
  final _times = GlobalKey(), _consent = GlobalKey();
  @override
  void initState() {
    super.initState();
    final matching = widget.details.openings.where(
      (t) =>
          widget.criteria.date == null ||
          DateUtils.isSameDay(widget.criteria.date, indiaTime(t)),
    );
    if (matching.length == 1) selected = matching.first;
  }

  Future<void> submit() async {
    final services = Services.of(context);
    if (busy) return;
    if (selected == null || !adult) {
      setState(
        () => error = selected == null
            ? 'Choose a time first.'
            : 'Tick the box to confirm everyone is 18 or older.',
      );
      final missing = (selected == null ? _times : _consent).currentContext;
      if (missing != null) {
        await Scrollable.ensureVisible(
          missing,
          alignment: .3,
          duration: motion(context),
        );
      }
      return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    try {
      if (!await services.verify(context) || !mounted) return;
      final offer = widget.details.offer;
      final result = await services.market.call('request', {
        ...listingKey(widget.criteria, offer),
        'terms': agreedTerms(offer),
        'adult': adult,
        'source': widget.source,
        'attribution': attribute,
        'replaces': ?widget.replaces,
        'start': selected!.millisecondsSinceEpoch,
        'retry': keys.putIfAbsent(selected!, retryKey),
      });
      if (mounted) {
        Navigator.of(context).pushReplacement<void, void>(
          MaterialPageRoute(builder: (_) => ThreadPage(result['id'])),
        );
      }
    } on MarketError catch (e) {
      if (mounted) setState(() => error = e.message);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final o = widget.details.offer;
    final days = <String, List<DateTime>>{};
    for (final t in widget.details.openings) {
      days.putIfAbsent(sessionDay(t), () => []).add(t);
    }
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.replaces == null ? 'Request a session' : 'Change session time',
        ),
      ),
      bottomNavigationBar: PinnedAction(
        Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (error case final error?)
              Padding(
                padding: const EdgeInsets.only(bottom: Space.md),
                child: Semantics(
                  liveRegion: true,
                  child: Text(
                    error,
                    style: const TextStyle(color: Brand.error),
                  ),
                ),
              ),
            PrimaryAction(
              busy ? 'Sending…' : 'Send request',
              onPressed: busy ? null : submit,
            ),
          ],
        ),
      ),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: Space.column),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(Space.edge),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Avatar(o.name, size: 56),
                      const SizedBox(width: Space.lg),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${o.name} · ${price(o.totalPaise)} total',
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                            Text(
                              '${styleLabel(o.style)} · ${o.durationMinutes} min · ${widget.criteria.area.label}',
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  Section('Choose a time', key: _times),
                  const Text('All times are in India.'),
                  const SizedBox(height: Space.md),
                  for (final day in days.entries) ...[
                    Text(day.key),
                    Wrap(
                      spacing: Space.sm,
                      children: [
                        for (final time in day.value)
                          ChoiceChip(
                            label: Text(sessionTime(time)),
                            selected: time == selected,
                            onSelected: busy
                                ? null
                                : (_) => setState(() {
                                    selected = time;
                                    error = null;
                                  }),
                          ),
                      ],
                    ),
                    const SizedBox(height: Space.md),
                  ],
                  const Divider(),
                  const Section('Before you request'),
                  Fact(
                    Icons.photo_library_outlined,
                    'Photos within ${o.deliveryDays} days',
                    o.inclusions,
                  ),
                  Fact(
                    Icons.remove_circle_outline,
                    'Not included',
                    o.exclusions,
                  ),
                  Fact(
                    Icons.payments_outlined,
                    'Pay only after ${o.name} accepts',
                    'Travel is included. We hold your payment until you confirm '
                        'your photos.',
                  ),
                  Fact(
                    Icons.schedule,
                    'What happens next',
                    '${o.name} has two working hours to answer (9 am–6 pm, every day). '
                        'If they accept, you pay to confirm.',
                  ),
                  if (widget.replaces != null)
                    const Text(
                      'Your current time stays confirmed until the new request is accepted.',
                    ),
                  CheckboxListTile(
                    key: _consent,
                    contentPadding: EdgeInsets.zero,
                    value: adult,
                    onChanged: busy
                        ? null
                        : (v) => setState(() {
                            adult = v!;
                            error = null;
                          }),
                    controlAffinity: ListTileControlAffinity.leading,
                    title: const Text(
                      'Everyone is 18 or older. We’ll meet in a public place.',
                    ),
                  ),
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    value: attribute,
                    onChanged: busy
                        ? null
                        : (v) => setState(() => attribute = v!),
                    controlAffinity: ListTileControlAffinity.leading,
                    title: const Text(
                      'Allow Mithravo to record how I found this session (optional)',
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
