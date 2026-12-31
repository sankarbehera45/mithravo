import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../domain/search.dart';

class FirebaseSearch implements OfferSearch {
  const FirebaseSearch(this.endpoint, {this.send = http.post});
  final Uri? endpoint;
  final Future<http.Response> Function(
    Uri, {
    Map<String, String>? headers,
    Object? body,
    Encoding? encoding,
  })
  send;

  @override
  Future<SearchPage> find(Criteria criteria, {Cursor? after}) async {
    final uri = endpoint;
    if (uri == null) throw SearchIssue.configuration;
    try {
      final response = await send(
        uri,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          ...criteria.encode(),
          if (after != null)
            'after': {'id': after.id, 'distanceM': after.distanceM},
        }),
      ).timeout(const Duration(seconds: 12));
      if (response.statusCode == 400) throw SearchIssue.input;
      if (response.statusCode != 200) throw SearchIssue.unavailable;
      final data =
          jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
      final cursor = data['after'] as Map<String, dynamic>?;
      return (
        items: (data['items'] as List)
            .cast<Map<String, dynamic>>()
            .map(
              (row) => Offer(
                name: row['name'] as String,
                style: row['style'] as String,
                distanceM: row['distanceM'] as int,
                totalPaise: row['totalPaise'] as int,
                durationMinutes: row['durationMinutes'] as int,
                inclusions: row['inclusions'] as String,
                exclusions: row['exclusions'] as String,
                deliveryDays: row['deliveryDays'] as int,
                nextStart: DateTime.fromMillisecondsSinceEpoch(
                  row['nextStart'] as int,
                  isUtc: true,
                ),
              ),
            )
            .toList(),
        after: cursor == null
            ? null
            : (
                id: cursor['id'] as String,
                distanceM: cursor['distanceM'] as int,
              ),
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
