import 'dart:math';

import '../../discovery/domain/search.dart';
import '../../location/domain/locality.dart';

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

String timeOf(int millis) =>
    '${sessionTime(DateTime.fromMillisecondsSinceEpoch(millis))} IST';

String areaLabel(Object? area) =>
    Locality.values.asNameMap()[area]?.label ?? '$area';

String styleLabel(Object? style) =>
    '${photography.styles[style] ?? style} portraits';

/// Nothing more is expected from either person.
bool finished(String status) => const {
  'completed',
  'expired',
  'declined',
  'withdrawn',
  'cancelled',
  'rescheduled',
  'refunded',
  'unpaid',
}.contains(status);

/// Says in one sentence what happens next for this person.
String nextStep(
  String status, {
  required bool customer,
  bool started = false,
}) => switch (status) {
  'pending' when customer => 'You pay only if the photographer accepts.',
  'accepted' when customer =>
    'Good news, they said yes. Pay to confirm your session.',
  'accepted' => 'Waiting for the customer to pay. You’re booked once they do.',
  'unpaid' => 'This wasn’t paid in time, so the time was released.',
  'refunded' => 'This session was refunded in full.',
  'pending' =>
    'Accept to reserve this time, or decline so they can ask someone else.',
  'confirmed' when !started =>
    'You’re set. Agree on a public meeting point in messages.',
  'confirmed' when customer => 'Enjoy the session.',
  'confirmed' => 'After the session, mark it as held.',
  'attended' when customer => 'The photographer is preparing your photos.',
  'attended' => 'Share the finished photos, then mark them delivered.',
  'delivered' when customer =>
    'Check your photos, then confirm. That releases the payment.',
  'delivered' => 'You’re paid once the customer confirms the photos.',
  'completed' => 'This session is complete.',
  'expired' => 'There was no answer in time. No session was booked.',
  'declined' => 'The photographer couldn’t take this request.',
  'withdrawn' => 'This request was taken back.',
  'cancelled' => 'This session won’t take place.',
  'rescheduled' => 'This session moved to a new time.',
  _ => '',
};

/// Where the money is, in words for the person reading.
String paymentNote(RecordData booking) {
  final total = price(booking['terms']['totalPaise']);
  final state = booking['payment']?['state'];
  if (booking['earning'] case final RecordData earning?) {
    final payout = price(earning['payout']);
    return switch (state) {
      'held' => '$payout is held for you until the customer has the photos.',
      'released' => '$payout released to you.',
      'refunded' => 'The customer was refunded, so nothing is due.',
      'moved' => 'The payment moved to the new time.',
      _ =>
        'You receive $payout. The customer pays $total and Mithravo keeps '
            '${price(earning['fee'])} (${earning['percent']}%).',
    };
  }
  return switch (state) {
    'held' =>
      'You paid $total. It’s held until you confirm your photos, and '
          'refunded in full if the session doesn’t happen.',
    'released' => 'You paid $total. It was released to the photographer.',
    'refunded' => '$total refunded in full.',
    'moved' => 'Your payment moved to the new time.',
    _ =>
      '$total in total, travel included. You pay only after the '
          'photographer accepts.',
  };
}

String statusLabel(String status) => switch (status) {
  'pending' => 'Awaiting response',
  'expired' => 'No response',
  'accepted' => 'Waiting for payment',
  'unpaid' => 'Not paid in time',
  'attended' => 'Session held',
  'delivered' => 'Awaiting receipt',
  'completed' => 'Completed',
  _ => status[0].toUpperCase() + status.substring(1),
};

extension Rows on RecordData {
  Iterable<RecordData> rows(String key) =>
      (this[key] as List? ?? const []).cast<RecordData>();
}
