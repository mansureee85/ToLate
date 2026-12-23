import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../shared/controllers/finance_provider.dart';
import '../../../../shared/enums/transaction_type.dart';
import '../../../permissions/presentation/widgets/office_access_guard.dart';

class PersonComparisonScreen extends StatelessWidget {
  const PersonComparisonScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final finance = context.watch<FinanceProvider>();
    final hasOffice = OfficeAccessGuard.hasOfficeAccess(context);

    final currentExpenses = finance
        .getTransactions()
        .where((t) => t.type == TransactionType.expense || t.type == TransactionType.creditCardPurchase)
        .where((t) => hasOffice || (!t.isOffice && t.forWhom != 'Office'))
        .toList();

    final prevMonth = DateTime(finance.selectedDate.year, finance.selectedDate.month - 1, 1);
    final prevMonthKey = DateFormatter.getMonthKey(prevMonth);
    final prevExpenses = finance
        .getTransactions(monthKey: prevMonthKey)
        .where((t) => t.type == TransactionType.expense || t.type == TransactionType.creditCardPurchase)
        .where((t) => hasOffice || (!t.isOffice && t.forWhom != 'Office'))
        .toList();

    final familyMembers = finance.familyMembers.map((m) => m.name).toList();
    final allPeople = [...familyMembers, 'Family', if (hasOffice) 'Office', 'Other'];

    final Map<String, double> currentPersonMap = {};
    for (final t in currentExpenses) {
      final p = t.forWhom ?? 'Family';
      currentPersonMap[p] = (currentPersonMap[p] ?? 0.0) + t.amount;
    }

    final Map<String, double> prevPersonMap = {};
    for (final t in prevExpenses) {
      final p = t.forWhom ?? 'Family';
      prevPersonMap[p] = (prevPersonMap[p] ?? 0.0) + t.amount;
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Person-wise Comparison (Section 37)')),
      body: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: allPeople.length,
        itemBuilder: (context, index) {
          final person = allPeople[index];
          final current = currentPersonMap[person] ?? 0.0;
          final prev = prevPersonMap[person] ?? 0.0;
          final diff = current - prev;

          return Card(
            margin: const EdgeInsets.symmetric(vertical: 4),
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: AppColors.primary.withOpacity(0.1),
                child: const Icon(Icons.person, color: AppColors.primary, size: 20),
              ),
              title: Text(person, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
              subtitle: Text(
                'Previous Month: ${CurrencyFormatter.format(prev)}',
                style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
              ),
              trailing: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    CurrencyFormatter.format(current),
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                  ),
                  Text(
                    diff == 0
                        ? 'Same'
                        : '${diff > 0 ? "↑ +" : "↓ -"}${CurrencyFormatter.format(diff.abs())}',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: diff > 0 ? AppColors.expenseRed : (diff < 0 ? AppColors.incomeGreen : Colors.grey),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

