import 'package:flutter/material.dart';
import 'this_month_summary_card.dart';

/// Alias for ThisMonthSummaryCard to support alternate naming conventions
class ThisMonthActivityCard extends StatelessWidget {
  final double income;
  final double expense;
  final double loanPayment;
  final double cardPayment;
  final double reimbursementReceived;
  final double officeExpense;
  final VoidCallback? onOfficeTap;
  final bool showOffice;

  const ThisMonthActivityCard({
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
    return ThisMonthSummaryCard(
      income: income,
      expense: expense,
      loanPayment: loanPayment,
      cardPayment: cardPayment,
      reimbursementReceived: reimbursementReceived,
      officeExpense: officeExpense,
      onOfficeTap: onOfficeTap,
      showOffice: showOffice,
    );
  }
}

