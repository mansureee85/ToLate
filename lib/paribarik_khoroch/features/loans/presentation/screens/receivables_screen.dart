import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../app/routes/app_routes.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/widgets/empty_state_view.dart';
import '../../../../shared/controllers/finance_provider.dart';
import '../../../permissions/presentation/widgets/office_access_guard.dart';
import '../widgets/receivable_list_item.dart';
import '../widgets/receive_repayment_dialog.dart';
import 'add_loan_screen.dart';

class ReceivablesScreen extends StatelessWidget {
  const ReceivablesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final finance = context.watch<FinanceProvider>();
    final hasOffice = OfficeAccessGuard.hasOfficeAccess(context);
    final receivables = finance.receivables.where((r) => r.isActive && r.remainingAmount > 0).toList();
    final officePending = hasOffice ? finance.pendingOfficeReimbursement : 0.0;
    final personalTotal = receivables.fold(0.0, (s, r) => s + r.remainingAmount);
    final grandTotal = personalTotal + officePending;

    return Scaffold(
      appBar: AppBar(title: const Text('পাওনা টাকা (Receivables)')),
      floatingActionButton: FloatingActionButton(
        backgroundColor: const Color(0xFF00796B),
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const AddLoanScreen(initialIsMoneyIOwe: false, lockMode: true)),
        ),
        child: const Icon(Icons.add, color: Colors.white),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            margin: const EdgeInsets.only(bottom: 14),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF00695C), Color(0xFF00897B)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('TOTAL RECEIVABLES (মোট পাওনা)', style: TextStyle(color: Colors.white70, fontSize: 12)),
                const SizedBox(height: 6),
                Text(
                  CurrencyFormatter.format(grandTotal),
                  style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                Text(
                  officePending > 0
                      ? 'ব্যক্তিগত: ${CurrencyFormatter.format(personalTotal)} • অফিস রিফান্ড: ${CurrencyFormatter.format(officePending)}'
                      : 'অন্যদের কাছে আপনার মোট পাওনা টাকা',
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                ),
              ],
            ),
          ),
          if (officePending > 0)
            Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: Colors.teal.withOpacity(0.12),
                  child: const Icon(Icons.business, color: Colors.teal, size: 20),
                ),
                title: const Text('অফিস থেকে পাওনা (Reimbursement)', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5)),
                subtitle: const Text('অফিস খরচের বকেয়া রিফান্ড • বিস্তারিত দেখুন', style: TextStyle(fontSize: 11.5, color: AppColors.textSecondary)),
                trailing: Text(
                  CurrencyFormatter.format(officePending),
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.teal),
                ),
                onTap: () => Navigator.pushNamed(context, AppRoutes.officeReimbursement),
              ),
            ),
          if (receivables.isEmpty && officePending <= 0)
            const Padding(
              padding: EdgeInsets.only(top: 40),
              child: EmptyStateView(
                icon: Icons.handshake,
                title: 'কোনো বকেয়া পাওনা নেই',
                message: 'কারো কাছে টাকা পাওনা থাকলে নিচের + বাটন বা ভয়েস দিয়ে যোগ করুন।',
              ),
            )
          else
            ...receivables.map((rec) => ReceivableListItem(
                  receivable: rec,
                  onReceive: () => ReceiveRepaymentDialog.show(context, rec),
                  onDelete: () => ReceiveRepaymentDialog.confirmDelete(context, rec),
                )),
        ],
      ),
    );
  }
}
