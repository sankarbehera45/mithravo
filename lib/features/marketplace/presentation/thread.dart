import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/brand.dart';
import '../../../core/widgets/controls.dart';
import '../domain/market.dart';

import '../../discovery/domain/search.dart';
import 'dashboard.dart';
import 'live_page.dart';
import 'services.dart';
import 'profile.dart';

class ThreadPage extends StatelessWidget {
  const ThreadPage(this.id, {super.key});
  final String id;
  @override
  Widget build(BuildContext context) => LivePage(
    'Booking',
    action: 'thread',
    fields: {'booking': id},
    footer: _composer,
    (context, model, b) {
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
          if (['review', 'deliver'].contains(command)) {
            response['body'] = response.remove('reason');
          }
          final done = await model.load(command, {'booking': id, ...response});
          if (!context.mounted) return;
          if (!done) {
            notice(context, model.error ?? 'Please try again.');
          } else if (['report', 'block'].contains(command)) {
            notice(context, 'Support case opened.');
          }
        }

        return primary
            ? PrimaryAction(title, onPressed: perform)
            : TextButton(onPressed: perform, child: Text(title));
      }

      return [
        Container(
          padding: const EdgeInsets.all(Space.edge),
          decoration: const BoxDecoration(
            color: Brand.wash,
            borderRadius: BorderRadius.all(Radius.circular(Space.radius)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                header: true,
                liveRegion: true,
                child: Text(
                  statusLabel(state),
                  style: Theme.of(context).textTheme.titleLarge
                      ?.copyWith(color: statusColour(state)),
                ),
              ),
              const SizedBox(height: Space.xs),
              Text(
                nextStep(state, customer: customer, started: !upcoming),
                style: Theme.of(context).textTheme.bodyLarge,
              ),
              if (state == 'pending') ...[
                const SizedBox(height: Space.sm),
                Text('Answer due by ${when(b['deadline'])}'),
              ],
              if (state == 'accepted') ...[
                const SizedBox(height: Space.sm),
                Text('Time held until ${when(b['payBy'])}'),
              ],
              if (b['replacement'] == true) ...[
                const SizedBox(height: Space.sm),
                const Text(
                  'This asks to move an existing session. The first time stays '
                  'booked until this is accepted.',
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: Space.lg),
        Row(
          children: [
            DateBlock(b['start']),
            const SizedBox(width: Space.lg),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    customer ? t['name'] : styleLabel(t['style']),
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  Text('${timeOf(b['start'])} · ${areaLabel(b['area'])}'),
                  Text(
                    '${styleLabel(t['style'])} · ${t['durationMinutes']} min · ${price(t['totalPaise'])}',
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: Space.lg),
        if (blocked)
          const Text(
            'Contact is blocked. Please use support for existing commitments.',
            style: TextStyle(color: Brand.warning),
          ),
        if (state == 'pending') ...[
          if (customer) ...[
            action('withdraw', 'Withdraw request'),
          ] else ...[
            if (!blocked)
              action(
                'accept',
                'Accept request',
                hint: 'This time is held for the customer while they pay. You’re booked once they have paid.',
                primary: true,
              ),
            action('decline', 'Decline request'),
          ],
        ],
        if (state == 'accepted' && customer && !blocked)
          PrimaryAction(
            'Pay ${price(t['totalPaise'])}',
            icon: Icons.lock_outline,
            onPressed: () async {
              if (await confirmPayment(context, b) != true ||
                  !context.mounted) {
                return;
              }
              final done = await model.load('pay', {
                'booking': id,
                'amount': t['totalPaise'],
              });
              if (!done && context.mounted) {
                notice(context, model.error ?? 'Please try again.');
              }
            },
          ),
        if (['accepted', 'confirmed'].contains(state) && upcoming) ...[
          if (state == 'confirmed' && customer && !blocked)
            OutlinedButton(
              onPressed: () => openProfile(context, b, move: true),
              child: const Text('Reschedule'),
            ),
          action(
            'cancel',
            'Cancel booking',
            field: 'Reason for cancellation',
            hint: b['payment'] == null
                ? null
                : 'The customer is refunded in full.',
          ),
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
        if (customer &&
            ['confirmed', 'attended'].contains(state) &&
            b['payment']?['state'] == 'held' &&
            b['due'] < now)
          action(
            'refund',
            'Get a full refund',
            hint: 'The photos weren’t delivered by the agreed day. This ends the booking and returns your full payment.',
            primary: true,
          ),
        if (state == 'delivered' && customer)
          action(
            'receive',
            'Confirm receipt',
            hint: 'Have you received the agreed photos? This releases the payment to the photographer and can’t be undone.',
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
        Fact(Icons.payments_outlined, 'Payment', paymentNote(b)),
        if (b['payment'] != null && Services.of(context).local)
          const TestMoney(),
        if (b.rows('messages').isNotEmpty || _canMessage(b)) ...[
          const Section('Messages'),
          if (b.rows('messages').isEmpty)
            const Text(
              'Only the two of you can read these. Meet in a public place and '
              'keep home addresses private.',
            ),
          for (final m in b.rows('messages'))
            _Bubble(
              m,
              mine: m['author'] == b['role'],
              from: customer ? t['name'] : 'Customer',
            ),
          const SizedBox(height: Space.lg),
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
    },
  );
}

/// Shows exactly what is paid and what happens to it, before anything moves.
Future<bool?> confirmPayment(BuildContext context, RecordData booking) {
  final terms = booking['terms'] as RecordData;
  final total = price(terms['totalPaise']);
  final local = Services.of(context).local;
  return editor<bool>(
    context,
    'Pay $total',
    Builder(
      builder: (sheet) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Fact(
            Icons.event_available,
            '${terms['name']} · ${styleLabel(terms['style'])}',
            when(booking['start']),
          ),
          const Fact(
            Icons.lock_outline,
            'Held, not handed over',
            'The photographer is paid only after you confirm your photos.',
          ),
          const Fact(
            Icons.replay,
            'Full refund',
            'If either of you cancels before the session, or the photos '
                'aren’t delivered by the agreed day.',
          ),
          if (local) const TestMoney(),
          const SizedBox(height: Space.lg),
          PrimaryAction(
            local ? 'Make test payment' : 'Pay $total',
            onPressed: () => Navigator.pop(sheet, true),
          ),
          TextButton(
            onPressed: () => Navigator.pop(sheet),
            child: const Text('Not now'),
          ),
        ],
      ),
    ),
  );
}

bool _canMessage(RecordData b) =>
    b['blocked'] != true &&
    const {'confirmed', 'attended', 'delivered'}.contains(b['state']);

Widget? _composer(BuildContext context, LiveModel model, RecordData b) =>
    _canMessage(b) ? _Composer(model, b['id']) : null;

class _Bubble extends StatelessWidget {
  const _Bubble(this.message, {required this.mine, required this.from});
  final RecordData message;
  final bool mine;
  final String from;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 320),
        margin: EdgeInsets.only(
          top: Space.sm,
          left: mine ? Space.xxl : 0,
          right: mine ? 0 : Space.xxl,
        ),
        padding: const EdgeInsets.symmetric(
          horizontal: Space.lg,
          vertical: Space.md,
        ),
        decoration: BoxDecoration(
          color: mine ? Brand.wash : Colors.white,
          border: Border.all(color: mine ? Brand.wash : Brand.rule),
          borderRadius: const BorderRadius.all(Radius.circular(Space.lg)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SelectableText(
              message['body'],
              style: Theme.of(context).textTheme.bodyLarge,
            ),
            const SizedBox(height: Space.xs),
            Text('${mine ? 'You' : from} · ${when(message['at'])}'),
          ],
        ),
      ),
    ),
  );
}

class _Composer extends StatefulWidget {
  const _Composer(this.model, this.booking);
  final LiveModel model;
  final String booking;

  @override
  State<_Composer> createState() => _ComposerState();
}

class _ComposerState extends State<_Composer> {
  final _text = TextEditingController();

  // The same key is sent again after a failure, so a retry can't post twice.
  var _key = retryKey();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final body = _text.text.trim();
    if (body.isEmpty || widget.model.busy) return;
    final sent = await widget.model.load('message', {
      'booking': widget.booking,
      'retry': _key,
      'body': body,
    });
    if (!mounted) return;
    if (!sent) {
      notice(context, widget.model.error ?? 'Please try again.');
      return;
    }
    _key = retryKey();
    _text.clear();
  }

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      color: Brand.paper,
      border: Border(top: BorderSide(color: Brand.rule)),
    ),
    child: Padding(
      padding: const EdgeInsets.fromLTRB(
        Space.edge,
        Space.sm,
        Space.sm,
        Space.sm,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: TextField(
              controller: _text,
              readOnly: widget.model.busy,
              minLines: 1,
              maxLines: 4,
              inputFormatters: [LengthLimitingTextInputFormatter(600)],
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(hintText: 'Write a message'),
            ),
          ),
          IconButton(
            tooltip: 'Send message',
            color: Brand.teal,
            iconSize: 28,
            onPressed: widget.model.busy ? null : _send,
            icon: const Icon(Icons.send),
          ),
        ],
      ),
    ),
  );
}
