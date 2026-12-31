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

String sessionDay(DateTime instant) =>
    DateFormat('EEE, d MMM y', 'en_US').format(indiaTime(instant));

String sessionTime(DateTime instant) =>
    DateFormat('h:mm a', 'en_US').format(indiaTime(instant));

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
    this.preferences = const {},
  });

  final Locality area;
  final Service service;
  final int radiusKm;
  final int? budgetPaise;
  // A calendar day in India, independent of the visitor's device time zone.
  final DateTime? date;
  final String? style;
  final Map<String, Object> preferences;

  Map<String, Object> encode() => {
    ...preferences,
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
    required this.id,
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

  final String id;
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

/// One package read again from the server, with the facts a guest may see.
class OfferDetails {
  const OfferDetails({
    required this.offer,
    required this.openings,
    this.about,
    this.portfolio = const [],
    this.reviews = const [],
    this.rating,
    this.count = 0,
    this.languages = const [],
    this.experienceYears,
  });

  final Offer offer;
  final List<DateTime> openings;
  final String? about;
  final List<String> portfolio;
  final List<({int stars, String body})> reviews;
  final double? rating;
  final int count;
  final List<String> languages;
  final int? experienceYears;
}

typedef Cursor = ({String id, int distanceM});
typedef SearchPage = ({List<Offer> items, Cursor? after});

abstract interface class OfferSearch {
  Future<SearchPage> find(Criteria criteria, {Cursor? after});

  /// Throws [SearchIssue.withdrawn] when the package is no longer offered.
  Future<OfferDetails> details(Criteria criteria, String id);
}

enum SearchIssue implements Exception {
  connection,
  unavailable,
  input,
  configuration,
  withdrawn,
}
