import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:mithravo/features/discovery/data/firebase_search.dart';
import 'package:mithravo/features/discovery/domain/search.dart';
import 'package:mithravo/features/location/domain/locality.dart';

void main() {
  test('area suggestion tolerates nearby readings but rejects poor or distant fixes', () {
    expect(Locality.suggest(17.44, 78.35, 100), Locality.gachibowli);
    expect(Locality.suggest(17.45, 78.39, 100), Locality.madhapur);
    expect(Locality.suggest(17.45, 78.39, 2500), isNull);
    expect(Locality.suggest(20, 80, 50), isNull);
    expect(Locality.suggest(double.nan, 0, 5), isNull);
  });

  test('India currency, day boundary and no raw coordinates in request', () {
    expect(price(12345600), '₹1,23,456');
    expect(indiaTime(DateTime.utc(2027, 1, 1, 19)).day, 2);
    expect(
      Criteria(
        area: Locality.madhapur,
        budgetPaise: 200000,
        date: DateTime(2027, 1, 2),
      ).encode(),
      {
        'area': 'madhapur',
        'category': 'photography',
        'radiusKm': 5,
        'date': '2027-01-02',
        'budgetPaise': 200000,
      },
    );
  });

  const criteria = Criteria(area: Locality.gachibowli);
  final uri = Uri.https('example.invalid', '/search');
  test(
    'non-success and malformed replies are never shown as zero results',
    () async {
      for (final reply in [
        http.Response('unavailable', 503),
        http.Response('{}', 200),
      ]) {
        final api = FirebaseSearch(
          uri,
          send: (url, {headers, body, encoding}) async => reply,
        );
        await expectLater(api.find(criteria), throwsA(SearchIssue.unavailable));
      }
      await expectLater(
        const FirebaseSearch(null).find(criteria),
        throwsA(SearchIssue.configuration),
      );
    },
  );

  test('pagination includes only the last server cursor', () async {
    final api = FirebaseSearch(
      uri,
      send: (url, {headers, body, encoding}) async {
        expect(jsonDecode(body as String)['after'], {
          'id': 'q1',
          'distanceM': 2500,
        });
        return http.Response('{"items":[],"after":null}', 200);
      },
    );
    final page = await api.find(criteria, after: (id: 'q1', distanceM: 2500));
    expect(page.after, isNull);
  });
}
