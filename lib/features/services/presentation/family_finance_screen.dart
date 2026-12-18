import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../app/app_colors.dart';
import '../../../app/app_text_styles.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/services/ai_config_service.dart';
import '../../../core/widgets/app_empty_state.dart';
import '../../../core/widgets/app_labeled_field.dart';
import '../../../core/widgets/voice_input_sheet.dart';
import '../../../data/repositories/family_finance_repository.dart';
import '../domain/family_voice_parser.dart';
import 'widgets/family_credit_cards_tab.dart';
import 'widgets/family_transaction_entry_sheet.dart';
import 'widgets/family_wallets_and_reports_tabs.dart';

/// Complete Family Expense & Finance Tracker (Paribarik Khoroch full theme & modules) inside ToLate.
class FamilyFinanceScreen extends StatefulWidget {
  const FamilyFinanceScreen({super.key});

  @override
  State<FamilyFinanceScreen> createState() => _FamilyFinanceScreenState();
}

class _FamilyFinanceScreenState extends State<FamilyFinanceScreen> {
  String _selectedPersonFilter = 'সব';

  void _openSetBudgetDialog(BuildContext context) {
    String selectedCategory = FamilyFinanceRepository.expenseCategories.first;
    final limitCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(ctx.tr('মাসিক বাজেট সেট করুন', 'Set Monthly Budget')),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppLabeledField(
                label: ctx.tr('ক্যাটাগরি', 'Category'),
                child: DropdownButtonFormField<String>(
                  isExpanded: true,
                  value: selectedCategory,
                  decoration: AppLabeledField.decoration(),
                  items: FamilyFinanceRepository.expenseCategories
                      .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                      .toList(),
                  onChanged: (v) => setDialogState(() => selectedCategory = v ?? selectedCategory),
                ),
              ),
              const SizedBox(height: 10),
              AppLabeledField(
                label: ctx.tr('সর্বোচ্চ মাসিক বাজেট (৳)', 'Monthly Budget Limit (BDT)'),
                child: TextField(
                  controller: limitCtrl,
                  keyboardType: TextInputType.number,
                  decoration: AppLabeledField.decoration(hint: '10000'),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: Text(ctx.tr('বাতিল', 'Cancel'))),
            ElevatedButton(
              onPressed: () async {
                final amt = double.tryParse(limitCtrl.text.trim()) ?? 0;
                if (amt <= 0) return;
                await context.read<FamilyFinanceRepository>().setCategoryBudget(selectedCategory, amt);
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: Text(ctx.tr('সেট করুন', 'Save Budget')),
            ),
          ],
        ),
      ),
    );
  }

  void _openAddLoanDialog(BuildContext context) {
    final personCtrl = TextEditingController();
    final amountCtrl = TextEditingController();
    final noteCtrl = TextEditingController();
    bool isPayable = true;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(ctx.tr('ঋণ / ধার-দেনা যুক্ত করুন', 'Add Loan / Debt')),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Wrap(
                  spacing: 8,
                  children: [
                    ChoiceChip(
                      selected: isPayable,
                      label: Text(ctx.tr('দেনা (আমি দেব)', 'I Owe (Payable)')),
                      onSelected: (_) => setDialogState(() => isPayable = true),
                    ),
                    ChoiceChip(
                      selected: !isPayable,
                      label: Text(ctx.tr('পাওনা (আমি পাব)', 'Owed to Me')),
                      onSelected: (_) => setDialogState(() => isPayable = false),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                AppLabeledField(
                  label: ctx.tr('ব্যক্তি / ব্যাংকের নাম', 'Person / Bank Name'),
                  child: TextField(
                    controller: personCtrl,
                    decoration: AppLabeledField.decoration(hint: ctx.tr('যেমন: কামাল / ব্যাংক লোন', 'e.g. Kamal / Bank Loan')),
                  ),
                ),
                const SizedBox(height: 10),
                AppLabeledField(
                  label: ctx.tr('টাকার পরিমাণ (৳)', 'Amount (BDT)'),
                  child: TextField(
                    controller: amountCtrl,
                    keyboardType: TextInputType.number,
                    decoration: AppLabeledField.decoration(hint: '5000'),
                  ),
                ),
                const SizedBox(height: 10),
                AppLabeledField(
                  label: ctx.tr('বিবরণ (ঐচ্ছিক)', 'Note (Optional)'),
                  child: TextField(
                    controller: noteCtrl,
                    decoration: AppLabeledField.decoration(hint: ctx.tr('যেমন: জরুরি প্রয়োজন', 'e.g. Emergency')),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: Text(ctx.tr('বাতিল', 'Cancel'))),
            ElevatedButton(
              onPressed: () async {
                final amt = double.tryParse(amountCtrl.text.trim()) ?? 0;
                if (personCtrl.text.trim().isEmpty || amt <= 0) return;
                await context.read<FamilyFinanceRepository>().addLoan(
                      personName: personCtrl.text,
                      amount: amt,
                      isPayable: isPayable,
                      note: noteCtrl.text,
                    );
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: Text(ctx.tr('যুক্ত করুন', 'Add')),
            ),
          ],
        ),
      ),
    );
  }

  void _openAddReminderDialog(BuildContext context) {
    final titleCtrl = TextEditingController();
    final amountCtrl = TextEditingController();
    final dayCtrl = TextEditingController(text: '10');
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(ctx.tr('মাসিক বিল রিমাইন্ডার', 'Monthly Bill Reminder')),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppLabeledField(
                label: ctx.tr('বিলের নাম', 'Bill Title'),
                child: TextField(
                  controller: titleCtrl,
                  decoration: AppLabeledField.decoration(
                    hint: ctx.tr('যেমন: স্কুল ফি / ইন্টারনেট বিল / ক্রেডিট কার্ড', 'e.g. School Fee / WiFi / Credit Card'),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              AppLabeledField(
                label: ctx.tr('টাকার পরিমাণ (৳)', 'Amount (BDT)'),
                child: TextField(
                  controller: amountCtrl,
                  keyboardType: TextInputType.number,
                  decoration: AppLabeledField.decoration(hint: '2500'),
                ),
              ),
              const SizedBox(height: 10),
              AppLabeledField(
                label: ctx.tr('প্রতি মাসের শেষ তারিখ (১-৩১)', 'Due Day of Month (1-31)'),
                child: TextField(
                  controller: dayCtrl,
                  keyboardType: TextInputType.number,
                  decoration: AppLabeledField.decoration(hint: '10'),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(ctx.tr('বাতিল', 'Cancel'))),
          ElevatedButton(
            onPressed: () async {
              final amt = double.tryParse(amountCtrl.text.trim()) ?? 0;
              if (titleCtrl.text.trim().isEmpty || amt <= 0) return;
              await context.read<FamilyFinanceRepository>().addBillReminder(
                    title: titleCtrl.text,
                    amount: amt,
                    dueDayOfMonth: int.tryParse(dayCtrl.text.trim()) ?? 10,
                  );
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: Text(ctx.tr('যুক্ত করুন', 'Add')),
          ),
        ],
      ),
    );
  }

  Future<void> _openVoiceSmartEntry(BuildContext context) async {
    final spoken = await VoiceInputSheet.dictateText(
      context,
      title: context.trRead('মুখে বললেই অটো খরচ/আয় এন্ট্রি হবে', 'Voice Smart Entry'),
      exampleHint: context.trRead(
        'টাকার পরিমাণ, কী কিনলেন, কার জন্য ও কিভাবে পরিশোধ করলেন বলুন',
        'Speak amount, item, for whom & payment method',
      ),
      fieldHint: 'Bengali/English family expense or income voice entry',
      samplePhrases: const [
        'আজকে ২ কেজি রুই মাছ ৬০০ টাকা বিকাশ থেকে কিনলাম',
        'বাচ্চার জন্য প্যাম্পারস ৮৫০ টাকা পকেট থেকে',
        'রবি নাম্বারে ২০০ টাকা রিচার্জ',
        'মাসিক বেতন ৪৫০০০ টাকা ব্যাংকে পেলাম',
      ],
    );
    if (spoken == null || spoken.trim().isEmpty || !context.mounted) return;
    final repo = context.read<FamilyFinanceRepository>();
    final parsed = FamilyVoiceParser.parse(
      rawText: spoken,
      forWhomOptions: repo.forWhomOptions,
      paymentSourceOptions: repo.paymentSourceOptions,
    );
    await FamilyTransactionEntrySheet.show(
      context,
      isIncome: parsed.isIncome,
      prefill: parsed,
    );
  }

  @override
  Widget build(BuildContext context) {
    final isEn = context.isEnglish;
    final repo = context.watch<FamilyFinanceRepository>();
    final visibleTxs = _selectedPersonFilter == 'সব'
        ? repo.transactions
        : repo.transactions.where((t) => t.forWhom == _selectedPersonFilter).toList();

    return DefaultTabController(
      length: 6,
      child: Scaffold(
        appBar: AppBar(
          title: Text(context.tr('পারিবারিক খরচ হিসাব', 'Family Expense Tracker')),
          actions: [
            if (context.watch<AiConfigService>().isVoiceEnabled)
              IconButton(
                icon: const Icon(Icons.mic_rounded, color: AppColors.accent),
                tooltip: context.tr('ভয়েসে অটো এন্ট্রি', 'Voice Smart Entry'),
                onPressed: () => _openVoiceSmartEntry(context),
              ),
            IconButton(
              icon: const Icon(Icons.share_outlined),
              tooltip: context.tr('রিপোর্ট শেয়ার করুন', 'Share Summary'),
              onPressed: () {
                final text = repo.generateMonthlySummaryText(isEnglish: isEn);
                Clipboard.setData(ClipboardData(text: text));
                launchUrl(
                  Uri.https('wa.me', '/', {'text': text}),
                  mode: LaunchMode.externalApplication,
                );
              },
            ),
          ],
          bottom: TabBar(
            isScrollable: true,
            labelColor: const Color(0xFF3F51B5),
            indicatorColor: const Color(0xFF3F51B5),
            tabs: [
              Tab(text: context.tr('হিসাব', 'Ledger')),
              Tab(text: context.tr('ওয়ালেট', 'Wallets')),
              Tab(text: context.tr('ক্রেডিট কার্ড', 'Credit Cards')),
              Tab(text: context.tr('বিশ্লেষণ ও বাজেট', 'Reports & Budget')),
              Tab(text: context.tr('ঋণ/ধার-দেনা', 'Loans')),
              Tab(text: context.tr('বিল রিমাইন্ডার', 'Bill Reminders')),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            // TAB 1: Paribarik Khoroch Indigo Dashboard + Rich Ledger
            ListView(
              padding: const EdgeInsets.all(14),
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF283593), Color(0xFF3F51B5), Color(0xFF5C6BC0)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF3F51B5).withValues(alpha: 0.25),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.tr(
                          'পারিবারিক আয়-ব্যয়, ওয়ালেট, ক্রেডিট কার্ড ও বাজেট',
                          'Family income, expenses, wallets, credit cards & budgets',
                        ),
                        style: const TextStyle(color: Colors.white70, fontSize: 11.5),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '৳ ${repo.netBalance.toStringAsFixed(0)}',
                        style: const TextStyle(color: Colors.white, fontSize: 25, fontWeight: FontWeight.w900),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 14,
                        runSpacing: 6,
                        children: [
                          Text(
                            context.tr('আয়: ৳${repo.totalIncome.toStringAsFixed(0)}', 'Income: ৳${repo.totalIncome.toStringAsFixed(0)}'),
                            style: const TextStyle(color: Colors.greenAccent, fontWeight: FontWeight.w700, fontSize: 12.5),
                          ),
                          Text(
                            context.tr('ব্যয়: ৳${repo.totalExpense.toStringAsFixed(0)}', 'Expense: ৳${repo.totalExpense.toStringAsFixed(0)}'),
                            style: const TextStyle(color: Colors.amberAccent, fontWeight: FontWeight.w700, fontSize: 12.5),
                          ),
                          if (repo.totalCreditCardOutstanding > 0)
                            Text(
                              context.tr('কার্ড বকেয়া: ৳${repo.totalCreditCardOutstanding.toStringAsFixed(0)}', 'Card Due: ৳${repo.totalCreditCardOutstanding.toStringAsFixed(0)}'),
                              style: const TextStyle(color: Colors.orangeAccent, fontWeight: FontWeight.w700, fontSize: 12),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF3F51B5),
                          foregroundColor: Colors.white,
                        ),
                        icon: const Icon(Icons.remove_circle_outline, size: 17),
                        label: Text(context.tr('খরচ যোগ', 'Add Expense')),
                        onPressed: () => FamilyTransactionEntrySheet.show(context, isIncome: false),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                        ),
                        icon: const Icon(Icons.add_circle_outline, size: 17),
                        label: Text(context.tr('আয় যোগ', 'Add Income')),
                        onPressed: () => FamilyTransactionEntrySheet.show(context, isIncome: true),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),

                // Quick filter by কার উদ্দেশ্যে (For Whom)
                SizedBox(
                  height: 36,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: ['সব', ...repo.forWhomOptions].map((p) {
                      final selected = _selectedPersonFilter == p;
                      return Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: ChoiceChip(
                          visualDensity: VisualDensity.compact,
                          selected: selected,
                          label: Text(p, style: const TextStyle(fontSize: 11.5)),
                          onSelected: (_) => setState(() => _selectedPersonFilter = p),
                        ),
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(height: 10),

                if (visibleTxs.isEmpty)
                  AppEmptyState(
                    icon: Icons.account_balance_wallet_outlined,
                    title: context.tr('এখনো কোনো হিসাব নেই', 'No Transactions Yet'),
                    message: context.tr(
                      'উপরের বাটন চেপে কার উদ্দেশ্যে, কিভাবে (Cash/bKash/Bank/Card) ও পণ্যের পরিমাণসহ খরচ সংরক্ষণ করুন।',
                      'Tap Add Expense/Income to record for whom, payment source, item quantity & notes.',
                    ),
                  )
                else
                  ...visibleTxs.map((tx) {
                    final qtyText = (tx.quantity != null && tx.quantity! > 0)
                        ? ' (${tx.quantity!.toStringAsFixed(tx.quantity! % 1 == 0 ? 0 : 1)}${tx.unit.isNotEmpty ? " ${tx.unit}" : ""})'
                        : '';
                    final titleText = tx.item.isNotEmpty
                        ? '${tx.item}$qtyText • ${tx.category}'
                        : tx.category;
                    return Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      child: Padding(
                        padding: const EdgeInsets.all(11),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                CircleAvatar(
                                  radius: 16,
                                  backgroundColor: tx.isIncome
                                      ? AppColors.primaryLight
                                      : const Color(0xFF3F51B5).withValues(alpha: 0.12),
                                  child: Icon(
                                    tx.isIncome ? Icons.arrow_downward_rounded : Icons.arrow_upward_rounded,
                                    color: tx.isIncome ? AppColors.primary : const Color(0xFF3F51B5),
                                    size: 16,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    titleText,
                                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  '${tx.isIncome ? "+" : "-"}৳${tx.amount.toStringAsFixed(0)}',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w900,
                                    fontSize: 14,
                                    color: tx.isIncome ? AppColors.primary : AppColors.error,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Wrap(
                              spacing: 6,
                              runSpacing: 4,
                              children: [
                                if (!tx.isIncome)
                                  _TagPill(
                                    icon: Icons.person_outline,
                                    label: tx.forWhom,
                                    color: const Color(0xFF6D28D9),
                                  ),
                                _TagPill(
                                  icon: Icons.account_balance_wallet_outlined,
                                  label: tx.paidBy,
                                  color: const Color(0xFF1D4ED8),
                                ),
                                if (tx.eventName.isNotEmpty)
                                  _TagPill(
                                    icon: Icons.celebration_outlined,
                                    label: tx.eventName,
                                    color: const Color(0xFFD97706),
                                  ),
                                if (tx.isReimbursable)
                                  InkWell(
                                    onTap: () => repo.toggleReimbursed(tx.id),
                                    child: _TagPill(
                                      icon: tx.isReimbursed ? Icons.check_circle : Icons.pending_actions,
                                      label: tx.isReimbursed
                                          ? context.tr('অফিস ফেরত পেয়েছি', 'Reimbursed')
                                          : context.tr('অফিস থেকে ফেরত পাব', 'Pending Reimb.'),
                                      color: tx.isReimbursed ? AppColors.primary : AppColors.error,
                                    ),
                                  ),
                              ],
                            ),
                            if (tx.note.isNotEmpty) ...[
                              const SizedBox(height: 5),
                              Text(
                                '${tx.note} • ${tx.date.day}/${tx.date.month}/${tx.date.year}',
                                style: AppTextStyles.bodySmall,
                              ),
                            ],
                          ],
                        ),
                      ),
                    );
                  }),
              ],
            ),

            // TAB 2: Wallets (Cash, Bank, bKash, Nagad, Rocket + Transfer)
            const FamilyWalletsTab(),

            // TAB 3: Credit Cards (Limit, FIFO Billing Cycle, Purchase, Cash Advance, Payment)
            const FamilyCreditCardsTab(),

            // TAB 4: Reports & Budgets (By Person, By Source, Events, Charity, Budget Guard)
            FamilyReportsTab(onSetBudget: () => _openSetBudgetDialog(context)),

            // TAB 5: Loans (পাওনা / দেনা)
            ListView(
              padding: const EdgeInsets.all(14),
              children: [
                ElevatedButton.icon(
                  icon: const Icon(Icons.handshake_outlined, size: 18),
                  label: Text(context.tr('ধার-দেনা যুক্ত করুন', 'Add Loan / Debt')),
                  onPressed: () => _openAddLoanDialog(context),
                ),
                const SizedBox(height: 12),
                if (repo.loans.isEmpty)
                  AppEmptyState(
                    icon: Icons.handshake_outlined,
                    title: context.tr('কোনো ধার-দেনার হিসাব নেই', 'No Loans Recorded'),
                    message: context.tr('পাওনা ও দেনার হিসাব এখানে সংরক্ষণ করুন।', 'Track money owed and lent here.'),
                  )
                else
                  ...repo.loans.map((l) => Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          title: Text(
                            '${l.personName} — ৳${l.amount.toStringAsFixed(0)}',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              decoration: l.isSettled ? TextDecoration.lineThrough : null,
                            ),
                          ),
                          subtitle: Text(
                            '${l.isPayable ? context.tr("দেনা (দেব)", "Payable") : context.tr("পাওনা (পাব)", "Receivable")}${l.note.isNotEmpty ? " • ${l.note}" : ""}',
                            style: AppTextStyles.bodySmall,
                          ),
                          trailing: TextButton(
                            onPressed: () => repo.toggleLoanSettled(l.id),
                            child: Text(l.isSettled ? context.tr('পরিশোধিত', 'Settled') : context.tr('শোধ করুন', 'Mark Paid')),
                          ),
                        ),
                      )),
              ],
            ),

            // TAB 6: Recurring Bill Reminders
            ListView(
              padding: const EdgeInsets.all(14),
              children: [
                ElevatedButton.icon(
                  icon: const Icon(Icons.alarm_add_rounded, size: 18),
                  label: Text(context.tr('নতুন বিল রিমাইন্ডার', 'Add Bill Reminder')),
                  onPressed: () => _openAddReminderDialog(context),
                ),
                const SizedBox(height: 12),
                if (repo.reminders.isEmpty)
                  AppEmptyState(
                    icon: Icons.notifications_active_outlined,
                    title: context.tr('কোনো বিল রিমাইন্ডার নেই', 'No Bill Reminders'),
                    message: context.tr('স্কুল ফি, ইন্টারনেট বিল, ক্রেডিট কার্ড ও কিস্তির তারিখ এখানে সেট করুন।', 'Track school fees, WiFi, credit card & installment due dates.'),
                  )
                else
                  ...repo.reminders.map((r) => Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: CheckboxListTile(
                          activeColor: AppColors.primary,
                          value: r.isPaidThisMonth,
                          title: Text('${r.title} — ৳${r.amount.toStringAsFixed(0)}',
                              style: const TextStyle(fontWeight: FontWeight.w700)),
                          subtitle: Text(
                            context.tr('প্রতি মাসের ${r.dueDayOfMonth} তারিখের মধ্যে', 'Due by day ${r.dueDayOfMonth} of every month'),
                            style: AppTextStyles.bodySmall,
                          ),
                          onChanged: (_) => repo.toggleBillPaid(r.id),
                        ),
                      )),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _TagPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  const _TagPill({required this.icon, required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: color),
          ),
        ],
      ),
    );
  }
}
