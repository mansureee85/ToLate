import 'package:flutter/material.dart';
import '../../../../../core/constants/brand_colors.dart';
import '../../../data/models/expense_model.dart';
import '../../utils/expense_formatter.dart';
import '../category_icon.dart';
import '../person_tag.dart';

class ItemTransactionCard extends StatelessWidget {
  final ExpenseModel expense;
  final VoidCallback onTap;

  const ItemTransactionCard({
    super.key,
    required this.expense,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: BrandColors.divider),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CategoryIcon(category: expense.effectiveCategory, size: 32),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    expense.effectiveItem,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: BrandColors.textPrimary,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  ExpenseFormatter.formatCurrency(expense.amount),
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: BrandColors.textPrimary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Text(
                  '${expense.effectiveCategory} • ',
                  style: const TextStyle(fontSize: 12, color: BrandColors.textSecondary),
                ),
                PersonTag(personName: expense.effectiveForWhom),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  expense.effectivePaidBy,
                  style: const TextStyle(fontSize: 12, color: BrandColors.textTertiary),
                ),
                Text(
                  ExpenseFormatter.formatShortDate(expense.date),
                  style: const TextStyle(fontSize: 12, color: BrandColors.textTertiary),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

