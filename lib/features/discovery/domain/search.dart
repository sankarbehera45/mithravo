import 'package:intl/intl.dart';

import '../../location/domain/locality.dart';

class Service {
  const Service(this.id, this.styles);
  final String id;
  final Map<String, String> styles;
}

const photography = Service('photography', {
  'solo': 'Solo',
  'couple': 'Couple',
});

DateTime indiaTime(DateTime instant) =>
    instant.toUtc().add(const Duration(hours: 5, minutes: 30));

String price(int paise) => NumberFormat.currency(
  locale: 'en_IN',
  symbol: '₹',
  decimalDigits: paise % 100 == 0 ? 0 : 2,
).format(paise / 100);

class Criteria {
  const Criteria({
    required this.area,
    this.service = photography,
    this.radiusKm = 5,
    this.budgetPaise,
    this.date,
    this.style,
  });

  final Locality area;
  final Service service;
  final int radiusKm;
  final int? budgetPaise;
  // A calendar day in India, independent of the visitor's device time zone.
  final DateTime? date;
  final String? style;

  Map<String, Object> encode() => {
    'category': service.id,
    'area': area.name,
    'radiusKm': radiusKm,
    'budgetPaise': ?budgetPaise,
    if (date != null) 'date': date!.toIso8601String().substring(0, 10),
    'style': ?style,
  };
}

class Offer {
  const Offer({
    required this.name,
    required this.style,
    required this.distanceM,
    required this.totalPaise,
    required this.durationMinutes,
    required this.inclusions,
    required this.exclusions,
    required this.deliveryDays,
    required this.nextStart,
  });

  final String name;
  final String style;
  final int distanceM;
  final int totalPaise;
  final int durationMinutes;
  final String inclusions;
  final String exclusions;
  final int deliveryDays;
  final DateTime nextStart;
}

typedef Cursor = ({String id, int distanceM});
typedef SearchPage = ({List<Offer> items, Cursor? after});

abstract interface class OfferSearch {
  Future<SearchPage> find(Criteria criteria, {Cursor? after});
}

enum SearchIssue implements Exception {
  connection,
  unavailable,
  input,
  configuration,
}
