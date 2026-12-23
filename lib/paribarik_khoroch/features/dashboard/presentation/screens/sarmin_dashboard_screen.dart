import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../app/constants/app_constants.dart';
import '../../../../app/routes/app_routes.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/widgets/amount_card.dart';
import '../../../../shared/controllers/finance_provider.dart';
import '../../../../shared/models/account_model.dart';
import '../../../../shared/utils/item_visual_helper.dart';
import '../../../balance/domain/account_ledger_calculator.dart';
import '../../../balance/presentation/screens/account_ledger_screen.dart';
import '../widgets/sarmin_tx_detail_sheet.dart';

class SarminDashboardScreen extends StatefulWidget {
  const SarminDashboardScreen({super.key});

  @override
  State<SarminDashboardScreen> createState() => _SarminDashboardScreenState();
}

class _SarminDashboardScreenState extends State<SarminDashboardScreen> {
  int _tabIndex = 0; // 0 = Expense, 1 = Income

  @override
  Widget build(BuildContext context) {
    final finance = context.watch<FinanceProvider>();
    final sarminAcc = finance.accounts.firstWhere(
      (a) => a.id == 'sarmin_money' || a.name.toLowerCase().contains('sarmin'),
      orElse: () => AccountModel(id: 'sarmin_money', name: AppConstants.accountSarminMoney),
    );
    final report = AccountLedgerCalculator.calculate(account: sarminAcc, allTransactions: finance.getAllTransactions());
    final monthKey = finance.currentMonthKey;
    final monthEntries = report.statement.where((e) => e.transaction.effectiveMonthKey == monthKey).toList();
    final expenseEntries = monthEntries.where((e) => e.delta < 0).toList();
    final incomeEntries = monthEntries.where((e) => e.delta > 0).toList();
    final monthSpent = expenseEntries.fold(0.0, (s, e) => s + e.delta.abs());
    final monthReceived = incomeEntries.fold(0.0, (s, e) => s + e.delta);
    final visibleEntries = _tabIndex == 0 ? expenseEntries : incomeEntries;

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FA),
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text('Paribarik Khoroch'),
        actions: [
          IconButton(
            icon: const Icon(Icons.document_scanner_outlined, color: Colors.white),
            tooltip: 'রিসিট AI স্ক্যান',
            onPressed: () => Navigator.pushNamed(context, AppRoutes.scanReceipt),
          ),
          IconButton(
            icon: const Icon(Icons.mic, color: Colors.white),
            tooltip: 'ভয়েস ইনপুট',
            onPressed: () => Navigator.pushNamed(context, AppRoutes.voiceEntry),
          ),
          if (!AppConstants.isSarminLockedBuild)
            IconButton(
              icon: const Icon(Icons.settings_outlined, color: Colors.white),
              tooltip: 'সেটিংস',
              onPressed: () => Navigator.pushNamed(context, AppRoutes.settings),
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.expenseRed,
        foregroundColor: Colors.white,
        onPressed: () => Navigator.pushNamed(context, AppRoutes.addExpense),
        icon: const Icon(Icons.add),
        label: const Text('খরচ লিখুন', style: TextStyle(fontWeight: FontWeight.bold)),
      ),
      body: RefreshIndicator(
        onRefresh: () => finance.init(),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 92),
          children: [
            // Separate Month Bar on top
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(icon: const Icon(Icons.chevron_left), onPressed: finance.previousMonth),
                  Row(mainAxisSize: MainAxisSize.min, children: [
                    const Icon(Icons.calendar_month, size: 17, color: Color(0xFF00796B)),
                    const SizedBox(width: 6),
                    Text(
                      DateFormatter.formatMonthYear(finance.selectedDate),
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14.5),
                    ),
                  ]),
                  IconButton(icon: const Icon(Icons.chevron_right), onPressed: finance.nextMonth),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // 3 Distinct Colored Cards (exact same AmountCard style as Mansur's phone)
            AmountCard(
              title: 'CURRENT BALANCE',
              amount: sarminAcc.currentBalance,
              color: AppColors.balanceBlue,
              icon: Icons.account_balance_wallet,
              subtitle: 'Sarmin\'s Money • ট্যাপ করে লেজার দেখুন',
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => AccountLedgerScreen(accountId: sarminAcc.id)),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: AmountCard(
                    title: 'INCOME (জমা)',
                    amount: monthReceived,
                    color: AppColors.incomeGreen,
                    icon: Icons.trending_up,
                    subtitle: '${incomeEntries.length}টি জমা',
                    onTap: () => setState(() => _tabIndex = 1),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: AmountCard(
                    title: 'EXPENSE (খরচ)',
                    amount: monthSpent,
                    color: AppColors.expenseRed,
                    icon: Icons.trending_down,
                    subtitle: '${expenseEntries.length}টি খরচ',
                    onTap: () => setState(() => _tabIndex = 0),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Clean Separate Tabs: Expense vs Income
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Row(
                children: [
                  Expanded(child: _tabButton(0, 'খরচ (${expenseEntries.length})', const Color(0xFFD32F2F))),
                  const SizedBox(width: 6),
                  Expanded(child: _tabButton(1, 'জমা (${incomeEntries.length})', const Color(0xFF00796B))),
                ],
              ),
            ),
            const SizedBox(height: 10),

            if (visibleEntries.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 42),
                child: Center(
                  child: Text(
                    _tabIndex == 0 ? 'এই মাসে এখনো কোনো খরচ নেই।' : 'এই মাসে এখনো কোনো জমা নেই।',
                    style: const TextStyle(color: AppColors.textSecondary, fontSize: 13.5),
                  ),
                ),
              )
            else
              ...visibleEntries.map((entry) {
                final tx = entry.transaction;
                final isCredit = entry.delta > 0;
                final title = (tx.item != null && tx.item!.trim().isNotEmpty) ? tx.item!.trim() : (tx.category ?? (isCredit ? 'জমা' : 'খরচ'));
                final qtyPart = (tx.quantity != null && tx.quantity! > 0)
                    ? ' • ${tx.quantity! % 1 == 0 ? tx.quantity!.toInt() : tx.quantity} ${tx.unit ?? ''}'
                    : '';

                return Card(
                  elevation: 0.5,
                  color: Colors.white,
                  margin: const EdgeInsets.only(bottom: 8),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(13),
                    side: BorderSide(color: Colors.grey.shade200),
                  ),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    onTap: () => SarminTxDetailSheet.show(
                      context,
                      tx: tx,
                      balanceAfter: entry.balanceAfter,
                      isCredit: isCredit,
                      finance: finance,
                    ),
                    leading: ItemVisualHelper.buildAvatar(
                      item: tx.item,
                      category: tx.category,
                      note: tx.note,
                      isCredit: isCredit,
                    ),
                    title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                    subtitle: Text(
                      '${DateFormatter.formatShortDate(tx.date)} • ${tx.category ?? ''}$qtyPart',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              '${isCredit ? '+' : '-'}${CurrencyFormatter.format(entry.delta.abs())}',
                              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: isCredit ? AppColors.incomeGreen : AppColors.expenseRed),
                            ),
                            Text('বাকি: ${CurrencyFormatter.format(entry.balanceAfter)}', style: const TextStyle(fontSize: 10.5, color: AppColors.textSecondary)),
                          ],
                        ),
                        const SizedBox(width: 4),
                        Icon(Icons.chevron_right, size: 18, color: Colors.grey.shade400),
                      ],
                    ),
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }

  Widget _tabButton(int index, String label, Color activeColor) {
    final active = _tabIndex == index;
    return InkWell(
      borderRadius: BorderRadius.circular(9),
      onTap: () => setState(() => _tabIndex = index),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: active ? activeColor : Colors.transparent,
          borderRadius: BorderRadius.circular(9),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5, color: active ? Colors.white : Colors.blueGrey.shade700),
        ),
      ),
    );
  }
}
