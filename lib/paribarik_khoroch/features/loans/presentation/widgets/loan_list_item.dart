import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../shared/models/loan_model.dart';

class LoanListItem extends StatelessWidget {
  final LoanModel loan;
  final VoidCallback onRepay;
  final VoidCallback? onConfigure;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  const LoanListItem({
    super.key,
    required this.loan,
    required this.onRepay,
    this.onConfigure,
    this.onEdit,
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
                        backgroundColor: AppColors.liabilityPurple.withOpacity(0.12),
                        child: const Icon(Icons.account_balance, color: AppColors.liabilityPurple, size: 18),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              loan.lender,
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                            ),
                            Text(
                              loan.loanType,
                              style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                            ),
                            if (loan.notes != null &&
                                loan.notes!.trim().isNotEmpty &&
                                !loan.notes!.trim().startsWith('Voice entry:'))
                              Padding(
                                padding: const EdgeInsets.only(top: 3),
                                child: Text(
                                  'কারণ: ${loan.notes!.trim()}',
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.liabilityPurple,
                                  ),
                                ),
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
                      CurrencyFormatter.format(loan.remainingAmount),
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: AppColors.expenseRed),
                    ),
                    const Text('Remaining', style: TextStyle(fontSize: 10, color: AppColors.textSecondary)),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              spacing: 8,
              runSpacing: 4,
              children: [
                Text(
                  loan.hasInstallmentSchedule
                      ? 'মূল লোন: ${CurrencyFormatter.format(loan.originalAmount)} | পরিশোধিত (${loan.paidInstallmentsCount}/${loan.totalInstallments}): ${CurrencyFormatter.format(loan.totalPaidSoFar)}'
                      : 'Total Loan: ${CurrencyFormatter.format(loan.originalAmount)} | Paid: ${CurrencyFormatter.format(loan.paidAmount)}',
                  style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                ),
                if (loan.hasInstallmentSchedule)
                  Text(
                    'সর্বমোট (${loan.totalInstallments}টি): ${CurrencyFormatter.format(loan.totalPayableWithInterest)} • সুদ: ${CurrencyFormatter.format(loan.totalInterest)} • বাকি: ${loan.remainingInstallmentsCount}টি',
                    style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.liabilityPurple),
                  ),
                if (loan.startDate != null)
                  Text(
                    '${loan.hasInstallmentSchedule ? 'প্রথম কিস্তি' : 'তারিখ'}: ${DateFormatter.formatShortDate(loan.startDate!)}${loan.lastInstallmentDate != null ? ' • শেষ: ${DateFormatter.formatShortDate(loan.lastInstallmentDate!)}' : ''}',
                    style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                  ),
                if (loan.tenure != null && loan.tenure!.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                    decoration: BoxDecoration(
                      color: AppColors.liabilityPurple.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      'Duration: ${loan.tenure}',
                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.liabilityPurple),
                    ),
                  ),
                if (loan.isRecurring)
                  Text(
                    'Installment: ${CurrencyFormatter.format(loan.monthlyInstallment)}/mo',
                    style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.liabilityPurple),
                  ),
              ],
            ),
            const Divider(height: 16),
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                if (onEdit != null)
                  IconButton(
                    onPressed: onEdit,
                    icon: const Icon(Icons.edit_outlined, color: AppColors.primary, size: 20),
                    tooltip: 'Edit Loan',
                    visualDensity: VisualDensity.compact,
                  ),
                if (onDelete != null)
                  IconButton(
                    onPressed: onDelete,
                    icon: const Icon(Icons.delete_outline, color: Colors.redAccent, size: 20),
                    tooltip: 'Delete Loan',
                    visualDensity: VisualDensity.compact,
                  ),
                const Spacer(),
                Flexible(
                  child: Wrap(
                    alignment: WrapAlignment.end,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      if (loan.isRecurring && onConfigure != null)
                        TextButton.icon(
                          onPressed: onConfigure,
                          icon: const Icon(Icons.settings, size: 14),
                          label: const Text('Auto-Deduction', style: TextStyle(fontSize: 11)),
                          style: TextButton.styleFrom(
                            visualDensity: VisualDensity.compact,
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 0),
                          ),
                        ),
                      FilledButton.tonal(
                        onPressed: onRepay,
                        style: FilledButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 0),
                        ),
                        child: const Text('Make Payment', style: TextStyle(fontSize: 11)),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

