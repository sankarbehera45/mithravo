import '../../../../core/view_model.dart';
import '../../domain/search.dart';

class ResultsViewModel extends ViewModel {
  ResultsViewModel(this._search, this.criteria);
  final OfferSearch _search;
  final Criteria criteria;

  final _items = <Offer>[];
  Cursor? _after;
  bool _loading = false;
  SearchIssue? _issue;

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
