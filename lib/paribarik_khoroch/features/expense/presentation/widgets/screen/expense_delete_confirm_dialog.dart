import 'package:flutter/material.dart';
import '../../../../../core/constants/app_colors.dart';
import '../../../../../core/utils/currency_formatter.dart';
import '../../../../../core/utils/date_formatter.dart';
import '../../../../../shared/models/transaction_model.dart';

class ExpenseDeleteConfirmDialog {
  static void show(BuildContext context, TransactionModel item, Future<void> Function() onConfirmed) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Expense? / খরচ মুছে ফেলবেন?'),
        content: Text(
          'Are you sure you want to delete this expense?\n\n'
          'বিবরণ: ${item.item ?? item.category ?? "Expense"}\n'
          'পরিমাণ: ${CurrencyFormatter.format(item.amount)}\n'
          'তারিখ: ${DateFormatter.formatShortDate(item.date)}',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.expenseRed),
            onPressed: () async {
              Navigator.pop(ctx);
              await onConfirmed();
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }
}

