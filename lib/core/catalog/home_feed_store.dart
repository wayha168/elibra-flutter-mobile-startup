import 'package:elibra_app/data/api/user_api.dart';
import 'package:elibra_app/data/models/models.dart';
import 'package:flutter/foundation.dart';

/// Parallel home feeds from recommendations / popular / top-selling APIs.
class HomeFeedStore extends ChangeNotifier {
  HomeFeedStore._();
  static final HomeFeedStore instance = HomeFeedStore._();

  List<Book> _recommended = const [];
  List<Book> _popular = const [];
  List<Book> _topSelling = const [];
  bool _loading = false;
  bool _loaded = false;
  String? _error;

  List<Book> get recommended => _recommended;
  List<Book> get popular => _popular;
  List<Book> get topSelling => _topSelling;
  bool get loading => _loading;
  bool get loaded => _loaded;
  String? get error => _error;

  Future<void> load({bool force = false}) async {
    if (_loading) return;
    if (_loaded && !force) return;

    _loading = true;
    _error = null;
    notifyListeners();

    try {
      final feed = CatalogFeedApi.instance;
      final results = await Future.wait([
        feed.fetchRecommendations(limit: 12),
        feed.fetchPopular(limit: 12),
        feed.searchTopSelling(limit: 10),
      ]);
      _recommended = results[0];
      _popular = results[1];
      _topSelling = results[2];
      _loaded = true;
    } catch (e) {
      _error = e.toString();
    } finally {
      _loading = false;
      notifyListeners();
    }
  }
}
