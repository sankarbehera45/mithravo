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
    return [
      if (data['suspended'] == true)
        const Text(
          'Your account is suspended. Contact support below to appeal.',
        ),
      if (data['operator'] == true && Services.of(context).operations != null)
        FormRow(
          label: 'Staff only',
          value: 'Operations',
          icon: Icons.admin_panel_settings_outlined,
          onTap: () => openPage(context, const OperatorPage()),
        ),
      if (data['listing'] != null)
        FormRow(
          label: 'For photographers',
          value: 'Manage availability',
          icon: Icons.event_available,
          onTap: () => openPage(context, const SchedulePage()),
        ),
      if (bookings.isEmpty) ...[
        const Section('No bookings yet'),
        const Text('Your requests and confirmed sessions will appear here.'),
      ],
      for (final role in ['customer', 'provider'])
        if (bookings.any((b) => b['role'] == role)) ...[
          Section(role == 'customer' ? 'Your sessions' : 'Photography jobs'),
          for (final b in bookings.where((b) => b['role'] == role)) ...[
            FormRow(
              label: when(b['start']),
              value: '${b['terms']['name']} · ${statusLabel(b['state'])}',
              icon: b['state'] == 'pending'
                  ? Icons.schedule
                  : Icons.event_outlined,
              onTap: () async {
                await openPage(context, ThreadPage(b['id']));
                if (context.mounted) await model.load();
              },
            ),
            const Divider(),
          ],
        ],
      if (saved.isNotEmpty) const Section('Favourites'),
      for (final item in saved)
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(item['name']),
          subtitle: Text(item['area']),
          onTap: () => openProfile(context, item),
          trailing: IconButton(
            tooltip: 'Remove favourite',
            icon: const Icon(Icons.favorite),
            onPressed: () => model.load('unsave', item),
          ),
        ),
      const Section('Support'),
      const Text('9 am–6 pm IST daily · Local test service'),
      TextButton(
        onPressed: () async {
          final answer = await prompt(
            context,
            'Open support case',
            label: 'How can we help?',
          );
          if (answer != null && context.mounted) {
            await model.load('support', answer);
          }
        },
        child: const Text('Get help'),
      ),
      for (final c in data.rows('cases'))
        ListTile(
          title: Text(c['reason']),
          subtitle: Text(c['decision'] ?? 'Awaiting response'),
          onTap: c['state'] != 'closed'
              ? null
              : () async {
                  final answer = await prompt(
                    context,
                    'Appeal decision',
                    label: 'What should we reconsider?',
                  );
                  if (answer != null && context.mounted) {
                    await model.load('appeal', {'caseId': c['id'], ...answer});
                  }
                },
          trailing: c['state'] == 'closed' ? const Text('Appeal') : null,
        ),
    ];
  });
}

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
