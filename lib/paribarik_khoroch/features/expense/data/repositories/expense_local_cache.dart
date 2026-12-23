import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/expense_draft_model.dart';

class ExpenseLocalCache {
  static const _draftKey = 'expense_draft_cache';
  static const _recentItemsKey = 'expense_recent_items';
  static const _customValuesPrefix = 'expense_custom_';

  Future<void> saveDraft(ExpenseDraftModel draft) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_draftKey, jsonEncode(draft.toMap()));
  }

  Future<ExpenseDraftModel?> getDraft() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonStr = prefs.getString(_draftKey);
    if (jsonStr == null) return null;
    try {
      return ExpenseDraftModel.fromMap(jsonDecode(jsonStr));
    } catch (_) {
      return null;
    }
  }

  Future<void> clearDraft() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_draftKey);
  }

  Future<void> recordRecentItem(String item) async {
    if (item.trim().isEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    final list = prefs.getStringList(_recentItemsKey) ?? [];
    list.remove(item);
    list.insert(0, item);
    if (list.length > 20) list.removeLast();
    await prefs.setStringList(_recentItemsKey, list);
  }

  Future<List<String>> getRecentItems() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(_recentItemsKey) ?? [];
  }

  Future<void> saveCustomOtherValue(String fieldKey, String value) async {
    if (value.trim().isEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    final key = '$_customValuesPrefix$fieldKey';
    final list = prefs.getStringList(key) ?? [];
    if (!list.contains(value.trim())) {
      list.insert(0, value.trim());
      await prefs.setStringList(key, list);
    }
  }

  Future<List<String>> getCustomOtherValues(String fieldKey) async {
    final prefs = await SharedPreferences.getInstance();
    final key = '$_customValuesPrefix$fieldKey';
    return prefs.getStringList(key) ?? [];
  }
}
