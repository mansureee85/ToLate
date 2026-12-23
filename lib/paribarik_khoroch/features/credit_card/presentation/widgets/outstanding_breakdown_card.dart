import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../shared/models/credit_card_model.dart';

class OutstandingBreakdownCard extends StatelessWidget {
  final CreditCardModel card;

  const OutstandingBreakdownCard({super.key, required this.card});

  @override
  Widget build(BuildContext context) {
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: AppColors.cardIndigo.withOpacity(0.3)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.pie_chart, size: 16, color: AppColors.cardIndigo),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    '${card.name} — Outstanding Breakdown',
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            _buildRow('Opening Outstanding', card.openingOutstanding, AppColors.textSecondary),
            const Divider(height: 12),
            _buildRow('Purchases Outstanding', card.purchasesOutstanding, AppColors.expenseRed),
            const Divider(height: 12),
            _buildRow('Cash Advance Outstanding', card.cashAdvanceOutstanding, Colors.purple),
            const Divider(height: 12),
            _buildRow('Payments Applied (-)', card.paymentsApplied, AppColors.incomeGreen),
            const Divider(height: 16, thickness: 1.2),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Remaining Outstanding', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                Text(
                  CurrencyFormatter.format(card.totalOutstanding),
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: AppColors.cardIndigo),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRow(String label, double amount, Color color) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
        Text(
          CurrencyFormatter.format(amount),
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: color),
        ),
      ],
    );
  }
}

