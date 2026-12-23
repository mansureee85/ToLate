import 'package:flutter/material.dart';
import '../../../../../core/constants/brand_colors.dart';
import '../../utils/expense_formatter.dart';

class ItemTransactionsSummaryHeader extends StatelessWidget {
  final double total;
  final int count;

  const ItemTransactionsSummaryHeader({
    super.key,
    required this.total,
    required this.count,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          color: Colors.white,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Text(
                    'Total: ',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: BrandColors.textSecondary,
                    ),
                  ),
                  Text(
                    ExpenseFormatter.formatCurrency(total),
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: BrandColors.textPrimary,
                    ),
                  ),
                ],
              ),
              Text(
                '($count ${count == 1 ? "transaction" : "transactions"})',
                style: const TextStyle(fontSize: 13, color: BrandColors.textSecondary),
              ),
            ],
          ),
        ),
        const Divider(height: 1, color: BrandColors.divider),
      ],
    );
  }
}

