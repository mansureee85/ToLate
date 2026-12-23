import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/currency_formatter.dart';

class ItemComparisonData {
  final String itemName;
  final double currentAmount;
  final double previousAmount;

  ItemComparisonData({
    required this.itemName,
    required this.currentAmount,
    required this.previousAmount,
  });

  double get difference => currentAmount - previousAmount;
  double? get percentageChange => previousAmount > 0 ? (difference / previousAmount * 100).abs() : null;
  bool get isHigher => difference > 0;
  bool get isLower => difference < 0;
}

class ItemComparisonTable extends StatelessWidget {
  final List<ItemComparisonData> items;
  final String currentMonthLabel;
  final String previousMonthLabel;

  const ItemComparisonTable({
    super.key,
    required this.items,
    required this.currentMonthLabel,
    required this.previousMonthLabel,
  });

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(24.0),
        child: Center(child: Text('No item comparisons available for this period.')),
      );
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Item-wise Price & Spending Comparison',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
            ),
            const SizedBox(height: 10),
            Table(
              columnWidths: const {
                0: FlexColumnWidth(3),
                1: FlexColumnWidth(2),
                2: FlexColumnWidth(2),
                3: FlexColumnWidth(2.5),
              },
              children: [
                TableRow(
                  decoration: BoxDecoration(color: Colors.grey.shade100),
                  children: [
                    const Padding(padding: EdgeInsets.all(6), child: Text('Item', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11))),
                    Padding(padding: const EdgeInsets.all(6), child: Text(previousMonthLabel, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11))),
                    Padding(padding: const EdgeInsets.all(6), child: Text(currentMonthLabel, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11))),
                    const Padding(padding: EdgeInsets.all(6), child: Text('Change', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11))),
                  ],
                ),
                ...items.map((row) {
                  final diff = row.difference;
                  final pctStr = row.percentageChange != null ? ' (${row.percentageChange!.toStringAsFixed(0)}%)' : '';
                  return TableRow(
                    children: [
                      Padding(padding: const EdgeInsets.all(6), child: Text(row.itemName, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500))),
                      Padding(padding: const EdgeInsets.all(6), child: Text(CurrencyFormatter.format(row.previousAmount), style: const TextStyle(fontSize: 11))),
                      Padding(padding: const EdgeInsets.all(6), child: Text(CurrencyFormatter.format(row.currentAmount), style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold))),
                      Padding(
                        padding: const EdgeInsets.all(6),
                        child: Text(
                          diff == 0
                              ? '='
                              : '${diff > 0 ? "+" : "-"}${CurrencyFormatter.format(diff.abs())}$pctStr',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: diff > 0 ? AppColors.expenseRed : (diff < 0 ? AppColors.incomeGreen : Colors.grey),
                          ),
                        ),
                      ),
                    ],
                  );
                }),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

