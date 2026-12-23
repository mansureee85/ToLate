import '../controllers/finance_provider.dart';

class CustomDropdownHelper {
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
}
