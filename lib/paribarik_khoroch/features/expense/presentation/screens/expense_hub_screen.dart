import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../shared/controllers/finance_provider.dart';
import '../../../../shared/enums/transaction_type.dart';
import '../../../../shared/models/transaction_model.dart';
import '../../../../shared/utils/item_visual_helper.dart';
import '../../../office/presentation/screens/office_home_screen.dart';
import '../../../office/presentation/widgets/office_3d_box_card.dart';
import '../../../permissions/presentation/widgets/office_access_guard.dart';
import '../widgets/expandable_date_section.dart';
import 'expense_entry_screen.dart';
import 'expense_overview_screen.dart';

class ExpenseHubScreen extends StatefulWidget {
  const ExpenseHubScreen({super.key});

  @override
  State<ExpenseHubScreen> createState() => _ExpenseHubScreenState();
}

class _ExpenseHubScreenState extends State<ExpenseHubScreen> {
  final Set<String> _expandedDays = {};

  String _dayKey(DateTime d) => '${d.year}-${d.month}-${d.day}';

  bool _isOfficeTx(TransactionModel t) =>
      t.isOffice ||
      t.forWhom == 'Office' ||
      t.isReimbursable ||
      (t.category?.toLowerCase().contains('office') ?? false);

  @override
  Widget build(BuildContext context) {
    final hasOffice = OfficeAccessGuard.hasOfficeAccess(context);
    if (!hasOffice) return const ExpenseOverviewScreen();

    final finance = context.watch<FinanceProvider>();
    final monthLabel = DateFormatter.formatMonthYear(finance.selectedDate);
    final monthExpenses = finance
        .getTransactions(monthKey: finance.currentMonthKey)
        .where((t) =>
            t.type == TransactionType.expense ||
            t.type == TransactionType.creditCardPurchase)
        .toList()
      ..sort((a, b) => b.date.compareTo(a.date));

    // Group by calendar day (newest day first, items within day ordered chronologically)
    final Map<String, List<TransactionModel>> byDay = {};
    for (final tx in monthExpenses) {
      byDay.putIfAbsent(_dayKey(tx.date), () => []).add(tx);
    }

    return Scaffold(
      appBar: AppBar(title: Text('খরচ • $monthLabel')),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border(top: BorderSide(color: Colors.grey.shade200)),
          ),
          child: FilledButton.icon(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ExpenseEntryScreen()),
            ),
            icon: const Icon(Icons.add, size: 20),
            label: const Text('নতুন খরচ যুক্ত করুন', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14.5)),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.expenseRed,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
        children: [
          _buildHubCard(
            context,
            title: 'অফিস খরচ (Office Expense)',
            subtitle: 'Reimbursable, Meal & Bazar, Personal ও বিস্তারিত',
            amount: finance.thisMonthOfficeExpense,
            icon: Icons.business,
            color: const Color(0xFF00897B),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const OfficeHomeScreen()),
            ),
          ),
          const SizedBox(height: 12),
          _buildHubCard(
            context,
            title: 'পারিবারিক ও ব্যক্তিগত খরচ',
            subtitle: 'Family ও প্রতিটি সদস্যের (সামিয়া, সারিয়া, সারমিন...) খরচ',
            amount: finance.thisMonthRegularExpense,
            icon: Icons.family_restroom,
            color: AppColors.expenseRed,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ExpenseOverviewScreen()),
            ),
          ),
          if (byDay.isNotEmpty) ...[
            const SizedBox(height: 18),
            Text(
              'প্রতিদিনের মোট খরচ ($monthLabel)',
              style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.bold, color: Colors.black87),
            ),
            const SizedBox(height: 10),
            ...byDay.entries.map((entry) {
              final items = entry.value;
              final dayDate = DateTime(items.first.date.year, items.first.date.month, items.first.date.day);
              final dayTotal = items.fold(0.0, (s, t) => s + t.amount);
              final key = entry.key;
              final expanded = _expandedDays.contains(key);
              return ExpandableDateSection(
                date: dayDate,
                dayTotal: dayTotal,
                expenseCount: items.length,
                isExpanded: expanded,
                onToggle: () => setState(() {
                  if (expanded) {
                    _expandedDays.remove(key);
                  } else {
                    _expandedDays.add(key);
                  }
                }),
                children: items.map((tx) => _buildDailyTxRow(context, tx, finance)).toList(),
              );
            }),
          ],
        ],
      ),
    );
  }

  Widget _buildDailyTxRow(BuildContext context, TransactionModel tx, FinanceProvider finance) {
    final isOff = _isOfficeTx(tx);
    final tagColor = isOff ? const Color(0xFF00897B) : AppColors.expenseRed;
    final tagLabel = isOff ? 'অফিস খরচ' : 'পারিবারিক খরচ';
    final title = (tx.item != null && tx.item!.trim().isNotEmpty)
        ? tx.item!.trim()
        : (tx.category ?? 'খরচ');

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => Office3dBoxCard.showDetailSheet(context, tx, finance),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              ItemVisualHelper.buildAvatar(
                item: tx.item,
                category: tx.category,
                note: tx.note,
                size: 40,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5),
                    ),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: tagColor.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: tagColor.withOpacity(0.35), width: 0.7),
                          ),
                          child: Text(
                            tagLabel,
                            style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: tagColor),
                          ),
                        ),
                        Text(
                          tx.paidBy,
                          style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                CurrencyFormatter.format(tx.amount),
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: tagColor),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHubCard(
    BuildContext context, {
    required String title,
    required String subtitle,
    required double amount,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: color.withOpacity(0.35), width: 1.2),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: color.withOpacity(0.12),
                child: Icon(icon, color: color, size: 24),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                    const SizedBox(height: 3),
                    Text(subtitle, style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary)),
                    const SizedBox(height: 8),
                    Text(
                      CurrencyFormatter.format(amount),
                      style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold, color: color),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: color),
            ],
          ),
        ),
      ),
    );
  }
}
