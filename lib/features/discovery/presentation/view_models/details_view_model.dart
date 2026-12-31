import '../../../../core/view_model.dart';
import '../../domain/search.dart';

class DetailsViewModel extends ViewModel {
  DetailsViewModel(this._search, this.criteria, this._tapped);
  final OfferSearch _search;
  final Criteria criteria;
  final Offer _tapped;

  OfferDetails? _details;
  SearchIssue? _issue;

  /// The tapped result fills the page until the fresh terms replace it.
  Offer get offer => _details?.offer ?? _tapped;
  OfferDetails? get details => _details;
  SearchIssue? get issue => _issue;
  bool get withdrawn => _issue == SearchIssue.withdrawn;

  Future<void> load() async {
    update(() => _issue = null);
    try {
      final details = await _search.details(criteria, _tapped.id);
      update(() => _details = details);
    } on SearchIssue catch (issue) {
      update(() => _issue = issue);
    }
  }
}
