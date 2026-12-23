import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../shared/models/transaction_model.dart';

class ProfileExpenseListTile extends StatelessWidget {
  final TransactionModel transaction;
  final VoidCallback onTap;

  const ProfileExpenseListTile({
    super.key,
    required this.transaction,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0.8,
      margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      child: ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        leading: CircleAvatar(
          radius: 18,
          backgroundColor: AppColors.primary.withOpacity(0.08),
          child: const Icon(Icons.shopping_bag_outlined, color: AppColors.primary, size: 18),
        ),
        title: Text(
          transaction.item ?? transaction.category ?? 'Expense',
          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5),
        ),
        subtitle: Text(
          '${DateFormatter.formatShortDate(transaction.date)} • ${transaction.paidBy}',
          style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
        ),
        trailing: Text(
          CurrencyFormatter.format(transaction.amount),
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5, color: AppColors.expenseRed),
        ),
      ),
    );
  }
}

