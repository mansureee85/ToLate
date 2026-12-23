import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../../../core/constants/app_colors.dart';
import '../../../../../core/utils/currency_formatter.dart';
import '../../../../../shared/models/transaction_model.dart';

class ExpenseDayTableCard extends StatelessWidget {
  final List<TransactionModel> dayExpenses;
  final void Function(TransactionModel) onDelete;

  const ExpenseDayTableCard({
    super.key,
    required this.dayExpenses,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final dayDate = dayExpenses.first.date;
    final dayTitle = DateFormat('dd MMM yyyy, EEEE').format(dayDate);
    final dayTotal = dayExpenses.fold(0.0, (sum, e) => sum + e.amount);

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 6),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      elevation: 1,
      color: Colors.white,
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Day Header
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            color: const Color(0xFFF1F5F9),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Icon(Icons.calendar_today, size: 15, color: AppColors.primary),
                    const SizedBox(width: 8),
                    Text(
                      dayTitle,
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF1E293B)),
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.expenseRed.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    'দিনের মোট: ${CurrencyFormatter.format(dayTotal)}',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: AppColors.expenseRed),
                  ),
                ),
              ],
            ),
          ),
          // Column Headers
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
            color: Colors.grey.shade50,
            child: const Row(
              children: [
                Expanded(
                  flex: 5,
                  child: Text('বিবরণ / কার জন্য', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11, color: AppColors.textSecondary)),
                ),
                Expanded(
                  flex: 3,
                  child: Text('মাধ্যম', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11, color: AppColors.textSecondary)),
                ),
                Expanded(
                  flex: 3,
                  child: Text('পরিমাণ', textAlign: TextAlign.right, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11, color: AppColors.textSecondary)),
                ),
                SizedBox(width: 36),
              ],
            ),
          ),
          const Divider(height: 1, color: Color(0xFFE2E8F0)),
          // Table Rows
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: dayExpenses.length,
            separatorBuilder: (context, index) => Divider(height: 1, color: Colors.grey.shade100, indent: 14, endIndent: 14),
            itemBuilder: (context, idx) {
              final e = dayExpenses[idx];
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      flex: 5,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            e.item ?? e.category ?? 'Expense',
                            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: Color(0xFF0F172A)),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 3),
                          Row(
                            children: [
                              if (e.forWhom != null)
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                                  decoration: BoxDecoration(
                                    color: AppColors.primary.withOpacity(0.08),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Text(
                                    e.forWhom!,
                                    style: const TextStyle(fontSize: 10.5, color: AppColors.primary, fontWeight: FontWeight.w600),
                                  ),
                                ),
                              if (e.note != null && e.note!.isNotEmpty) ...[
                                const SizedBox(width: 4),
                                Expanded(
                                  child: Text(
                                    e.note!,
                                    style: const TextStyle(fontSize: 10, color: AppColors.textSecondary),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      flex: 3,
                      child: Text(
                        e.paidBy,
                        style: TextStyle(fontSize: 11.5, color: Colors.grey.shade700),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Expanded(
                      flex: 3,
                      child: Text(
                        CurrencyFormatter.format(e.amount),
                        textAlign: TextAlign.right,
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5, color: AppColors.expenseRed),
                      ),
                    ),
                    SizedBox(
                      width: 36,
                      child: IconButton(
                        icon: const Icon(Icons.delete_outline, size: 18, color: Colors.grey),
                        onPressed: () => onDelete(e),
                        visualDensity: VisualDensity.compact,
                        padding: EdgeInsets.zero,
                        tooltip: 'মুছুন',
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

