import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../shared/controllers/finance_provider.dart';
import '../../../../shared/utils/item_visual_helper.dart';
import '../../../office/presentation/widgets/office_3d_box_card.dart';
import '../../domain/account_ledger_calculator.dart';
import '../widgets/fund_batch_card.dart';

class AccountLedgerScreen extends StatelessWidget {
  final String accountId;
  const AccountLedgerScreen({super.key, required this.accountId});

  @override
  Widget build(BuildContext context) {
    final finance = context.watch<FinanceProvider>();
    final acc = finance.accounts.firstWhere((a) => a.id == accountId, orElse: () => finance.accounts.first);
    final report = AccountLedgerCalculator.calculate(account: acc, allTransactions: finance.getAllTransactions());

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(acc.displayName),
          bottom: const TabBar(
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white70,
            indicatorColor: Colors.white,
            tabs: [
              Tab(text: 'জমা অনুযায়ী খরচ'),
              Tab(text: 'সব লেনদেন (Statement)'),
            ],
          ),
        ),
        body: Column(children: [
          Container(
            padding: const EdgeInsets.all(14),
            color: AppColors.balanceBlue.withOpacity(0.08),
            child: Row(children: [
              Expanded(child: _mini('বর্তমান ব্যালেন্স', acc.currentBalance, AppColors.balanceBlue)),
              Expanded(child: _mini('মোট জমা', report.totalCredits, AppColors.incomeGreen)),
              Expanded(child: _mini('মোট খরচ/ট্রান্সফার', report.totalDebits, AppColors.expenseRed)),
            ]),
          ),
          const Divider(height: 1),
          Expanded(
            child: TabBarView(children: [
              report.batches.isEmpty
                  ? const Center(child: Text('এই অ্যাকাউন্টে এখনো কোনো জমা বা খরচ নেই।', style: TextStyle(color: AppColors.textSecondary)))
                  : ListView.builder(
                      padding: const EdgeInsets.all(14),
                      itemCount: report.batches.length,
                      itemBuilder: (_, i) => FundBatchCard(batch: report.batches[i], initiallyExpanded: i == 0),
                    ),
              report.statement.isEmpty
                  ? const Center(child: Text('কোনো লেনদেন পাওয়া যায়নি।', style: TextStyle(color: AppColors.textSecondary)))
                  : ListView.separated(
                      padding: const EdgeInsets.all(14),
                      itemCount: report.statement.length,
                      separatorBuilder: (_, _) => const Divider(height: 1),
                      itemBuilder: (_, i) {
                        final entry = report.statement[i];
                        final tx = entry.transaction;
                        final isCredit = entry.delta > 0;
                        final title = (tx.item != null && tx.item!.isNotEmpty) ? tx.item! : (tx.category ?? tx.type.name);
                        return ListTile(
                          dense: true, contentPadding: EdgeInsets.zero,
                          onTap: () => Office3dBoxCard.showDetailSheet(context, tx, finance),
                          leading: Builder(builder: (_) {
                            final v = ItemVisualHelper.of(item: tx.item, category: tx.category, note: tx.note, isCredit: isCredit);
                            return CircleAvatar(
                              radius: 18,
                              backgroundColor: v.bgColor,
                              child: Text(v.emoji, style: const TextStyle(fontSize: 17)),
                            );
                          }),
                          title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13), maxLines: 1, overflow: TextOverflow.ellipsis),
                          subtitle: Text('${DateFormatter.formatShortDate(tx.date)} • ${tx.category ?? tx.type.name}', style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                          trailing: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.end, children: [
                            Text(
                              '${isCredit ? '+' : '-'}${CurrencyFormatter.format(entry.delta.abs())}',
                              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: isCredit ? AppColors.incomeGreen : AppColors.expenseRed),
                            ),
                            Text('ব্যালেন্স: ${CurrencyFormatter.format(entry.balanceAfter)}', style: const TextStyle(fontSize: 10, color: AppColors.textSecondary)),
                          ]),
                        );
                      },
                    ),
            ]),
          ),
        ]),
      ),
    );
  }

  Widget _mini(String label, double val, Color c) => Column(children: [
        Text(label, style: const TextStyle(fontSize: 10.5, color: AppColors.textSecondary)),
        const SizedBox(height: 3),
        FittedBox(fit: BoxFit.scaleDown, child: Text(CurrencyFormatter.format(val), style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.bold, color: c))),
      ]);
}
