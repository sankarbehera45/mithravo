import 'package:material_ui/material_ui.dart';

import '../domain/market.dart';

import 'package:flutter/services.dart';

import '../../discovery/domain/search.dart';
import '../../discovery/presentation/views/details.dart';
import '../../location/domain/locality.dart';
import 'services.dart';
import 'request_page.dart';

Future<void> openProfile(
  BuildContext context,
  RecordData listing, {
  bool move = false,
  String source = 'repeat',
}) async {
  final api = Services.of(context);
  final area = Locality.values.asNameMap()[listing['area']];
  if (area == null || listing['category'] != photography.id) {
    notice(context, 'This area isn’t available.');
    return;
  }
  final criteria = Criteria(area: area, radiusKm: 50);
  try {
    final details = await api.search.details(criteria, listing['offerId']);
    if (!context.mounted) return;
    await openPage(
      context,
      move
          ? RequestPage(
              criteria,
              details,
              replaces: listing['id'],
              source: source,
            )
          : Details(
              offer: details.offer,
              criteria: criteria,
              search: api.search,
              local: api.local,
              source: source,
            ),
    );
  } on SearchIssue catch (e) {
    if (context.mounted) {
      notice(
        context,
        e == SearchIssue.withdrawn
            ? 'No openings right now. Try another photographer in Explore.'
            : 'Couldn’t check availability. Try again.',
      );
    }
  }
}

Future<void> shareProfile(BuildContext context, RecordData listing) async {
  final uri = Uri(
    scheme: 'mithravo',
    host: 'profile',
    pathSegments: [listing['area'], listing['offerId']],
  );
  await Clipboard.setData(ClipboardData(text: uri.toString()));
  if (context.mounted) {
    notice(
      context,
      'Profile link copied. Share it with someone who asked for it.',
    );
  }
}

Future<void> saveProfile(BuildContext context, RecordData listing) async {
  final api = Services.of(context);
  if (!await api.verify(context) || !context.mounted) return;
  try {
    await api.market.call('save', listing);
    if (context.mounted) {
      notice(context, 'Saved to your favourites in Bookings.');
    }
  } on MarketError catch (e) {
    if (context.mounted) notice(context, e.message);
  }
}

Future<void> enterProfile(BuildContext context) async {
  final result = await prompt(
    context,
    'Open profile',
    label: 'Paste a Mithravo profile link',
  );
  if (!context.mounted || result == null) return;
  await followProfile(context, Uri.tryParse(result['reason']));
}

Future<void> followProfile(BuildContext context, Uri? uri) async {
  if (uri == null ||
      uri.scheme != 'mithravo' ||
      uri.host != 'profile' ||
      uri.pathSegments.length != 2 ||
      !RegExp(r'^[A-Za-z0-9_-]{1,128}$').hasMatch(uri.pathSegments.last)) {
    notice(context, 'Check the profile link and try again.');
    return;
  }
  await openProfile(context, {
    'category': photography.id,
    'area': uri.pathSegments.first,
    'offerId': uri.pathSegments.last,
  }, source: 'profile');
}
