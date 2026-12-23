import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../shared/controllers/finance_provider.dart';
import '../../../office/presentation/screens/office_home_screen.dart';
import '../../../permissions/presentation/widgets/office_access_guard.dart';
import 'expense_entry_screen.dart';
import 'expense_overview_screen.dart';

class ExpenseHubScreen extends StatelessWidget {
  const ExpenseHubScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final hasOffice = OfficeAccessGuard.hasOfficeAccess(context);
    if (!hasOffice) return const ExpenseOverviewScreen();

    final finance = context.watch<FinanceProvider>();
    final monthLabel = DateFormatter.formatMonthYear(finance.selectedDate);

    return Scaffold(
      appBar: AppBar(title: Text('খরচ • $monthLabel')),
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppColors.expenseRed,
        foregroundColor: Colors.white,
        tooltip: 'খরচ লিখুন',
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const ExpenseEntryScreen()),
        ),
        child: const Icon(Icons.add),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
        children: [
          _buildHubCard(
            context,
            title: 'অফিস খরচ (Office Expense)',
            subtitle: 'Reimbursable, Meal & Bazar, Personal ও বিস্তারিত',
            amount: finance.thisMonthOfficeExpense,
            icon: Icons.business,
            color: const Color(0xFF00897B),
            onTap: () => _openOfficeSummary(context, finance),
          ),
          const SizedBox(height: 14),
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
        ],
      ),
    );
  }

  void _openOfficeSummary(BuildContext context, FinanceProvider finance) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const OfficeHomeScreen()),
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
