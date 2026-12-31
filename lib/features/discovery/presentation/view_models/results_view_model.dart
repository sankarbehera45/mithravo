import '../../../../core/view_model.dart';
import '../../domain/search.dart';

enum SessionOrder {
  distance('Nearest'),
  price('Lowest price'),
  time('Soonest');

  const SessionOrder(this.label);
  final String label;

  int compare(Offer a, Offer b) {
    final difference = switch (this) {
      distance => a.distanceM.compareTo(b.distanceM),
      price => a.totalPaise.compareTo(b.totalPaise),
      time => a.nextStart.compareTo(b.nextStart),
    };
    return difference != 0 ? difference : a.id.compareTo(b.id);
  }
}

class ResultsViewModel extends ViewModel {
  ResultsViewModel(this._search, this.criteria);
  final OfferSearch _search;
  final Criteria criteria;

  final _items = <Offer>[];
  Cursor? _after;
  bool _loading = false;
  SearchIssue? _issue;

  SessionOrder _order = SessionOrder.distance;
  SessionOrder get order => _order;
  void sort(SessionOrder value) {
    if (hasMore || loading || value == _order) return;
    update(() {
      _order = value;
      _items.sort(value.compare);
    });
  }

  List<Offer> get items => List.unmodifiable(_items);
  bool get loading => _loading;
  bool get hasMore => _after != null;
  SearchIssue? get issue => _issue;

  /// Loads the first page, the next page, or retries the one that failed.
  Future<void> load() async {
    if (_loading) return;
    update(() {
      _loading = true;
      _issue = null;
    });
    try {
      final page = await _search.find(criteria, after: _after);
      update(() {
        _items.addAll(page.items);
        _after = page.after;
      });
    } on SearchIssue catch (issue) {
      update(() => _issue = issue);
    } finally {
      update(() => _loading = false);
    }
  }

  void remove(Offer offer) => update(() => _items.remove(offer));
}
