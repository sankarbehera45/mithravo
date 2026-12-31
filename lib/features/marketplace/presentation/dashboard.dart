import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/brand.dart';
import '../../../core/widgets/controls.dart';
import '../domain/market.dart';

import '../../discovery/domain/search.dart';
import '../../discovery/presentation/views/session_calendar.dart';
import 'live_page.dart';
import 'services.dart';
import 'operator_page.dart';
import 'profile.dart';
import 'thread.dart';

class Dashboard extends StatelessWidget {
  const Dashboard({super.key});
  @override
  Widget build(BuildContext context) => LivePage('Bookings', (
    context,
    model,
    data,
  ) {
    final bookings = data.rows('bookings');
    final saved = data.rows('saved');
    final type = Theme.of(context).textTheme;
    List<Widget> group(String title, Iterable<RecordData> items) => [
      if (items.isNotEmpty) Section(title),
      for (final b in items)
        BookingRow(
          b,
          onTap: () async {
            await openPage(context, ThreadPage(b['id']));
            if (context.mounted) await model.refresh();
          },
        ),
    ];
    Iterable<RecordData> open(String role) =>
        bookings
            .where((b) => b['role'] == role && !finished(b['state']))
            .toList()
          ..sort((a, b) => (a['start'] as int).compareTo(b['start'] as int));
    return [
      if (data['suspended'] == true)
        const Text(
          'Your account is paused, so you can’t book or accept sessions. '
          'Contact support below to appeal.',
          style: TextStyle(color: Brand.error),
        ),
      if (data['listing'] != null) ...[
        FormRow(
          label: 'For photographers',
          value: 'Manage availability',
          icon: Icons.event_available,
          onTap: () => openPage(context, const SchedulePage()),
        ),
        const Divider(),
      ],
      if (bookings.isEmpty) ...[
        const SizedBox(height: Space.xxl),
        const Icon(Icons.event_note, color: Brand.teal, size: 40),
        const SizedBox(height: Space.md),
        Text(
          'No bookings yet',
          style: type.titleLarge,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: Space.xs),
        const Text(
          'Find a photographer in Explore. Your requests and sessions will '
          'appear here.',
          textAlign: TextAlign.center,
        ),
      ],
      ...group('Photography jobs', open('provider')),
      ...group('Your sessions', open('customer')),
      if (saved.isNotEmpty) const Section('Favourites'),
      for (final item in saved)
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: Avatar(item['name']),
          title: Text(item['name'], style: type.titleMedium),
          subtitle: Text(areaLabel(item['area'])),
          onTap: () => openProfile(context, item),
          trailing: IconButton(
            tooltip: 'Remove favourite',
            icon: const Icon(Icons.favorite, color: Brand.brick),
            onPressed: () => model.load('unsave', item),
          ),
        ),
      ...group('Past', bookings.where((b) => finished(b['state']))),
      const Section('Help'),
      FormRow(
        icon: Icons.support_agent,
        label: '9 am–6 pm IST daily',
        value: 'Contact support',
        onTap: () async {
          final answer = await prompt(
            context,
            'Contact support',
            label: 'How can we help?',
          );
          if (answer != null &&
              context.mounted &&
              await model.load('support', answer) &&
              context.mounted) {
            notice(context, 'Sent. The answer will appear here.');
          }
        },
      ),
      for (final c in data.rows('cases')) ...[
        const Divider(),
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(c['reason']),
          subtitle: Text(c['decision'] ?? 'Awaiting an answer'),
          trailing: c['state'] != 'closed'
              ? null
              : TextButton(
                  onPressed: () async {
                    final answer = await prompt(
                      context,
                      'Appeal decision',
                      label: 'What should we reconsider?',
                    );
                    if (answer != null && context.mounted) {
                      await model.load('appeal', {
                        'caseId': c['id'],
                        ...answer,
                      });
                    }
                  },
                  child: const Text('Appeal'),
                ),
        ),
      ],
      if (data['operator'] == true &&
          Services.of(context).operations != null) ...[
        const Section('Staff only'),
        FormRow(
          label: 'Applications, photos and cases',
          value: 'Operations',
          icon: Icons.admin_panel_settings_outlined,
          onTap: () => openPage(context, const OperatorPage()),
        ),
      ],
    ];
  });
}

class SignedOutBookings extends StatelessWidget {
  const SignedOutBookings({super.key, required this.onSignIn});
  final VoidCallback onSignIn;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Bookings')),
    body: SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(Space.xl),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(
              children: [
                const Icon(Icons.event_note, color: Brand.teal, size: 40),
                const SizedBox(height: Space.md),
                Text(
                  'See your sessions here',
                  style: Theme.of(context).textTheme.titleLarge,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: Space.sm),
                const Text(
                  'Sign in to follow your requests, messages and favourites.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: Space.xl),
                PrimaryAction('Sign in', onPressed: onSignIn),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

/// One booking: when, with whom, and where it stands.
class BookingRow extends StatelessWidget {
  const BookingRow(this.booking, {super.key, required this.onTap});
  final RecordData booking;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final terms = booking['terms'] as RecordData;
    final state = booking['state'] as String;
    final type = Theme.of(context).textTheme;
    // A photographer already knows their own name, so show the work instead.
    final title = booking['role'] == 'customer'
        ? terms['name'] as String
        : styleLabel(terms['style']);
    return Semantics(
      button: true,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: Space.md),
          decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: Brand.rule)),
          ),
          child: Row(
            children: [
              DateBlock(booking['start']),
              const SizedBox(width: Space.lg),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: type.titleMedium),
                    Text(
                      '${timeOf(booking['start'])} · ${areaLabel(booking['area'])}',
                    ),
                    Text(
                      statusLabel(state),
                      style: type.labelLarge?.copyWith(
                        color: statusColour(state),
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: Brand.muted),
            ],
          ),
        ),
      ),
    );
  }
}

/// The day as a small calendar leaf, so a list can be scanned by date.
class DateBlock extends StatelessWidget {
  const DateBlock(this.start, {super.key});
  final int start;

  @override
  Widget build(BuildContext context) {
    final date = indiaTime(DateTime.fromMillisecondsSinceEpoch(start));
    final type = Theme.of(context).textTheme;
    return Container(
      constraints: const BoxConstraints(minWidth: 56),
      padding: const EdgeInsets.symmetric(
        horizontal: Space.sm,
        vertical: Space.sm,
      ),
      decoration: const BoxDecoration(
        color: Brand.wash,
        borderRadius: BorderRadius.all(Radius.circular(Space.radius)),
      ),
      child: Column(
        children: [
          Text(DateFormat('d', 'en_US').format(date), style: type.titleLarge),
          Text(DateFormat('MMM', 'en_US').format(date)),
        ],
      ),
    );
  }
}

Color statusColour(String status) => switch (status) {
  'pending' || 'delivered' => Brand.warning,
  _ when finished(status) => Brand.muted,
  _ => Brand.success,
};

class SchedulePage extends StatelessWidget {
  const SchedulePage({super.key});
  Future<void> add(BuildContext context, LiveModel model) async {
    final today = indiaTime(DateTime.now());
    final date = await showSessionCalendar(
      context,
      first: DateTime(today.year, today.month, today.day + 1),
      local: false,
      preview: () async => (items: <Offer>[], after: null),
    );
    if (date == null || !context.mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: 10, minute: 0),
      helpText: 'Start time in India',
    );
    if (time == null || !context.mounted) return;
    final start = DateTime.utc(
      date.year,
      date.month,
      date.day,
      time.hour,
      time.minute,
    ).subtract(const Duration(minutes: 330));
    await model.load('schedule', {'start': start.millisecondsSinceEpoch});
  }

  @override
  Widget build(BuildContext context) => LivePage('Availability', (
    context,
    model,
    data,
  ) {
    final listing = data['listing'] as RecordData?;
    if (listing == null || !listing['active']) {
      return [const Text('Your listing is currently inactive.')];
    }
    return [
      Text(
        '${listing['duration']} min sessions · ${listing['buffer']} min travel buffer',
        style: Theme.of(context).textTheme.titleMedium,
      ),
      const SizedBox(height: Space.md),
      const Text(
        'Add only the times you can work. Allow 24 hours’ notice and finish between 6 am and 6 pm IST. Leave breaks empty. Removing a time won’t cancel confirmed sessions.',
      ),
      const Section('Published times'),
      for (final start in listing['starts'])
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(when(start)),
          trailing: IconButton(
            tooltip: 'Remove time',
            icon: const Icon(Icons.remove_circle_outline),
            onPressed: () async {
              if (await prompt(context, 'Remove time', hint: when(start)) !=
                      null &&
                  context.mounted) {
                await model.load('schedule', {'start': start, 'remove': true});
              }
            },
          ),
        ),
      PrimaryAction(
        'Add opening',
        icon: Icons.add,
        onPressed: () => add(context, model),
      ),
      if ((listing['starts'] as List).isNotEmpty)
        TextButton(
          onPressed: () => shareProfile(context, listing),
          child: const Text('Copy my profile link'),
        ),
    ];
  });
}
