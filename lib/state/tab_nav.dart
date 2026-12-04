import 'package:flutter/foundation.dart';

/// Lets any screen switch the main navigation tab.
class TabNav extends ChangeNotifier {
  int index = 0;
  String? _campusSearchQuery;

  void go(int i) {
    if (i == index) return;
    index = i;
    notifyListeners();
  }

  void searchCampus(String query) {
    index = 4;
    _campusSearchQuery = query.trim();
    notifyListeners();
  }

  String? takeCampusSearchQuery() {
    final query = _campusSearchQuery;
    _campusSearchQuery = null;
    return query;
  }
}
