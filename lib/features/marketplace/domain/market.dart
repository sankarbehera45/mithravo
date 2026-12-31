import 'dart:math';

import '../../discovery/domain/search.dart';

typedef RecordData = Map<String, dynamic>;

abstract interface class Market {
  Future<RecordData> call(String action, [RecordData fields = const {}]);
}

class MarketError implements Exception {
  const MarketError(this.message);
  final String message;
}

String retryKey() {
  final random = Random.secure();
  return List.generate(
    16,
    (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
  ).join();
}

RecordData listingKey(Criteria criteria, Offer offer) => {
  'area': criteria.area.name,
  'category': criteria.service.id,
  'offerId': offer.id,
};

RecordData agreedTerms(Offer offer) => {
  'name': offer.name,
  'style': offer.style,
  'totalPaise': offer.totalPaise,
  'distanceM': offer.distanceM,
  'inclusions': offer.inclusions,
  'exclusions': offer.exclusions,
  'deliveryDays': offer.deliveryDays,
  'durationMinutes': offer.durationMinutes,
};

String when(int millis) {
  final date = DateTime.fromMillisecondsSinceEpoch(millis, isUtc: true);
  return '${sessionDay(date)} · ${sessionTime(date)} IST';
}

String statusLabel(String status) => switch (status) {
  'pending' => 'Awaiting response',
  'attended' => 'Session held',
  'delivered' => 'Awaiting receipt',
  'completed' => 'Completed',
  _ => status[0].toUpperCase() + status.substring(1),
};

extension Rows on RecordData {
  Iterable<RecordData> rows(String key) =>
      (this[key] as List? ?? const []).cast<RecordData>();
}
