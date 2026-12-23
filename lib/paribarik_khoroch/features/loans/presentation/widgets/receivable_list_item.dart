import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../shared/models/receivable_model.dart';
import 'loan_payment_history_sheet.dart';

class ReceivableListItem extends StatelessWidget {
  final ReceivableModel receivable;
  final VoidCallback onReceive;
  final VoidCallback? onDelete;

  const ReceivableListItem({
    super.key,
    required this.receivable,
    required this.onReceive,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 4),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 16,
                        backgroundColor: AppColors.secondary.withOpacity(0.12),
                        child: const Icon(Icons.handshake, color: AppColors.secondary, size: 18),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              receivable.personName,
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                            ),
                            Text(
                              receivable.purpose ?? 'Lent money',
                              style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      CurrencyFormatter.format(receivable.remainingAmount),
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: AppColors.secondary),
                    ),
                    const Text('Receivable', style: TextStyle(fontSize: 10, color: AppColors.textSecondary)),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Given: ${DateFormatter.formatShortDate(receivable.date)} | Total: ${CurrencyFormatter.format(receivable.originalAmount)} | Received: ${CurrencyFormatter.format(receivable.receivedAmount)}',
              style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
            ),
            const Divider(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (onDelete != null)
                      IconButton(
                        onPressed: onDelete,
                        icon: const Icon(Icons.delete_outline, color: Colors.redAccent, size: 20),
                        tooltip: 'Delete Receivable',
                      ),
                    TextButton.icon(
                      onPressed: () => LoanPaymentHistorySheet.showForReceivable(context, receivable),
                      icon: const Icon(Icons.history, size: 16),
                      label: const Text('হিস্টোরি', style: TextStyle(fontSize: 12)),
                      style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
                    ),
                  ],
                ),
                FilledButton.tonal(
                  onPressed: onReceive,
                  style: FilledButton.styleFrom(visualDensity: VisualDensity.compact),
                  child: const Text('Receive Repayment', style: TextStyle(fontSize: 12)),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

