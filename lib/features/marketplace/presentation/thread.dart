import 'package:material_ui/material_ui.dart';

import '../../../core/theme/brand.dart';
import '../../../core/widgets/controls.dart';
import '../domain/market.dart';

import '../../discovery/domain/search.dart';
import 'live_page.dart';
import 'services.dart';
import 'profile.dart';

class ThreadPage extends StatelessWidget {
  const ThreadPage(this.id, {super.key});
  final String id;
  @override
  Widget build(
    BuildContext context,
  ) => LivePage('Booking', action: 'thread', fields: {'booking': id}, (
    context,
    model,
    b,
  ) {
    final t = b['terms'] as RecordData;
    final customer = b['role'] == 'customer', state = b['state'] as String;
    final now = DateTime.now().millisecondsSinceEpoch;
    final upcoming = b['start'] > now;
    final blocked = b['blocked'] == true;
    Widget action(
      String command,
      String title, {
      String? field,
      String? hint,
      bool primary = false,
    }) {
      Future<void> perform() async {
        final response = await prompt(
          context,
          title,
          label: field,
          hint: hint,
          rating: command == 'review',
        );
        if (!context.mounted || response == null) return;
        if (['review', 'message', 'deliver'].contains(command)) {
          response['body'] = response.remove('reason');
        }
        await model.load(command, {
          'booking': id,
          'retry': retryKey(),
          ...response,
        });
        if (context.mounted &&
            model.error == null &&
            ['report', 'block'].contains(command)) {
          notice(context, 'Support case opened.');
        }
      }

      return primary
          ? PrimaryAction(title, onPressed: perform)
          : TextButton(onPressed: perform, child: Text(title));
    }

    return [
      Text(
        statusLabel(state),
        style: Theme.of(context).textTheme.titleLarge
            ?.copyWith(color: Brand.teal),
      ),
      const SizedBox(height: Space.md),
      Text(
        '${t['name']} · ${price(t['totalPaise'])}',
        style: Theme.of(context).textTheme.titleLarge,
      ),
      Text(when(b['start'])),
      Text('${b['area']} · ${t['style']} · ${t['durationMinutes']} min'),
      const SizedBox(height: Space.lg),
      if (b['replacement'] == true) const Text('Reschedule request'),
      if (blocked)
        const Text(
          'Contact is blocked. Please use support for existing commitments.',
        ),
      if (state == 'pending') ...[
        Fact(
          Icons.schedule,
          'Response due · 9 am–6 pm IST daily',
          when(b['deadline']),
        ),
        if (customer) ...[
          const Text(
            'Your time is confirmed only after the photographer accepts.',
          ),
          action('withdraw', 'Withdraw request'),
        ] else ...[
          if (!blocked)
            action(
              'accept',
              'Accept request',
              hint: 'Reserve this time at the price and terms shown?',
              primary: true,
            ),
          action('decline', 'Decline request'),
        ],
      ],
      if (state == 'confirmed' && upcoming) ...[
        if (customer && !blocked)
          OutlinedButton(
            onPressed: () => openProfile(context, b, move: true),
            child: const Text('Reschedule'),
          ),
        action('cancel', 'Cancel booking', field: 'Reason for cancellation'),
      ],
      if (state == 'confirmed' && !customer && !upcoming)
        action('attend', 'Mark session held', primary: true),
      if (state == 'attended' && !customer && !blocked)
        action(
          'deliver',
          'Mark delivered',
          field: 'How can the customer access their private gallery?',
          primary: true,
        ),
      if (state == 'delivered' && customer)
        action(
          'receive',
          'Confirm receipt',
          hint: 'Have you received the agreed photos?',
          primary: true,
        ),
      if (state == 'completed' && customer && !b['reviewed'])
        action(
          'review',
          'Publish review',
          field: 'Your public review',
          primary: true,
        ),
      if (customer &&
          !blocked &&
          [
            'completed',
            'expired',
            'declined',
            'withdrawn',
            'cancelled',
          ].contains(state))
        OutlinedButton(
          onPressed: () => openProfile(context, b),
          child: const Text('Book again'),
        ),
      const Section('Agreed package'),
      Fact(
        Icons.photo_library_outlined,
        'Delivery by ${when(b['due'])}',
        t['inclusions'],
      ),
      Fact(Icons.remove_circle_outline, 'Not included', t['exclusions']),
      const Text('Travel included. Pay the photographer directly.'),
      if (b.rows('messages').isNotEmpty ||
          ['confirmed', 'attended', 'delivered'].contains(state)) ...[
        const Section('Private messages'),
        for (final m in b.rows('messages'))
          Fact(
            Icons.chat_bubble_outline,
            '${m['author'] == b['role']
                ? 'You'
                : customer
                ? t['name']
                : 'Customer'} · ${when(m['at'])}',
            m['body'],
          ),
        if (!blocked && ['confirmed', 'attended', 'delivered'].contains(state))
          action(
            'message',
            'Send message',
            field: 'Message',
            hint:
                'Agree on a public meeting point. Keep home addresses private.',
          ),
      ],
      const Divider(),
      Wrap(
        alignment: WrapAlignment.spaceBetween,
        children: [
          action('report', 'Report a problem', field: 'What happened?'),
          if (!blocked)
            action(
              'block',
              'Block contact',
              field: 'Reason',
              hint: 'Stops new requests and messages. Support will help with existing commitments.',
            ),
        ],
      ),
    ];
  });
}
