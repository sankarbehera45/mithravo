import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mithravo/features/discovery/domain/search.dart';
import 'package:mithravo/features/discovery/presentation/view_models/details_view_model.dart';
import 'package:mithravo/features/discovery/presentation/view_models/results_view_model.dart';
import 'package:mithravo/features/location/domain/locality.dart';

const _criteria = Criteria(area: Locality.gachibowli);

Offer _offer(String id) => Offer(
  id: id,
  name: id,
  style: 'solo',
  distanceM: 1,
  totalPaise: 1,
  durationMinutes: 1,
  inclusions: 'a',
  exclusions: 'b',
  deliveryDays: 1,
  nextStart: DateTime.utc(2027),
);

class _Search implements OfferSearch {
  final replies = <Completer<SearchPage>>[];
  final cursors = <Cursor?>[];

  @override
  Future<SearchPage> find(Criteria criteria, {Cursor? after}) {
    cursors.add(after);
    replies.add(Completer());
    return replies.last.future;
  }

  @override
  Future<OfferDetails> details(Criteria criteria, String id) async =>
      throw SearchIssue.withdrawn;
}

void main() {
  test('results load once per tap and retry the page that failed', () async {
    final search = _Search();
    final model = ResultsViewModel(search, _criteria);
    final first = model.load();
    await model.load();
    expect(search.replies, hasLength(1));
    search.replies.last.complete((
      items: [_offer('a')],
      after: (id: 'a', distanceM: 1),
    ));
    await first;
    expect((model.loading, model.hasMore), (false, true));

    final second = model.load();
    search.replies.last.completeError(SearchIssue.connection);
    await second;
    expect(model.issue, SearchIssue.connection);
    expect(model.items, hasLength(1));

    final retry = model.load();
    expect(model.issue, isNull);
    search.replies.last.complete((items: [_offer('b')], after: null));
    await retry;
    expect(search.cursors.map((c) => c?.id), [null, 'a', 'a']);
    expect(model.items.map((o) => o.id), ['a', 'b']);
    expect(model.hasMore, isFalse);
  });

  test('a reply after the screen closed is ignored', () async {
    final search = _Search();
    final model = ResultsViewModel(search, _criteria);
    final load = model.load();
    model.dispose();
    search.replies.last.complete((items: [_offer('a')], after: null));
    await load;
    expect(model.items, isEmpty);
  });

  test('withdrawn details keep the tapped offer for the message', () async {
    final model = DetailsViewModel(_Search(), _criteria, _offer('a'));
    await model.load();
    expect(model.withdrawn, isTrue);
    expect(model.offer.name, 'a');
  });
}
