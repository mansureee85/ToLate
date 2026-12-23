import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../shared/models/loan_model.dart';
import '../../../../shared/models/transaction_model.dart';
import '../screens/loan_repayment_screen.dart';

class BankLoanSummaryCard extends StatelessWidget {
  final LoanModel loan;
  final TransactionModel? currentMonthPayment;
  final VoidCallback onTap;

  const BankLoanSummaryCard({
    super.key,
    required this.loan,
    this.currentMonthPayment,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final hasSched = loan.hasInstallmentSchedule;
    final progress = hasSched ? (loan.paidInstallmentsCount / loan.totalInstallments).clamp(0.0, 1.0) : 0.0;
    final pct = (progress * 100).toStringAsFixed(0);

    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      elevation: 2.5,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: AppColors.liabilityPurple.withOpacity(0.12),
                child: const Icon(Icons.account_balance, color: AppColors.liabilityPurple, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(loan.lender, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16.5)),
                  const SizedBox(height: 2),
                  Text(
                    loan.startDate != null ? 'প্রথম কিস্তি: ${DateFormatter.formatShortDate(loan.startDate!)}' : loan.loanType,
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade700, fontWeight: FontWeight.w500),
                  ),
                ]),
              ),
              const Icon(Icons.more_vert, color: AppColors.textSecondary, size: 20),
            ]),
            if (hasSched) ...[
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: Colors.purple.shade50, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.purple.shade100)),
                child: Column(children: [
                  Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    Text('${loan.paidInstallmentsCount} / ${loan.totalInstallments} কিস্তি সম্পন্ন', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.liabilityPurple)),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(color: AppColors.liabilityPurple, borderRadius: BorderRadius.circular(20)),
                      child: Text('$pct% • বাকি ${loan.remainingInstallmentsCount}টি', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.white)),
                    ),
                  ]),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(value: progress, minHeight: 9, backgroundColor: Colors.white, color: AppColors.liabilityPurple),
                  ),
                ]),
              ),
              const SizedBox(height: 14),
              Row(children: [
                Expanded(child: _tile('মূল লোন (Principal)', CurrencyFormatter.format(loan.originalAmount), Colors.indigo)),
                const SizedBox(width: 10),
                Expanded(child: _tile('মাসিক কিস্তি (EMI)', CurrencyFormatter.format(loan.monthlyInstallment), AppColors.liabilityPurple)),
              ]),
              const SizedBox(height: 10),
              Row(children: [
                Expanded(child: _tile('মোট পরিশোধিত (${loan.paidInstallmentsCount}টি)', CurrencyFormatter.format(loan.totalPaidSoFar), AppColors.incomeGreen)),
                const SizedBox(width: 10),
                Expanded(child: _tile('আরও দিতে হবে (${loan.remainingInstallmentsCount}টি)', CurrencyFormatter.format(loan.remainingAmount), AppColors.expenseRed)),
              ]),
              const SizedBox(height: 10),
              Row(children: [
                Expanded(child: _tile('সর্বমোট (${loan.totalInstallments} কিস্তি)', CurrencyFormatter.format(loan.totalPayableWithInterest), Colors.blueGrey.shade700)),
                const SizedBox(width: 10),
                Expanded(child: _tile('মোট সুদ (Interest)', CurrencyFormatter.format(loan.totalInterest), Colors.deepOrange)),
              ]),
              if (loan.nextInstallmentDate != null || loan.lastInstallmentDate != null) ...[
                const SizedBox(height: 12),
                Row(children: [
                  if (loan.nextInstallmentDate != null) Expanded(child: _dateBox('পরবর্তী কিস্তি', loan.nextInstallmentDate!, Colors.teal)),
                  if (loan.nextInstallmentDate != null && loan.lastInstallmentDate != null) const SizedBox(width: 10),
                  if (loan.lastInstallmentDate != null) Expanded(child: _dateBox('শেষ কিস্তি', loan.lastInstallmentDate!, Colors.blueGrey)),
                ]),
              ],
              const SizedBox(height: 12),
              _currentMonthStatusBox(),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.incomeGreen,
                    padding: const EdgeInsets.symmetric(vertical: 11),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
                  ),
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => LoanRepaymentScreen(loan: loan)),
                  ),
                  icon: const Icon(Icons.payment, size: 18),
                  label: const Text('কিস্তি পরিশোধ করুন (Pay EMI)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5)),
                ),
              ),
            ],
          ]),
        ),
      ),
    );
  }

  Widget _tile(String label, String value, Color color) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 10),
        decoration: BoxDecoration(color: color.withOpacity(0.07), borderRadius: BorderRadius.circular(11), border: Border.all(color: color.withOpacity(0.22))),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: TextStyle(fontSize: 11, color: Colors.grey.shade700, fontWeight: FontWeight.w600), maxLines: 1, overflow: TextOverflow.ellipsis),
          const SizedBox(height: 4),
          Text(value, style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: color)),
        ]),
      );

  Widget _dateBox(String label, DateTime date, Color color) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
        decoration: BoxDecoration(
          color: color.withOpacity(0.08),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: color.withOpacity(0.24)),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Icon(Icons.event, size: 14, color: color),
            const SizedBox(width: 5),
            Expanded(child: Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: color), maxLines: 1, overflow: TextOverflow.ellipsis)),
          ]),
          const SizedBox(height: 4),
          Text(DateFormatter.formatShortDate(date), style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.bold, color: color)),
        ]),
      );

  Widget _currentMonthStatusBox() {
    final now = DateTime.now();
    final paid = currentMonthPayment;
    final isPaid = paid != null;
    final day = loan.deductionDayOfMonth > 0 ? loan.deductionDayOfMonth : (loan.startDate?.day ?? 8);
    final dueThisMonth = DateTime(now.year, now.month, day);
    final color = isPaid ? AppColors.incomeGreen : Colors.orange.shade800;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: color.withOpacity(0.09),
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: color.withOpacity(0.32)),
      ),
      child: Row(children: [
        Icon(isPaid ? Icons.check_circle : Icons.schedule, size: 20, color: color),
        const SizedBox(width: 10),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(
              isPaid ? 'চলতি মাসের কিস্তি পরিশোধিত' : 'চলতি মাসের কিস্তি এখনো বাকি',
              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: color),
            ),
            const SizedBox(height: 2),
            Text(
              isPaid
                  ? '${DateFormatter.formatShortDate(paid.date)} তারিখে ${CurrencyFormatter.format(paid.amount)} দেওয়া হয়েছে'
                  : 'নির্ধারিত তারিখ: ${DateFormatter.formatShortDate(dueThisMonth)} • ${CurrencyFormatter.format(loan.monthlyInstallment)}',
              style: TextStyle(fontSize: 11.5, color: Colors.grey.shade800, fontWeight: FontWeight.w500),
            ),
          ]),
        ),
      ]),
    );
  }
}
