import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/currency_formatter.dart';

class ThisMonthSummaryCard extends StatelessWidget {
  final double income;
  final double expense;
  final double loanPayment;
  final double cardPayment;
  final double reimbursementReceived;
  final double officeExpense;
  final VoidCallback? onOfficeTap;
  final bool showOffice;

  const ThisMonthSummaryCard({
    super.key,
    required this.income,
    required this.expense,
    required this.loanPayment,
    required this.cardPayment,
    required this.reimbursementReceived,
    this.officeExpense = 0.0,
    this.onOfficeTap,
    this.showOffice = true,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.calendar_month_outlined, size: 20, color: AppColors.primary),
                SizedBox(width: 8),
                Text(
                  'This Month Activity',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 14),
            _buildItem('Loan Payment', loanPayment, AppColors.liabilityPurple),
            _buildItem('Card Payment', cardPayment, AppColors.cardIndigo),
            if (showOffice)
              _buildItem('Reimbursement Received', reimbursementReceived, AppColors.secondary),
          ],
        ),
      ),
    );
  }

  Widget _buildItem(String label, double amount, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
              const SizedBox(width: 8),
              Text(label, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
            ],
          ),
          Text(
            CurrencyFormatter.format(amount),
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}
