import 'package:flutter/foundation.dart';
import '../domain/models.dart';
import '../domain/search.dart';

/// Keeps the search page as it was when the person comes back to it.
class SearchState extends ChangeNotifier {
  SearchKind kind = SearchKind.jobs;
  final _queries = <SearchKind, Query>{};
  final picked = <String>{};
  Query get query => _queries[kind] ?? const Query();

  void show(SearchKind k, [Query? q]) {
    kind = k;
    if (q != null) _queries[k] = q;
    picked.clear();
    notifyListeners();
  }

  void set(Query q) {
    _queries[kind] = q;
    picked.clear();
    notifyListeners();
  }

  void pick(String id) {
    picked.contains(id) ? picked.remove(id) : picked.add(id);
    notifyListeners();
  }

  void pickAll(Iterable<String> ids) {
    picked.length == ids.length ? picked.clear() : picked.addAll(ids);
    notifyListeners();
  }

  void clearPicked() {
    picked.clear();
    notifyListeners();
  }
}
