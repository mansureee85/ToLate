import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../app/app_colors.dart';
import '../../../../app/app_text_styles.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/widgets/app_empty_state.dart';
import '../../../../core/widgets/app_labeled_field.dart';
import '../../../../data/repositories/family_finance_repository.dart';

/// Wallets & Account Balances tab (Cash, Bank, bKash, Nagad, Rocket + Transfer).
class FamilyWalletsTab extends StatelessWidget {
  const FamilyWalletsTab({super.key});

  void _openOpeningBalanceDialog(BuildContext context, String wallet) {
    final ctrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(ctx.tr('শুরুর ব্যালেন্স সেট করুন ($wallet)', 'Set Opening Balance ($wallet)')),
        content: TextField(
          controller: ctrl,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: AppLabeledField.decoration(hint: '10000'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(ctx.tr('বাতিল', 'Cancel'))),
          ElevatedButton(
            onPressed: () async {
              final amt = double.tryParse(ctrl.text.trim()) ?? 0;
              await context.read<FamilyFinanceRepository>().setWalletOpeningBalance(wallet, amt);
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: Text(ctx.tr('সংরক্ষণ', 'Save')),
          ),
        ],
      ),
    );
  }

  void _openAtmWithdrawalDialog(BuildContext context) {
    final pocketCtrl = TextEditingController();
    final familyCtrl = TextEditingController();
    final noteCtrl = TextEditingController();
    String fromBank = FamilyFinanceRepository.defaultWallets[2]; // Bank

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(ctx.tr('ATM উত্তোলন (Split সহ)', 'ATM Withdrawal (with Split)')),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AppLabeledField(
                  label: ctx.tr('কোন ব্যাংক/অ্যাকাউন্ট থেকে', 'From Bank / Account'),
                  child: DropdownButtonFormField<String>(
                    isExpanded: true,
                    value: fromBank,
                    decoration: AppLabeledField.decoration(),
                    items: FamilyFinanceRepository.defaultWallets
                        .map((w) => DropdownMenuItem(value: w, child: Text(w)))
                        .toList(),
                    onChanged: (v) => setDialogState(() => fromBank = v ?? fromBank),
                  ),
                ),
                const SizedBox(height: 10),
                AppLabeledField(
                  label: ctx.tr('আমার পকেটে জমা (৳)', 'To My Pocket (BDT)'),
                  child: TextField(
                    controller: pocketCtrl,
                    keyboardType: TextInputType.number,
                    decoration: AppLabeledField.decoration(hint: '12000'),
                  ),
                ),
                const SizedBox(height: 10),
                AppLabeledField(
                  label: ctx.tr('পরিবারের নগদে জমা (৳)', 'To Family Cash (BDT)'),
                  child: TextField(
                    controller: familyCtrl,
                    keyboardType: TextInputType.number,
                    decoration: AppLabeledField.decoration(hint: '8000'),
                  ),
                ),
                const SizedBox(height: 10),
                AppLabeledField(
                  label: ctx.tr('নোট (ঐচ্ছিক)', 'Note (Optional)'),
                  child: TextField(
                    controller: noteCtrl,
                    decoration: AppLabeledField.decoration(hint: ctx.tr('যেমন: বুথ থেকে তোলা', 'e.g. ATM booth')),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: Text(ctx.tr('বাতিল', 'Cancel'))),
            ElevatedButton(
              onPressed: () async {
                final pAmt = double.tryParse(pocketCtrl.text.trim()) ?? 0;
                final fAmt = double.tryParse(familyCtrl.text.trim()) ?? 0;
                if (pAmt + fAmt <= 0) return;
                await context.read<FamilyFinanceRepository>().recordAtmWithdrawal(
                      fromBank: fromBank,
                      toPocketAmount: pAmt,
                      toFamilyCashAmount: fAmt,
                      note: noteCtrl.text,
                    );
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: Text(ctx.tr('সংরক্ষণ করুন', 'Save')),
            ),
          ],
        ),
      ),
    );
  }

  void _openWalletLedgerSheet(BuildContext context, String wallet) {
    final repo = context.read<FamilyFinanceRepository>();
    final txs = repo.transactionsForWallet(wallet);
    showModalBottomSheet(
      context: context,
      useRootNavigator: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '$wallet — ${ctx.tr("আলাদা খাতা", "Account Ledger")}',
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                    ),
                  ),
                  Text(
                    '৳${repo.walletBalance(wallet).toStringAsFixed(0)}',
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: AppColors.primary),
                  ),
                ],
              ),
              const Divider(),
              if (txs.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 20),
                  child: Center(
                    child: Text(
                      ctx.tr('এই ওয়ালেটে এখনো কোনো লেনদেন নেই।', 'No transactions in this wallet yet.'),
                      style: AppTextStyles.bodySmall,
                    ),
                  ),
                )
              else
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 300),
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: txs.length,
                    itemBuilder: (_, i) {
                      final tx = txs[i];
                      return ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          tx.item.isNotEmpty ? '${tx.item} (${tx.category})' : tx.category,
                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                        ),
                        subtitle: Text(
                          '${tx.date.day}/${tx.date.month}/${tx.date.year}${tx.note.isNotEmpty ? " • ${tx.note}" : ""}',
                          style: AppTextStyles.bodySmall,
                        ),
                        trailing: Text(
                          '${tx.isIncome ? "+" : "-"}৳${tx.amount.toStringAsFixed(0)}',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: tx.isIncome ? AppColors.primary : AppColors.error,
                          ),
                        ),
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  void _openTransferDialog(BuildContext context) {
    String from = FamilyFinanceRepository.defaultWallets[1]; // Bank
    String to = FamilyFinanceRepository.defaultWallets[2]; // bKash
    final amtCtrl = TextEditingController();
    final noteCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(ctx.tr('ওয়ালেট ট্রান্সফার', 'Wallet Transfer')),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AppLabeledField(
                  label: ctx.tr('কোন অ্যাকাউন্ট থেকে', 'From Wallet'),
                  child: DropdownButtonFormField<String>(
                    isExpanded: true,
                    value: from,
                    decoration: AppLabeledField.decoration(),
                    items: FamilyFinanceRepository.defaultWallets
                        .map((w) => DropdownMenuItem(value: w, child: Text(w)))
                        .toList(),
                    onChanged: (v) => setDialogState(() => from = v ?? from),
                  ),
                ),
                const SizedBox(height: 10),
                AppLabeledField(
                  label: ctx.tr('কোন অ্যাকাউন্টে যাবে', 'To Wallet'),
                  child: DropdownButtonFormField<String>(
                    isExpanded: true,
                    value: to,
                    decoration: AppLabeledField.decoration(),
                    items: FamilyFinanceRepository.defaultWallets
                        .map((w) => DropdownMenuItem(value: w, child: Text(w)))
                        .toList(),
                    onChanged: (v) => setDialogState(() => to = v ?? to),
                  ),
                ),
                const SizedBox(height: 10),
                AppLabeledField(
                  label: ctx.tr('টাকার পরিমাণ (৳)', 'Amount (BDT)'),
                  child: TextField(
                    controller: amtCtrl,
                    keyboardType: TextInputType.number,
                    decoration: AppLabeledField.decoration(hint: '5000'),
                  ),
                ),
                const SizedBox(height: 10),
                AppLabeledField(
                  label: ctx.tr('নোট (ঐচ্ছিক)', 'Note (Optional)'),
                  child: TextField(
                    controller: noteCtrl,
                    decoration: AppLabeledField.decoration(hint: ctx.tr('যেমন: এটিএম উত্তোলন', 'e.g. ATM withdrawal')),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: Text(ctx.tr('বাতিল', 'Cancel'))),
            ElevatedButton(
              onPressed: () async {
                final amt = double.tryParse(amtCtrl.text.trim()) ?? 0;
                if (amt <= 0 || from == to) return;
                await context.read<FamilyFinanceRepository>().transferBetweenWallets(
                      fromWallet: from,
                      toWallet: to,
                      amount: amt,
                      note: noteCtrl.text,
                    );
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: Text(ctx.tr('ট্রান্সফার করুন', 'Transfer')),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final repo = context.watch<FamilyFinanceRepository>();
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF1E3A8A), Color(0xFF2563EB)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                context.tr('মোট ওয়ালেট ও ব্যাংক ব্যালেন্স', 'Total Wallet & Bank Balance'),
                style: const TextStyle(color: Colors.white70, fontSize: 12),
              ),
              const SizedBox(height: 4),
              Text(
                '৳ ${repo.totalWalletBalance.toStringAsFixed(0)}',
                style: const TextStyle(color: Colors.white, fontSize: 23, fontWeight: FontWeight.w900),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(backgroundColor: Colors.teal, foregroundColor: Colors.white),
                icon: const Icon(Icons.atm_rounded, size: 17),
                label: Text(context.tr('ATM উত্তোলন', 'ATM Split')),
                onPressed: () => _openAtmWithdrawalDialog(context),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton.icon(
                icon: const Icon(Icons.swap_horiz_rounded, size: 17),
                label: Text(context.tr('ট্রান্সফার', 'Transfer')),
                onPressed: () => _openTransferDialog(context),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        ...FamilyFinanceRepository.defaultWallets.map((w) {
          final bal = repo.walletBalance(w);
          return Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              onTap: () => _openWalletLedgerSheet(context, w),
              leading: CircleAvatar(
                backgroundColor: AppColors.primaryLight,
                child: Icon(
                  w.contains('ব্যাংক')
                      ? Icons.account_balance_rounded
                      : w.contains('পকেট') || w.contains('নগদ (Family')
                          ? Icons.payments_outlined
                          : Icons.phone_android_rounded,
                  color: AppColors.primary,
                  size: 20,
                ),
              ),
              title: Text(w, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
              subtitle: Text(
                context.tr('আলাদা খাতা দেখতে ট্যাপ করুন', 'Tap to view wallet ledger'),
                style: AppTextStyles.bodySmall,
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '৳${bal.toStringAsFixed(0)}',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 14,
                      color: bal >= 0 ? AppColors.primary : AppColors.error,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.edit_outlined, size: 18),
                    onPressed: () => _openOpeningBalanceDialog(context, w),
                  ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }
}

/// Analytics & Comparison Tab: By Person (কার উদ্দেশ্যে), By Source (কিভাবে),
/// Category Budget Guard, Events/Trips, Charity/Zakat, and Office Reimbursement.
class FamilyReportsTab extends StatelessWidget {
  final VoidCallback onSetBudget;

  const FamilyReportsTab({super.key, required this.onSetBudget});

  @override
  Widget build(BuildContext context) {
    final repo = context.watch<FamilyFinanceRepository>();
    final totalExp = repo.totalExpense;
    final byPerson = repo.expenseByPerson.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final bySource = repo.expenseBySource.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final byEvent = repo.expenseByEvent.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        // Charity / Zakat Summary Card
        _HighlightTile(
          icon: Icons.volunteer_activism_outlined,
          color: const Color(0xFF059669),
          label: context.tr('মোট দান / সাদাকাহ / যাকাত', 'Total Charity / Zakat'),
          value: '৳${repo.totalCharitySpent.toStringAsFixed(0)}',
        ),
        const SizedBox(height: 14),

        // 1. কার উদ্দেশ্যে কত খরচ (By Person)
        _ReportSection(
          title: context.tr('কার উদ্দেশ্যে কত খরচ (By Person)', 'Expense by Person'),
          icon: Icons.people_outline_rounded,
          color: const Color(0xFF6D28D9),
          entries: byPerson,
          total: totalExp,
          emptyText: context.tr('এখনো কোনো খরচ যুক্ত হয়নি।', 'No expenses recorded yet.'),
        ),
        const SizedBox(height: 12),

        // 2. কিভাবে / কোন মাধ্যম থেকে কত খরচ (By Source)
        _ReportSection(
          title: context.tr('কোন মাধ্যম থেকে কত খরচ (By Source)', 'Expense by Payment Source'),
          icon: Icons.account_balance_wallet_outlined,
          color: const Color(0xFF1D4ED8),
          entries: bySource,
          total: totalExp,
          emptyText: context.tr('এখনো কোনো খরচ যুক্ত হয়নি।', 'No expenses recorded yet.'),
        ),
        const SizedBox(height: 12),

        // 3. বিশেষ অনুষ্ঠান / সফর (By Event)
        if (byEvent.isNotEmpty) ...[
          _ReportSection(
            title: context.tr('বিশেষ অনুষ্ঠান / সফর খরচ', 'Events & Trips'),
            icon: Icons.celebration_outlined,
            color: const Color(0xFFD97706),
            entries: byEvent,
            total: totalExp,
            emptyText: '',
          ),
          const SizedBox(height: 12),
        ],

        // 4. Category Budget Guard
        Row(
          children: [
            Expanded(
              child: Text(
                context.tr('মাসিক বাজেট গার্ড', 'Monthly Budget Guard'),
                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
              ),
            ),
            OutlinedButton.icon(
              icon: const Icon(Icons.pie_chart_outline_rounded, size: 16),
              label: Text(context.tr('বাজেট সেট', 'Set Budget')),
              onPressed: onSetBudget,
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (repo.categoryBudgets.isEmpty)
          AppEmptyState(
            icon: Icons.pie_chart_outline_rounded,
            title: context.tr('কোনো বাজেট সেট করা নেই', 'No Budgets Set'),
            message: context.tr(
              'ক্যাটাগরি অনুযায়ী মাসিক বাজেট ঠিক করুন — সীমা ছাড়ালে লাল সতর্কতা দেখাবে।',
              'Set monthly category budgets to get overspending alerts.',
            ),
          )
        else
          ...repo.categoryBudgets.entries.map((e) {
            final spent = repo.spentForCategory(e.key);
            final ratio = (spent / e.value).clamp(0.0, 1.0);
            final isOver = spent > e.value;
            return Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(e.key, style: const TextStyle(fontWeight: FontWeight.w700)),
                        ),
                        Text(
                          '৳${spent.toStringAsFixed(0)} / ৳${e.value.toStringAsFixed(0)}',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: isOver ? AppColors.error : AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    LinearProgressIndicator(
                      value: ratio,
                      minHeight: 7,
                      borderRadius: BorderRadius.circular(4),
                      color: isOver ? AppColors.error : AppColors.primary,
                      backgroundColor: AppColors.surfaceVariant,
                    ),
                  ],
                ),
              ),
            );
          }),
      ],
    );
  }
}

class _HighlightTile extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;
  final String value;

  const _HighlightTile({
    required this.icon,
    required this.color,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 17, color: color),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: color),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(value, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: color)),
        ],
      ),
    );
  }
}

class _ReportSection extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color color;
  final List<MapEntry<String, double>> entries;
  final double total;
  final String emptyText;

  const _ReportSection({
    required this.title,
    required this.icon,
    required this.color,
    required this.entries,
    required this.total,
    required this.emptyText,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 18, color: color),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5, color: color),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (entries.isEmpty)
              Text(emptyText, style: AppTextStyles.bodySmall)
            else
              ...entries.map((e) {
                final pct = total > 0 ? (e.value / total).clamp(0.0, 1.0) : 0.0;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              e.key,
                              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Text(
                            '৳${e.value.toStringAsFixed(0)} (${(pct * 100).toStringAsFixed(0)}%)',
                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      LinearProgressIndicator(
                        value: pct,
                        minHeight: 6,
                        borderRadius: BorderRadius.circular(4),
                        color: color,
                        backgroundColor: AppColors.surfaceVariant,
                      ),
                    ],
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }
}
