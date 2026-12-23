import 'package:flutter/material.dart';
import '../../../../../core/constants/brand_colors.dart';
import '../../../data/models/expense_model.dart';
import '../../utils/expense_formatter.dart';
import '../category_icon.dart';

class ExpenseDetailHeader extends StatelessWidget {
  final ExpenseModel expense;

  const ExpenseDetailHeader({super.key, required this.expense});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: BrandColors.divider),
      ),
      child: Column(
        children: [
          CategoryIcon(category: expense.effectiveCategory, size: 48),
          const SizedBox(height: 12),
          Text(
            ExpenseFormatter.formatCurrency(expense.amount),
            style: const TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.bold,
              color: BrandColors.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            expense.effectiveItem,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: BrandColors.textSecondary,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
