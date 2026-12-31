// Run with "dart run tool/check_search.dart" after seeding a local emulator.
// This uses the app's real HTTP adapter without requiring a mobile SDK.
import 'dart:io';

import 'package:mithravo/features/discovery/data/firebase_search.dart';
import 'package:mithravo/features/discovery/domain/search.dart';
import 'package:mithravo/features/location/domain/locality.dart';

Future<void> main() async {
  final search = FirebaseSearch(
    Uri.http('127.0.0.1:5001', '/demo-mithravo/asia-south1/searchOffers'),
    detailsEndpoint: Uri.http(
      '127.0.0.1:5001',
      '/demo-mithravo/asia-south1/offerDetails',
    ),
  );
  const criteria = Criteria(area: Locality.gachibowli, budgetPaise: 200000);
  final page = await search.find(criteria);
  final summary = page.items
      .map((item) => '${item.name} ${price(item.totalPaise)}')
      .join(', ');
  if (summary != 'Anu ₹1,800, Kiran ₹2,000' || page.after != null) {
    throw StateError('The BRD search case did not match the seeded inventory.');
  }
  final details = await search.details(criteria, page.items.first.id);
  if (details.offer.name != 'Anu' || details.openings.length != 2) {
    throw StateError('Session details did not match the seeded inventory.');
  }
  final empty = await search.find(const Criteria(area: Locality.madhapur));
  if (empty.items.isNotEmpty || empty.after != null) {
    throw StateError('Expected no seeded sessions for Madhapur.');
  }
  stdout.writeln(
    'Local discovery passed for Gachibowli ($summary) and Madhapur.',
  );
}
