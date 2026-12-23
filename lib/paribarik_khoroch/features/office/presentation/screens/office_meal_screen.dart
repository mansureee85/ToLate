import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../core/constants/brand_colors.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../shared/controllers/finance_provider.dart';
import '../../data/models/office_meal_model.dart';
import 'office_meal_entry_screen.dart';
import 'office_meal_bazar_entry_screen.dart';

class OfficeMealScreen extends StatefulWidget {
  const OfficeMealScreen({super.key});

  @override
  State<OfficeMealScreen> createState() => _OfficeMealScreenState();
}

class _OfficeMealScreenState extends State<OfficeMealScreen> {
  OfficeMealModel? _monthlyMeal;

  @override
  Widget build(BuildContext context) {
    final finance = context.watch<FinanceProvider>();
    final currentMonthKey = DateFormatter.getMonthKey(finance.selectedDate);

    // Fetch meal bazar transactions for current month
    final bazarExpenses = finance
        .getTransactions(monthKey: currentMonthKey)
        .where((t) => (t.forWhom == 'Office' || t.category == 'Office') && (t.subcategory == 'Office Meal' || t.category == 'Office Meal' || t.subcategory == 'Meal Bazar'))
        .toList();

    final totalBazar = bazarExpenses.fold(0.0, (sum, t) => sum + t.amount);

    // Retrieve saved monthly meal record for this month from FinanceProvider or local state
    final savedRecord = finance.mealRecords.where((m) => m.monthKey == currentMonthKey).firstOrNull;
    final mealRecord = _monthlyMeal ?? (savedRecord != null
        ? OfficeMealModel(
            id: savedRecord.id,
            month: savedRecord.monthKey,
            totalMeals: savedRecord.totalMeals.toDouble(),
            mealRate: savedRecord.mealRate,
            amountPaid: savedRecord.amountPaid,
            paidBy: 'Mansur Pocket',
            note: savedRecord.notes,
            enteredBy: finance.settings.activeUser,
          )
        : null);

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FB),
      appBar: AppBar(
        title: const Padding(
          padding: EdgeInsets.only(right: 44),
          child: Text('Office Meal Management', overflow: TextOverflow.ellipsis),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: Colors.orange.shade700,
        foregroundColor: Colors.white,
        tooltip: 'অফিস মিল / বাজার যোগ করুন',
        onPressed: () => showModalBottomSheet(
          context: context,
          shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(18))),
          builder: (ctx) => SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ListTile(
                    leading: CircleAvatar(backgroundColor: Colors.orange.shade50, child: Icon(Icons.shopping_basket, color: Colors.orange.shade700)),
                    title: const Text('অফিস মিল বাজার যোগ করুন', style: TextStyle(fontWeight: FontWeight.w600)),
                    onTap: () {
                      Navigator.pop(ctx);
                      Navigator.push(context, MaterialPageRoute(builder: (_) => const OfficeMealBazarEntryScreen()));
                    },
                  ),
                  ListTile(
                    leading: CircleAvatar(backgroundColor: Colors.teal.shade50, child: Icon(Icons.restaurant, color: Colors.teal.shade700)),
                    title: const Text('মাসিক মিল রেকর্ড / হিসাব', style: TextStyle(fontWeight: FontWeight.w600)),
                    onTap: () async {
                      Navigator.pop(ctx);
                      final updated = await Navigator.push<OfficeMealModel>(
                        context,
                        MaterialPageRoute(builder: (_) => OfficeMealEntryScreen(initialMeal: mealRecord)),
                      );
                      if (updated != null && mounted) setState(() => _monthlyMeal = updated);
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
        child: const Icon(Icons.add),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 1. Monthly Meal Summary Card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: BrandColors.divider),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Office Meal — ${DateFormatter.formatMonthYear(finance.selectedDate)}',
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                      ),
                      if (mealRecord != null)
                        IconButton(
                          icon: const Icon(Icons.edit, size: 20, color: BrandColors.primary),
                          onPressed: () async {
                            final updated = await Navigator.push<OfficeMealModel>(
                              context,
                              MaterialPageRoute(
                                builder: (_) => OfficeMealEntryScreen(initialMeal: mealRecord),
                              ),
                            );
                            if (updated != null && mounted) {
                              setState(() => _monthlyMeal = updated);
                            }
                          },
                        ),
                    ],
                  ),
                  const Divider(color: BrandColors.divider, height: 20),
                  if (mealRecord == null)
                    Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        child: Column(
                          children: [
                            Icon(Icons.restaurant_menu, size: 44, color: Colors.grey.shade400),
                            const SizedBox(height: 10),
                            const Text(
                              'No meal record for this month',
                              style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: BrandColors.textPrimary),
                            ),
                            const SizedBox(height: 4),
                            const Text(
                              'Tap below to set up meals count, meal rate, and payments.',
                              style: TextStyle(fontSize: 12, color: BrandColors.textSecondary),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 14),
                            ElevatedButton.icon(
                              icon: const Icon(Icons.add, size: 18),
                              label: const Text('Setup Monthly Meal'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: BrandColors.primary,
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                              ),
                              onPressed: () async {
                                final updated = await Navigator.push<OfficeMealModel>(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => const OfficeMealEntryScreen(),
                                  ),
                                );
                                if (updated != null && mounted) {
                                  setState(() => _monthlyMeal = updated);
                                }
                              },
                            ),
                          ],
                        ),
                      ),
                    )
                  else ...[
                    _buildStatRow('Total Meals', '${mealRecord.totalMeals.toStringAsFixed(mealRecord.totalMeals % 1 == 0 ? 0 : 1)} meals'),
                    _buildStatRow('Meal Rate', '৳${mealRecord.mealRate.toStringAsFixed(0)} / meal'),
                    _buildStatRow('Total Meal Cost', '৳${mealRecord.totalMealCost.toStringAsFixed(0)}', isBold: true),
                    const SizedBox(height: 10),
                    const Divider(color: BrandColors.divider, height: 20),
                    _buildStatRow('Amount Paid', '৳${mealRecord.amountPaid.toStringAsFixed(0)}'),
                    _buildStatRow(
                      'Outstanding',
                      '৳${mealRecord.outstanding.toStringAsFixed(0)}',
                      color: mealRecord.outstanding > 0 ? BrandColors.danger : Colors.black87,
                    ),
                    _buildStatRow(
                      'Advance',
                      '৳${mealRecord.advance.toStringAsFixed(0)}',
                      color: mealRecord.advance > 0 ? BrandColors.success : Colors.black87,
                    ),
                    const SizedBox(height: 6),
                    _buildStatRow('Payment Source', mealRecord.paidBy, color: BrandColors.textSecondary),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 16),

            // 2. Meal Bazar Expenses Card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: BrandColors.divider),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Meal Bazar Expenses',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                      ),
                      TextButton.icon(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const OfficeMealBazarEntryScreen(),
                            ),
                          );
                        },
                        icon: const Icon(Icons.add, size: 16),
                        label: const Text('Add Bazar'),
                      ),
                    ],
                  ),
                  const Divider(color: BrandColors.divider, height: 16),
                  if (bazarExpenses.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 12),
                      child: Text(
                        'No meal bazar expenses recorded this month.',
                        style: TextStyle(color: BrandColors.textSecondary, fontSize: 13),
                      ),
                    )
                  else ...[
                    ...bazarExpenses.map((t) => Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                '🛒 ${t.item ?? "Meal Grocery"} ${t.quantity != null ? "(${t.quantity} ${t.unit ?? ''})" : ""}',
                                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
                              ),
                              Text(
                                '৳${t.amount.toStringAsFixed(0)}',
                                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                              ),
                            ],
                          ),
                        )),
                    const Divider(color: BrandColors.divider, height: 20),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Total Bazar:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                        Text('৳${totalBazar.toStringAsFixed(0)}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: BrandColors.primary)),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatRow(String label, String value, {bool isBold = false, Color? color}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 13, color: BrandColors.textSecondary)),
          Text(
            value,
            style: TextStyle(
              fontSize: isBold ? 15 : 13,
              fontWeight: isBold ? FontWeight.bold : FontWeight.w600,
              color: color ?? BrandColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

