import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../app/routes/app_routes.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../shared/controllers/finance_provider.dart';
import '../../../credit_card/presentation/screens/card_payment_screen.dart';
import '../../../credit_card/presentation/screens/cash_advance_screen.dart';
import '../../../credit_card/presentation/screens/credit_cards_screen.dart';
import '../../../expense/presentation/screens/expense_entry_screen.dart';
import '../../../office/presentation/screens/office_farming_screen.dart';
import '../../../permissions/presentation/widgets/office_access_guard.dart';
import '../widgets/sms_paste_dialog.dart';

class SmartAddSheet extends StatelessWidget {
  const SmartAddSheet({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Smart Add — Quick Actions', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(context)),
              ],
            ),
            const SizedBox(height: 12),
            const Text('Manual Entries', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.textSecondary)),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(child: _tile(context, title: 'Expense', icon: Icons.remove_circle_outline, color: AppColors.expenseRed, route: AppRoutes.addExpense)),
                const SizedBox(width: 8),
                Expanded(child: _tile(context, title: 'Income', icon: Icons.add_circle_outline, color: AppColors.incomeGreen, route: AppRoutes.addIncome)),
                if (OfficeAccessGuard.hasOfficeAccess(context)) ...[
                  const SizedBox(width: 8),
                  Expanded(child: _tile(context, title: 'Office', icon: Icons.business, color: Colors.indigo, onTap: () => _showOfficeManualPicker(context))),
                ],
              ],
            ),
            const SizedBox(height: 12),
            const Text('Movements & Banking', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.textSecondary)),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(child: _tile(context, title: 'Withdrawal', icon: Icons.atm, color: AppColors.balanceBlue, route: AppRoutes.withdrawal)),
                const SizedBox(width: 8),
                Expanded(child: _tile(context, title: 'Transfer', icon: Icons.swap_horiz, color: Colors.teal, route: AppRoutes.transfer)),
              ],
            ),
            const SizedBox(height: 12),
            const Text('Debts & Cards', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.textSecondary)),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(child: _tile(context, title: 'Add Loan', icon: Icons.account_balance, color: AppColors.liabilityPurple, route: AppRoutes.addLoan)),
                const SizedBox(width: 8),
                Expanded(child: _tile(context, title: 'Credit Cards', icon: Icons.credit_card, color: AppColors.cardIndigo, onTap: () => _showCardManualPicker(context))),
                const SizedBox(width: 8),
                Expanded(child: _tile(context, title: 'Voice Entry', icon: Icons.mic, color: Colors.deepOrange, route: AppRoutes.voiceEntry)),
              ],
            ),
            const SizedBox(height: 12),
            const Text('AI & Statement Scanners', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.textSecondary)),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(child: _tile(context, title: 'Scan Receipt', icon: Icons.document_scanner, color: Colors.amber.shade900, route: AppRoutes.scanReceipt)),
                const SizedBox(width: 8),
                Expanded(child: _tile(context, title: 'Upload Statement', icon: Icons.upload_file, color: Colors.blueGrey, route: AppRoutes.statementUpload)),
                const SizedBox(width: 8),
                Expanded(child: _tile(context, title: 'SMS Paste AI', icon: Icons.sms_outlined, color: Colors.deepPurple, onTap: () => SmsPasteDialog.show(context))),
              ],
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  void _showOfficeManualPicker(BuildContext context) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(18))),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('অফিসের কোন খরচ লিখবেন?', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15.5)),
              const SizedBox(height: 10),
              ListTile(
                leading: const CircleAvatar(backgroundColor: Color(0xFFE8EAF6), child: Icon(Icons.receipt_long, color: Colors.indigo, size: 20)),
                title: const Text('অফিস এক্সপেন্স (Reimbursable)', style: TextStyle(fontWeight: FontWeight.w600)),
                onTap: () { Navigator.pop(ctx); Navigator.pushNamed(context, AppRoutes.addOfficeExpense); },
              ),
              ListTile(
                leading: const CircleAvatar(backgroundColor: Color(0xFFFFF3E0), child: Icon(Icons.restaurant, color: Colors.deepOrange, size: 20)),
                title: const Text('অফিস মিল / বাজার', style: TextStyle(fontWeight: FontWeight.w600)),
                onTap: () { Navigator.pop(ctx); Navigator.pushNamed(context, AppRoutes.addMeal); },
              ),
              ListTile(
                leading: const CircleAvatar(backgroundColor: Color(0xFFE0F2F1), child: Icon(Icons.directions_bus, color: Colors.teal, size: 20)),
                title: const Text('অফিস ট্রান্সপোর্ট', style: TextStyle(fontWeight: FontWeight.w600)),
                onTap: () { Navigator.pop(ctx); Navigator.pushNamed(context, AppRoutes.addTransport); },
              ),
              ListTile(
                leading: const CircleAvatar(backgroundColor: Color(0xFFF3E5F5), child: Icon(Icons.coffee, color: Colors.purple, size: 20)),
                title: const Text('অফিস পার্সোনাল', style: TextStyle(fontWeight: FontWeight.w600)),
                onTap: () {
                  Navigator.pop(ctx);
                  Navigator.push(context, MaterialPageRoute(builder: (_) => const ExpenseEntryScreen(initialForWhom: 'Office', initialCategory: 'Office Personal')));
                },
              ),
              ListTile(
                leading: const CircleAvatar(backgroundColor: Color(0xFFE8F5E9), child: Icon(Icons.agriculture, color: Colors.green, size: 20)),
                title: const Text('অফিস কৃষি / বাগান', style: TextStyle(fontWeight: FontWeight.w600)),
                onTap: () {
                  Navigator.pop(ctx);
                  Navigator.push(context, MaterialPageRoute(builder: (_) => const OfficeFarmingScreen()));
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showCardManualPicker(BuildContext context) {
    final cards = context.read<FinanceProvider>().creditCards;
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(18))),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('ক্রেডিট কার্ড এন্ট্রি বেছে নিন', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15.5)),
              const SizedBox(height: 10),
              if (cards.isEmpty)
                ListTile(
                  leading: const CircleAvatar(backgroundColor: Color(0xFFE8EAF6), child: Icon(Icons.add_card, color: AppColors.cardIndigo, size: 19)),
                  title: const Text('নতুন ক্রেডিট কার্ড যুক্ত করুন', style: TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: const Text('প্রথমে আপনার ব্যাংকের ক্রেডিট কার্ড যোগ করুন', style: TextStyle(fontSize: 12)),
                  onTap: () async {
                    Navigator.pop(ctx);
                    await CreditCardsScreen.showAddCardDialog(context);
                  },
                ),
              ...cards.map((c) => ListTile(
                    leading: const CircleAvatar(backgroundColor: Color(0xFFE8EAF6), child: Icon(Icons.shopping_cart, color: AppColors.cardIndigo, size: 19)),
                    title: Text('${c.name} — খরচ লিখুন', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                    onTap: () {
                      Navigator.pop(ctx);
                      Navigator.push(context, MaterialPageRoute(builder: (_) => ExpenseEntryScreen(initialPaidBy: c.name)));
                    },
                  )),
              if (cards.isNotEmpty) ...[
                const Divider(),
                ListTile(
                  leading: const CircleAvatar(backgroundColor: Color(0xFFE8F5E9), child: Icon(Icons.payment, color: AppColors.incomeGreen, size: 19)),
                  title: const Text('কার্ড বিল পরিশোধ', style: TextStyle(fontWeight: FontWeight.w600)),
                  onTap: () {
                    Navigator.pop(ctx);
                    Navigator.push(context, MaterialPageRoute(builder: (_) => CardPaymentScreen(card: cards.first)));
                  },
                ),
                ListTile(
                  leading: const CircleAvatar(backgroundColor: Color(0xFFF3E5F5), child: Icon(Icons.account_balance_wallet, color: Colors.deepPurple, size: 19)),
                  title: const Text('ক্যাশ অ্যাডভান্স / লোন', style: TextStyle(fontWeight: FontWeight.w600)),
                  onTap: () {
                    Navigator.pop(ctx);
                    Navigator.push(context, MaterialPageRoute(builder: (_) => CashAdvanceScreen(card: cards.first)));
                  },
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _tile(
    BuildContext context, {
    required String title,
    required IconData icon,
    required Color color,
    String? route,
    VoidCallback? onTap,
  }) {
    return InkWell(
      onTap: onTap ?? () { if (route != null) Navigator.pushNamed(context, route); },
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        decoration: BoxDecoration(
          color: color.withOpacity(0.08),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withOpacity(0.2)),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 24),
            const SizedBox(height: 6),
            Text(
              title,
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: color),
              textAlign: TextAlign.center,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}
