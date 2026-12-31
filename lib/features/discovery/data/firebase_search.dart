import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../domain/search.dart';

class FirebaseSearch implements OfferSearch {
  const FirebaseSearch(
    this.endpoint, {
    this.detailsEndpoint,
    this.send = http.post,
  });
  final Uri? endpoint;
  final Uri? detailsEndpoint;
  final Future<http.Response> Function(
    Uri, {
    Map<String, String>? headers,
    Object? body,
    Encoding? encoding,
  })
  send;

  @override
  Future<SearchPage> find(Criteria criteria, {Cursor? after}) => _post(
    endpoint,
    {
      ...criteria.encode(),
      if (after != null)
        'after': {'id': after.id, 'distanceM': after.distanceM},
    },
    (data) {
      final cursor = data['after'] as Map<String, dynamic>?;
      return (
        items: [
          for (final row in data['items'] as List)
            _offer(row as Map<String, dynamic>),
        ],
        after: cursor == null
            ? null
            : (
                id: cursor['id'] as String,
                distanceM: cursor['distanceM'] as int,
              ),
      );
    },
  );

  @override
  Future<OfferDetails> details(Criteria criteria, String id) => _post(
    detailsEndpoint,
    {'category': criteria.service.id, 'area': criteria.area.name, 'id': id},
    (data) => OfferDetails(
      offer: _offer(data),
      about: data['about'] as String?,
      portfolio: (data['portfolio'] as List? ?? []).cast<String>(),
      reviews: [
        for (final r in data['reviews'] as List? ?? [])
          (stars: r['rating'] as int, body: r['body'] as String),
      ],
      rating: (data['rating'] as num?)?.toDouble(),
      count: data['count'] as int? ?? 0,
      experienceYears: data['experienceYears'] as int?,
      languages: [for (final name in data['languages'] as List) name as String],
      openings: [
        for (final start in data['openings'] as List) _instant(start as int),
      ],
    ),
  );

  Future<T> _post<T>(
    Uri? uri,
    Map<String, Object> body,
    T Function(Map<String, dynamic>) decode,
  ) async {
    if (uri == null) throw SearchIssue.configuration;
    try {
      final response = await send(
        uri,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(body),
      ).timeout(const Duration(seconds: 12));
      if (response.statusCode == 400) throw SearchIssue.input;
      if (response.statusCode == 410) throw SearchIssue.withdrawn;
      if (response.statusCode != 200) throw SearchIssue.unavailable;
      return decode(
        jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>,
      );
    } on TimeoutException {
      throw SearchIssue.connection;
    } on http.ClientException {
      throw SearchIssue.connection;
    } on FormatException {
      throw SearchIssue.unavailable;
    } on RangeError {
      throw SearchIssue.unavailable;
    } on TypeError {
      throw SearchIssue.unavailable;
    }
  }
}

DateTime _instant(int milliseconds) =>
    DateTime.fromMillisecondsSinceEpoch(milliseconds, isUtc: true);

Offer _offer(Map<String, dynamic> row) => Offer(
  id: row['id'] as String,
  name: row['name'] as String,
  style: row['style'] as String,
  distanceM: row['distanceM'] as int,
  totalPaise: row['totalPaise'] as int,
  durationMinutes: row['durationMinutes'] as int,
  inclusions: row['inclusions'] as String,
  exclusions: row['exclusions'] as String,
  deliveryDays: row['deliveryDays'] as int,
  nextStart: _instant(row['nextStart'] as int),
);
