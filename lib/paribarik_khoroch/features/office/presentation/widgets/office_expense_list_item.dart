import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../shared/models/transaction_model.dart';
import '../../../../shared/enums/reimbursement_status.dart';
import '../../../../shared/utils/item_visual_helper.dart';

class OfficeExpenseListItem extends StatelessWidget {
  final TransactionModel transaction;
  final VoidCallback? onReimburse;
  final VoidCallback? onTap;

  const OfficeExpenseListItem({
    super.key,
    required this.transaction,
    this.onReimburse,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final status = transaction.reimbursementStatus;

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 4),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                ItemVisualHelper.buildAvatar(
                  item: transaction.item,
                  category: transaction.category,
                  note: transaction.note,
                  size: 38,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    transaction.item ?? transaction.subcategory ?? 'Office Expense',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  CurrencyFormatter.format(transaction.amount),
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Colors.indigo),
                ),
              ],
            ),
            const SizedBox(height: 6),
            // Section 16.0: explicitly display both enteredBy and paidBy
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Entered By: ${transaction.enteredBy}',
                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      'Paid By: ${transaction.paidBy}',
                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.primary),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${DateFormatter.formatShortDate(transaction.date)} • ${transaction.subcategory ?? 'General'}',
                  style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                ),
                if (transaction.isReimbursable)
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: status == ReimbursementStatus.settled
                              ? AppColors.incomeGreen.withOpacity(0.12)
                              : Colors.amber.shade100,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          status?.displayName ?? 'Reimbursable',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: status == ReimbursementStatus.settled ? AppColors.incomeGreen : Colors.amber.shade900,
                          ),
                        ),
                      ),
                      if (status != ReimbursementStatus.settled && onReimburse != null) ...[
                        const SizedBox(width: 8),
                        TextButton(
                          onPressed: onReimburse,
                          style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
                          child: const Text('Settle', style: TextStyle(fontSize: 12)),
                        ),
                      ],
                    ],
                  ),
              ],
            ),
          ],
        ),
        ),
      ),
    );
  }
}

