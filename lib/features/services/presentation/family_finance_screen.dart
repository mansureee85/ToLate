import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../app/app_colors.dart';
import '../../../app/app_text_styles.dart';
import '../../../app/route_names.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/services/ai_config_service.dart';
import '../../../core/services/settings_preferences_service.dart';
import '../../../core/widgets/app_empty_state.dart';
import '../../../core/widgets/app_labeled_field.dart';
import '../../../core/widgets/voice_input_sheet.dart';
import '../../../data/repositories/family_finance_repository.dart';
import 'widgets/family_credit_cards_tab.dart';

/// Complete Family Expense & Finance Tracker (Paribarik Khoroch) integrated into ToLate.
class FamilyFinanceScreen extends StatelessWidget {
  const FamilyFinanceScreen({super.key});

  void _openAddTransactionDialog(BuildContext context, {required bool isIncome}) {
    final categories = isIncome
        ? FamilyFinanceRepository.incomeCategories
        : FamilyFinanceRepository.expenseCategories;
    String selectedCategory = categories.first;
    final amountCtrl = TextEditingController();
    final noteCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(
            isIncome
                ? ctx.tr('নতুন আয় যুক্ত করুন', 'Add Income')
                : ctx.tr('নতুন পারিবারিক খরচ যুক্ত করুন', 'Add Family Expense'),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AppLabeledField(
                  label: ctx.tr('ক্যাটাগরি', 'Category'),
                  child: DropdownButtonFormField<String>(
                    isExpanded: true,
                    value: selectedCategory,
                    decoration: AppLabeledField.decoration(),
                    items: categories.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                    onChanged: (v) => setDialogState(() => selectedCategory = v ?? selectedCategory),
                  ),
                ),
                const SizedBox(height: 10),
                AppLabeledField(
                  label: ctx.tr('টাকার পরিমাণ (৳)', 'Amount (BDT)'),
                  child: TextField(
                    controller: amountCtrl,
                    keyboardType: TextInputType.number,
                    decoration: AppLabeledField.decoration(hint: '1500'),
                  ),
                ),
                const SizedBox(height: 10),
                AppLabeledField(
                  label: ctx.tr('বিবরণ / নোট', 'Note'),
                  child: TextField(
                    controller: noteCtrl,
                    maxLines: 2,
                    decoration: AppLabeledField.decoration(
                      hint: ctx.tr('যেমন: কাঁচাবাজার ও মাছ কেনা', 'e.g. Grocery & fish'),
                    ).copyWith(
                      suffixIcon: ctx.read<AiConfigService>().isVoiceEnabled
                          ? IconButton(
                              icon: const Icon(Icons.mic_rounded, color: AppColors.accent, size: 19),
                              onPressed: () async {
                                final spoken = await VoiceInputSheet.dictateText(
                                  ctx,
                                  title: ctx.trRead('খরচ বা আয়ের বিবরণ বলুন', 'Speak Transaction Note'),
                                  exampleHint: ctx.trRead('কী বাবদ খরচ/আয় হয়েছে বলুন', 'Say what this was for'),
                                  fieldHint: 'Family expense or income note',
                                  samplePhrases: const [
                                    'মাসিক বাজার ও সবজি কেনা',
                                    'বাচ্চার স্কুলের মাসিক বেতন',
                                    'বিদ্যুৎ ও গ্যাস বিল পরিশোধ',
                                  ],
                                );
                                if (spoken != null && spoken.isNotEmpty) {
                                  noteCtrl.text = spoken;
                                }
                              },
                            )
                          : null,
                    ),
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
                if (amt <= 0) return;
                await context.read<FamilyFinanceRepository>().addTransaction(
                      isIncome: isIncome,
                      category: selectedCategory,
                      amount: amt,
                      note: noteCtrl.text,
                    );
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: Text(ctx.tr('সংরক্ষণ', 'Save')),
            ),
          ],
        ),
      ),
    );
  }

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
                  label: ctx.tr('ব্যক্তির নাম', 'Person Name'),
                  child: TextField(
                    controller: personCtrl,
                    decoration: AppLabeledField.decoration(hint: ctx.tr('যেমন: কামাল ভাই', 'e.g. Kamal')),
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
                  label: ctx.tr('মন্তব্য (ঐচ্ছিক)', 'Note (Optional)'),
                  child: TextField(
                    controller: noteCtrl,
                    decoration: AppLabeledField.decoration(hint: ctx.tr('কবে ফেরত দেওয়া হবে', 'Due date / note')),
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
              child: Text(ctx.tr('সংরক্ষণ', 'Save')),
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

  @override
  Widget build(BuildContext context) {
    final isEn = context.isEnglish;
    final repo = context.watch<FamilyFinanceRepository>();

    return DefaultTabController(
      length: 5,
      child: Scaffold(
        appBar: AppBar(
          title: Text(context.tr('পারিবারিক খরচ হিসাব', 'Family Expense Tracker')),
          actions: [
            IconButton(
              icon: const Icon(Icons.restaurant_menu_rounded, size: 20),
              tooltip: context.tr('মেস মিল মোডে যান', 'Switch to Mess Meal Mode'),
              onPressed: () async {
                try {
                  await context.read<SettingsPreferencesService>().setMessMode(true);
                } catch (_) {}
                if (context.mounted) {
                  try {
                    context.go(RouteNames.messMealManager);
                  } catch (_) {}
                }
              },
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
            labelColor: AppColors.primary,
            indicatorColor: AppColors.primary,
            tabs: [
              Tab(text: context.tr('আয় ও ব্যয়', 'Income/Expense')),
              Tab(text: context.tr('ক্রেডিট কার্ড', 'Credit Cards')),
              Tab(text: context.tr('বাজেট', 'Budgets')),
              Tab(text: context.tr('ঋণ/ধার-দেনা', 'Loans')),
              Tab(text: context.tr('বিল রিমাইন্ডার', 'Bill Reminders')),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            // TAB 1: Dashboard + Income/Expense
            ListView(
              padding: const EdgeInsets.all(14),
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [AppColors.primaryDark, AppColors.primary],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.tr(
                          'পারিবারিক আয়-ব্যয়, ক্রেডিট কার্ড ও বাজেট হিসাব-নিকাশ',
                          'Track daily family income, expenses, credit cards & budgets',
                        ),
                        style: const TextStyle(color: Colors.white70, fontSize: 12),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '৳ ${repo.netBalance.toStringAsFixed(0)}',
                        style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w900),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              context.tr('মোট আয়: ৳${repo.totalIncome.toStringAsFixed(0)}', 'Income: ৳${repo.totalIncome.toStringAsFixed(0)}'),
                              style: const TextStyle(color: Colors.greenAccent, fontWeight: FontWeight.w700, fontSize: 12.5),
                            ),
                          ),
                          Expanded(
                            child: Text(
                              context.tr('মোট ব্যয়: ৳${repo.totalExpense.toStringAsFixed(0)}', 'Expense: ৳${repo.totalExpense.toStringAsFixed(0)}'),
                              style: const TextStyle(color: Colors.amberAccent, fontWeight: FontWeight.w700, fontSize: 12.5),
                            ),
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
                        style: ElevatedButton.styleFrom(backgroundColor: AppColors.error, foregroundColor: Colors.white),
                        icon: const Icon(Icons.remove_circle_outline, size: 17),
                        label: Text(context.tr('খরচ যোগ', 'Add Expense')),
                        onPressed: () => _openAddTransactionDialog(context, isIncome: false),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ElevatedButton.icon(
                        icon: const Icon(Icons.add_circle_outline, size: 17),
                        label: Text(context.tr('আয় যোগ', 'Add Income')),
                        onPressed: () => _openAddTransactionDialog(context, isIncome: true),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                if (repo.transactions.isEmpty)
                  AppEmptyState(
                    icon: Icons.account_balance_wallet_outlined,
                    title: context.tr('এখনো কোনো হিসাব নেই', 'No Transactions Yet'),
                    message: context.tr(
                      'উপরের বাটন চেপে আপনার পরিবারের প্রতিদিনের আয় ও খরচ (ভয়েসসহ) সংরক্ষণ করুন।',
                      'Tap above to record daily family income and expenses (with voice input).',
                    ),
                  )
                else
                  ...repo.transactions.map((t) => Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: t.isIncome ? AppColors.primaryLight : Colors.red.shade50,
                            child: Icon(
                              t.isIncome ? Icons.arrow_downward_rounded : Icons.arrow_upward_rounded,
                              color: t.isIncome ? AppColors.primary : AppColors.error,
                              size: 18,
                            ),
                          ),
                          title: Text(t.category, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
                          subtitle: Text(
                            '${t.note.isNotEmpty ? "${t.note} • " : ""}${t.date.day}/${t.date.month}/${t.date.year}',
                            style: AppTextStyles.bodySmall,
                          ),
                          trailing: Text(
                            '${t.isIncome ? "+" : "-"}৳${t.amount.toStringAsFixed(0)}',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              color: t.isIncome ? AppColors.primary : AppColors.error,
                            ),
                          ),
                        ),
                      )),
              ],
            ),

            // TAB 2: Credit Cards (ক্রেডিট কার্ড — Limit, Billing Cycle, Purchase, Payment)
            const FamilyCreditCardsTab(),

            // TAB 3: Category Budgets
            ListView(
              padding: const EdgeInsets.all(14),
              children: [
                ElevatedButton.icon(
                  icon: const Icon(Icons.pie_chart_outline_rounded, size: 18),
                  label: Text(context.tr('ক্যাটাগরি বাজেট সেট করুন', 'Set Category Budget')),
                  onPressed: () => _openSetBudgetDialog(context),
                ),
                const SizedBox(height: 12),
                if (repo.categoryBudgets.isEmpty)
                  AppEmptyState(
                    icon: Icons.savings_outlined,
                    title: context.tr('কোনো বাজেট সেট করা হয়নি', 'No Budgets Set'),
                    message: context.tr('বাজার, বিদ্যুৎ বা স্কুল ফির মাসিক বাজেট নির্ধারণ করে খরচ নিয়ন্ত্রণে রাখুন।', 'Set monthly limits per category to stay on budget.'),
                  )
                else
                  ...repo.categoryBudgets.entries.map((entry) {
                    final spent = repo.spentForCategory(entry.key);
                    final ratio = (spent / entry.value).clamp(0.0, 1.0);
                    final isOver = spent > entry.value;
                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(child: Text(entry.key, style: const TextStyle(fontWeight: FontWeight.w700))),
                                Text(
                                  '৳${spent.toStringAsFixed(0)} / ৳${entry.value.toStringAsFixed(0)}',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    color: isOver ? AppColors.error : AppColors.primary,
                                    fontSize: 12.5,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            LinearProgressIndicator(
                              value: ratio,
                              minHeight: 8,
                              borderRadius: BorderRadius.circular(6),
                              color: isOver ? AppColors.error : AppColors.primary,
                              backgroundColor: AppColors.surfaceVariant,
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
              ],
            ),

            // TAB 3: Loans (পাওনা / দেনা)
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

            // TAB 4: Recurring Bill Reminders (School Fee, Internet, Credit Card, Installment)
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
