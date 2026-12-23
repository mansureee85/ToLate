import '../../../shared/enums/transaction_type.dart';
import '../../../shared/models/transaction_model.dart';

class CropSummary {
  final String cropName;
  final double totalExpense;
  final int expenseCount;
  final Map<String, double> harvestByUnit;
  final double totalKg;
  final List<TransactionModel> entries;

  const CropSummary({
    required this.cropName,
    required this.totalExpense,
    required this.expenseCount,
    required this.harvestByUnit,
    required this.totalKg,
    required this.entries,
  });

  double? get costPerKg => (totalKg > 0 && totalExpense > 0) ? totalExpense / totalKg : null;

  String get harvestText {
    if (harvestByUnit.isEmpty) return 'ফলন এখনো হয়নি';
    return harvestByUnit.entries
        .map((e) => '${e.value % 1 == 0 ? e.value.toInt() : e.value.toStringAsFixed(1)} ${e.key}')
        .join(' + ');
  }
}

class OfficeFarmingCalculator {
  static const String expenseCategory = 'Office Farming';
  static const String harvestCategory = 'Office Farming Harvest';

  static const List<String> defaultCrops = [
    'পেঁয়াজ',
    'রসুন',
    'আদা',
    'ধনে',
    'গাজর',
    'বিট রুট',
  ];

  static const String expenseTypePrefix = 'farm_exp:';

  static const List<String> expenseTypes = [
    'বীজ / চারা',
    'সার',
    'মজুরি / লেবার',
    'কীটনাশক',
    'সেচ / পানি',
    'জমি প্রস্তুত',
    'অন্যান্য',
  ];

  static List<String> allExpenseTypes(List<String> customItems) {
    final base = expenseTypes.where((e) => e != 'অন্যান্য').toList();
    final seen = base.toSet();
    for (final c in customItems) {
      if (c.startsWith(expenseTypePrefix)) {
        final label = c.substring(expenseTypePrefix.length).trim();
        if (label.isNotEmpty && !seen.contains(label) && label != 'অন্যান্য') {
          base.add(label);
          seen.add(label);
        }
      }
    }
    base.add('অন্যান্য');
    return base;
  }

  static const List<String> harvestUnits = ['kg', 'gm', 'আঁটি', 'pcs', 'মণ'];

  static bool isFarmingTx(TransactionModel t) =>
      t.category == expenseCategory || t.category == harvestCategory;

  static List<String> allCropNames(List<TransactionModel> allTxs, List<String> customItems) {
    final names = <String>{};
    for (final c in customItems) {
      if (c.startsWith('crop:')) names.add(c.substring(5));
    }
    for (final t in allTxs) {
      if (isFarmingTx(t) && (t.subcategory?.trim().isNotEmpty ?? false)) {
        names.add(t.subcategory!.trim());
      }
    }
    return names.toList();
  }

  static List<CropSummary> summarize(List<TransactionModel> allTxs, List<String> customItems) {
    final crops = allCropNames(allTxs, customItems);
    final farmingTxs = allTxs.where(isFarmingTx).toList();
    return crops.map((crop) {
      final list = farmingTxs.where((t) => (t.subcategory ?? '').trim() == crop).toList()
        ..sort((a, b) => b.date.compareTo(a.date));
      double exp = 0;
      int expCount = 0;
      final harvestMap = <String, double>{};
      double totalKg = 0;
      for (final t in list) {
        if (t.category == expenseCategory &&
            (t.type == TransactionType.expense || t.type == TransactionType.creditCardPurchase)) {
          exp += t.amount;
          expCount++;
        } else if (t.category == harvestCategory && (t.quantity ?? 0) > 0) {
          final u = t.unit ?? 'kg';
          final q = t.quantity!;
          harvestMap[u] = (harvestMap[u] ?? 0) + q;
          if (u == 'kg') totalKg += q;
          if (u == 'gm') totalKg += q / 1000.0;
          if (u == 'মণ') totalKg += q * 40.0;
        }
      }
      return CropSummary(
        cropName: crop,
        totalExpense: exp,
        expenseCount: expCount,
        harvestByUnit: harvestMap,
        totalKg: totalKg,
        entries: list,
      );
    }).toList();
  }
}
