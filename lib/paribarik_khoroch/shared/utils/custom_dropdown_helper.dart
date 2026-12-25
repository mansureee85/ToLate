import 'package:flutter/material.dart';
import '../controllers/finance_provider.dart';

class CustomDropdownHelper {
  static const String addNewOption = '+ অন্যান্য (নতুন লিখুন)';

  static List<String> options(
    FinanceProvider? finance,
    String prefix,
    List<String> base, {
    String otherLabel = 'Other',
  }) {
    final saved = <String>[];
    if (finance != null) {
      for (final raw in finance.settings.customItems) {
        if (raw.startsWith(prefix)) {
          final v = raw.substring(prefix.length).trim();
          if (v.isNotEmpty && !base.contains(v) && !saved.contains(v)) {
            saved.add(v);
          }
        }
      }
    }
    final withoutOther = base.where((e) => e != otherLabel).toList();
    final hasOther = base.contains(otherLabel);
    return [
      ...withoutOther,
      ...saved,
      if (hasOther) otherLabel,
    ];
  }

  static Future<void> save(FinanceProvider finance, String prefix, String value) async {
    final clean = value.trim();
    if (clean.isEmpty) return;
    final key = '$prefix$clean';
    if (finance.settings.customItems.contains(key)) return;
    await finance.updateSettings(
      finance.settings.copyWith(customItems: [...finance.settings.customItems, key]),
    );
  }

  /// Shows a crisp 1-field dialog to type & permanently save a custom option for any dropdown.
  static Future<String?> promptAndSave(
    BuildContext context,
    FinanceProvider finance, {
    required String prefix,
    required String title,
    required String hint,
  }) async {
    final ctrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title, style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.bold)),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          decoration: InputDecoration(
            hintText: hint,
            border: const OutlineInputBorder(),
            isDense: true,
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('বাতিল')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('সেভ করুন')),
        ],
      ),
    );
    final val = ctrl.text.trim();
    if (ok == true && val.isNotEmpty) {
      await save(finance, prefix, val);
      return val;
    }
    return null;
  }
}
