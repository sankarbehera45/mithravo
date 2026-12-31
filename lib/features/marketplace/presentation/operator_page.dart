import 'package:material_ui/material_ui.dart';

import '../../../core/theme/brand.dart';
import '../../../core/widgets/controls.dart';
import '../domain/market.dart';

import '../../discovery/domain/search.dart';
import 'services.dart';
import 'live_page.dart';
import 'portfolio.dart';

class OperatorPage extends StatelessWidget {
  const OperatorPage({super.key});
  @override
  Widget build(
    BuildContext context,
  ) => LivePage('Operations', operator: true, action: 'queue', (
    context,
    model,
    data,
  ) {
    Widget decision(
      String cmd,
      String label,
      String target, {
      RecordData extra = const {},
    }) => TextButton(
      onPressed: () async {
        final result = await prompt(
          context,
          label,
          label: 'Decision and reason',
          approval: cmd == 'approve',
        );
        if (result != null && context.mounted) {
          await model.load(cmd, {'target': target, ...extra, ...result});
        }
      },
      child: Text(label),
    );
    Widget account(String uid) => (data['suspended'] as List).contains(uid)
        ? decision('restore', 'Restore account', uid)
        : decision('suspend', 'Suspend account', uid);
    final bookings = data.rows('bookings');
    int money(String state, String field) => bookings
        .where((b) => b['payment']?['state'] == state)
        .fold(0, (sum, b) => sum + (b['payment'][field] as int));
    return [
      Text(
        '${bookings.length} requests · ${bookings.where((b) => b['state'] == 'completed').length} completed',
        style: Theme.of(context).textTheme.titleMedium,
      ),
      if (bookings.isNotEmpty)
        Text(
          [
            for (final (source, label) in const [
              ('search', 'search'),
              ('profile', 'profile links'),
              ('repeat', 'repeat customers'),
              ('unknown', 'not shared'),
            ])
              '${bookings.where((b) => (b['source'] ?? 'unknown') == source).length} $label',
          ].join(' · '),
        ),
      if (bookings.any((b) => b['payment'] != null))
        Text(
          '${price(money('held', 'amount'))} held · '
          '${price(money('released', 'fee'))} commission earned',
        ),
      for (final b in bookings.where((b) => b['followUp']))
        Fact(
          Icons.schedule,
          'Receipt overdue · contact participants',
          '${b['name']} · ${b['id']}',
        ),
      if (data.rows('photos').isNotEmpty) const Section('Portfolio review'),
      for (final p in data.rows('photos'))
        ExpansionTile(
          title: Text(p['name'] ?? 'New photographer'),
          subtitle: Text(
            p['state'] == 'pending' ? 'Waiting for review' : 'Published',
          ),
          children: [
            PortfolioPhoto(key: ValueKey(p['photo']), item: p),
            Wrap(
              children: [
                if (p['state'] == 'pending')
                  decision(
                    'publishPhoto',
                    'Publish photo',
                    p['photo'],
                    extra: p,
                  ),
                decision('rejectPhoto', 'Remove photo', p['photo'], extra: p),
              ],
            ),
          ],
        ),
      const Section('Applications'),
      if (data.rows('applications').isEmpty) const Text('All caught up'),
      for (final a in data.rows('applications'))
        ExpansionTile(
          title: Text(a['performerName']),
          subtitle: Text(
            '${areaLabel(a['area'])} · ${price(a['totalPaise'])}'
            '${a['live'] == true ? ' · Changes to a live listing' : ''}',
          ),
          childrenPadding: const EdgeInsets.only(top: Space.md),
          children: [
            Fact(
              Icons.person_outline,
              a['kind'] == 'business'
                  ? 'Business · ${a['businessName']}'
                  : 'Individual',
              a['about'],
            ),
            Fact(
              Icons.workspace_premium_outlined,
              '${a['experienceYears']} years of experience',
              'Speaks ${(a['languages'] as List).join(', ')}',
            ),
            Fact(
              Icons.location_on_outlined,
              'Works from ${areaLabel(a['area'])}',
              'Travels up to ${a['travelLimitKm']} km',
            ),
            Fact(
              Icons.photo_library_outlined,
              '${styleLabel(a['style'])} · ${a['durationMinutes']} min · photos in ${a['deliveryDays']} days',
              a['inclusions'],
            ),
            Fact(Icons.remove_circle_outline, 'Not included', a['exclusions']),
            Wrap(
              children: [
                decision(
                  'approve',
                  'Approve listing',
                  a['id'],
                  extra: {'version': a['version']},
                ),
                decision(
                  'return',
                  'Return for changes',
                  a['id'],
                  extra: {'version': a['version']},
                ),
              ],
            ),
          ],
        ),
      const Section('Support'),
      if (data.rows('cases').isEmpty) const Text('No open cases'),
      for (final c in data.rows('cases'))
        ExpansionTile(
          title: Text(c['reason']),
          subtitle: Text(switch (c['action']) {
            'report' => 'Reported problem',
            'block' => 'Blocked contact',
            'appeal' => 'Appeal',
            _ => 'Question',
          }),
          children: [
            SelectableText('From ${c['actor']} · ${when(c['at'])}'),
            if (c['booking'] != null) SelectableText('Booking ${c['booking']}'),
            if (c['subject'] != null) account(c['subject']),
            decision('resolve', 'Resolve case', c['id']),
          ],
        ),
      const Section('Manage'),
      ExpansionTile(
        title: const Text('Bookings'),
        children: [
          for (final b in bookings)
            ExpansionTile(
              title: Text('${b['name']} · ${statusLabel(b['state'])}'),
              subtitle: Text(when(b['start'])),
              children: [
                SelectableText('Booking ${b['id']}\nCustomer ${b['customer']}'),
                if (b['payment']?['state'] == 'held') ...[
                  Text('${price(b['payment']['amount'])} held'),
                  if (b['state'] == 'delivered')
                    decision('release', 'Release to photographer', b['id']),
                  decision('refund', 'Refund customer in full', b['id']),
                ],
                account(b['customer']),
              ],
            ),
        ],
      ),
      ExpansionTile(
        title: const Text('Photographers'),
        children: [
          for (final p in data.rows('providers'))
            ListTile(title: Text(p['name']), subtitle: account(p['id'])),
        ],
      ),
      ExpansionTile(
        title: const Text('Reviews'),
        children: [
          for (final r in data.rows('reviews'))
            ListTile(
              title: Text('${r['rating']}/5 · ${r['body']}'),
              subtitle: decision('hide', 'Hide review', r['id']),
            ),
        ],
      ),
      decision(
        'category',
        data['active'] ? 'Pause photography' : 'Resume photography',
        'photography',
        extra: {'active': !data['active']},
      ),
    ];
  });
}
