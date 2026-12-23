import 'package:flutter/foundation.dart';

class ExpenseFilterController extends ChangeNotifier {
  String _selectedFilter = 'All';

  String get selectedFilter => _selectedFilter;

  void setFilter(String filter) {
    if (_selectedFilter != filter) {
      _selectedFilter = filter;
      notifyListeners();
    }
  }

  void reset() {
    _selectedFilter = 'All';
    notifyListeners();
  }
}

