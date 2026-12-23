import 'package:flutter/foundation.dart';
import 'expense_form_controller.dart';
import '../../data/repositories/expense_repository.dart';

class ExpenseEntryController extends ChangeNotifier {
  final ExpenseFormController formController;
  final ExpenseRepository repository;

  List<String> recentItems = [];
  List<String> recentPersons = [];
  List<String> recentCategories = [];

  ExpenseEntryController({
    required this.formController,
    required this.repository,
  });

  Future<void> loadRecents() async {
    recentItems = await repository.getRecentItems();
    recentPersons = await repository.getRecentPersons();
    recentCategories = await repository.getRecentCategories();
    notifyListeners();
  }
}

