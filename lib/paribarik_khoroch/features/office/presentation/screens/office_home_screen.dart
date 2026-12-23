import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../app/routes/app_routes.dart';
import '../../../../core/constants/brand_colors.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../shared/controllers/finance_provider.dart';
import '../../../../shared/enums/transaction_type.dart';
import '../../domain/office_farming_calculator.dart';
import '../widgets/office_daywise_history_list.dart';
import 'office_farming_screen.dart';
import 'office_meal_screen.dart';
import 'office_personal_screen.dart';
import 'office_transport_screen.dart';

class OfficeHomeScreen extends StatelessWidget {
  const OfficeHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final finance = context.watch<FinanceProvider>();
    final currentMonthKey = DateFormatter.getMonthKey(finance.selectedDate);

    final officeTxs = finance
        .getTransactions(monthKey: currentMonthKey)
        .where((t) =>
            (t.isOffice || t.forWhom == 'Office' || t.isReimbursable || (t.category?.toLowerCase().contains('office') ?? false)) &&
            (t.type == TransactionType.expense || t.type == TransactionType.creditCardPurchase))
        .toList()
      ..sort((a, b) => b.date.compareTo(a.date));

    // 1. Reimbursable Office Expense
    final reimbursableTotal = officeTxs
        .where((t) => t.isReimbursable)
        .fold(0.0, (sum, t) => sum + t.amount);

    // 2. Office Meal & Bazar
    bool isMeal(dynamic t) =>
        t.subcategory == 'Office Meal Payment' ||
        t.subcategory == 'Office Meal Bazar' ||
        t.category == 'Office Meal' ||
        t.subcategory == 'Meal Bazar' ||
        (t.item?.toLowerCase().contains('meal') ?? false);
    final mealTotal = officeTxs.where(isMeal).fold(0.0, (sum, t) => sum + t.amount);

    // 3. Office Transport
    final transportTotal = officeTxs
        .where(OfficeTransportScreen.isOfficeTransport)
        .fold(0.0, (sum, t) => sum + t.amount);

    // 4. Office Farming
    bool isFarming(dynamic t) =>
        t.category == OfficeFarmingCalculator.expenseCategory ||
        t.category == OfficeFarmingCalculator.harvestCategory;
    final farmingTotal = officeTxs
        .where((t) => t.category == OfficeFarmingCalculator.expenseCategory)
        .fold(0.0, (sum, t) => sum + t.amount);

    // 5. Office Personal (tea, snacks, coffee — excluding reimbursable, meal, transport, farming)
    final personalTotal = officeTxs
        .where((t) =>
            !t.isReimbursable &&
            !isMeal(t) &&
            !OfficeTransportScreen.isOfficeTransport(t) &&
            !isFarming(t))
        .fold(0.0, (sum, t) => sum + t.amount);

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FB),
      appBar: AppBar(
        title: const Padding(
          padding: EdgeInsets.only(right: 44),
          child: Text('Office Management', overflow: TextOverflow.ellipsis),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Month Selector Bar
            Container(
              margin: const EdgeInsets.only(bottom: 16),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: BrandColors.divider),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    icon: const Icon(Icons.chevron_left, color: BrandColors.primary),
                    onPressed: finance.previousMonth,
                    tooltip: 'Previous month',
                  ),
                  Row(
                    children: [
                      const Icon(Icons.calendar_month, size: 18, color: BrandColors.primary),
                      const SizedBox(width: 8),
                      Text(
                        DateFormatter.formatMonthYear(finance.selectedDate).toUpperCase(),
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: BrandColors.textPrimary),
                      ),
                    ],
                  ),
                  IconButton(
                    icon: const Icon(Icons.chevron_right, color: BrandColors.primary),
                    onPressed: finance.nextMonth,
                    tooltip: 'Next month',
                  ),
                ],
              ),
            ),

            // 4 Quick Action Cards with live monthly amounts beside the icon
            Row(
              children: [
                Expanded(
                  child: _buildActionTile(
                    context,
                    title: 'Office Expense',
                    subtitle: 'Reimbursable work',
                    amount: reimbursableTotal,
                    icon: Icons.business,
                    color: BrandColors.primary,
                    onTap: () => Navigator.pushNamed(context, AppRoutes.officeExpense),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildActionTile(
                    context,
                    title: 'Office Meal',
                    subtitle: 'Meals & bazar',
                    amount: mealTotal,
                    icon: Icons.restaurant,
                    color: Colors.orange.shade700,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const OfficeMealScreen()),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _buildActionTile(
                    context,
                    title: 'Office Transport',
                    subtitle: 'অফিস যাতায়াত',
                    amount: transportTotal,
                    icon: Icons.directions_transit,
                    color: Colors.teal.shade700,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const OfficeTransportScreen()),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildActionTile(
                    context,
                    title: 'Office Personal',
                    subtitle: 'Tea, snacks, coffee',
                    amount: personalTotal,
                    icon: Icons.coffee,
                    color: Colors.brown,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const OfficePersonalScreen()),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _buildActionTile(
              context,
              title: 'অফিস কৃষি / বাগান (Office Farming)',
              subtitle: 'পেঁয়াজ, রসুন, আদা, ধনে, গাজর, বিট রুট • ডে-বাই-ডে খরচ ও ফলন',
              amount: farmingTotal,
              icon: Icons.eco,
              color: Colors.green.shade700,
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const OfficeFarmingScreen()),
              ),
            ),
            const SizedBox(height: 20),

            // Clean Day-wise Serial History
            Text(
              'অফিস খরচের হিস্ট্রি (${officeTxs.length}টি)',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: BrandColors.textPrimary),
            ),
            const SizedBox(height: 8),
            OfficeDaywiseHistoryList(transactions: officeTxs),
          ],
        ),
      ),
    );
  }

  Widget _buildActionTile(
    BuildContext context, {
    required String title,
    required String subtitle,
    required double amount,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Card(
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: BrandColors.divider),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  CircleAvatar(
                    radius: 18,
                    backgroundColor: color.withOpacity(0.12),
                    child: Icon(icon, color: color, size: 20),
                  ),
                  Flexible(
                    child: Text(
                      '৳${amount.toStringAsFixed(0)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                        color: color,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: const TextStyle(fontSize: 11, color: BrandColors.textSecondary),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
