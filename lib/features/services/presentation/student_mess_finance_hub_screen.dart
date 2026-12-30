import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../app/app_colors.dart';
import '../../../app/app_text_styles.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/media/app_image_helper.dart';
import '../../../core/media/media_picker.dart';
import '../../../core/services/ai_config_service.dart';
import '../../../core/services/cloudinary_service.dart';
import '../../../core/services/gemini_voice_service.dart';
import '../../../core/widgets/app_labeled_field.dart';
import '../../../core/widgets/voice_input_sheet.dart';
import '../../../data/repositories/auth_repository.dart';
import '../../../data/repositories/mess_meal_repository.dart';
import '../../../data/repositories/student_expense_repository.dart';
import 'mess_meal_manager_screen.dart';

/// Complete 3-Tab Student & Mess Boarder Finance Hub:
/// - Tab 1: আমার খরচ (Personal, Education, Coaching, Transport, Income + Voice AI + Receipts)
/// - Tab 2: মেস ও মিল (Embedded MessMealManagerScreen — daily meals, bazar, meal rate)
/// - Tab 3: রিপোর্ট ও বাজেট (Breakdown, Month-vs-Month comparison, Budget Limit, WhatsApp Guardian Report)
class StudentMessFinanceHubScreen extends StatefulWidget {
  const StudentMessFinanceHubScreen({super.key});

  @override
  State<StudentMessFinanceHubScreen> createState() =>
      _StudentMessFinanceHubScreenState();
}

class _StudentMessFinanceHubScreenState
    extends State<StudentMessFinanceHubScreen> {
  StudentExpenseGroup? _selectedFilterGroup; // null = All
  bool _isVoiceParsing = false;
  String? _loadedUid;

  static const _monthsBn = [
    'জানুয়ারি', 'ফেব্রুয়ারি', 'মার্চ', 'এপ্রিল', 'মে', 'জুন',
    'জুলাই', 'আগস্ট', 'সেপ্টেম্বর', 'অক্টোবর', 'নভেম্বর', 'ডিসেম্বর',
  ];

  static const _monthsEn = [
    'January', 'February', 'March', 'April', 'May', 'June',
    'July', 'August', 'September', 'October', 'November', 'December',
  ];

  String _formatMonth(DateTime m, bool isEn) =>
      isEn ? '${_monthsEn[m.month - 1]} ${m.year}' : '${_monthsBn[m.month - 1]} ${m.year}';

  String _formatDateShort(DateTime d) {
    final now = DateTime.now();
    final isToday = d.year == now.year && d.month == now.month && d.day == now.day;
    final hh = d.hour.toString().padLeft(2, '0');
    final mm = d.minute.toString().padLeft(2, '0');
    if (isToday) return 'আজ, $hh:$mm';
    return '${d.day}/${d.month}/${d.year} • $hh:$mm';
  }

  /// Calculates the logged-in student's current month mess meal bill from MessMealRepository.
  double _computeMessMealBill(MessMealRepository messRepo, String? userName) {
    final summaries = messRepo.boarderSummaries;
    if (summaries.isEmpty) return 0;
    final cleanName = (userName ?? '').trim().toLowerCase();
    for (final s in summaries) {
      if (cleanName.isNotEmpty && s.boarder.name.toLowerCase().contains(cleanName)) {
        return s.mealCost;
      }
    }
    if (summaries.length == 1) {
      return summaries.first.mealCost;
    }
    return 0;
  }

  Future<void> _openAddTransactionSheet({required bool isIncome}) async {
    await showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: context.cardBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (_) => _AddStudentTransactionSheet(initialIsIncome: isIncome),
    );
  }

  Future<void> _handleVoiceMultiEntry() async {
    final spoken = await VoiceInputSheet.dictateText(
      context,
      title: context.trRead(
        'খরচ, আয় বা মেস মিল মুখে বলুন',
        'Speak Expenses, Allowance or Mess Meals',
      ),
      exampleHint: context.trRead(
        'একসাথে একাধিক খরচও বলতে পারেন — AI সব আলাদা করে সাজিয়ে দেবে!',
        'You can speak multiple expenses at once — AI splits them automatically!',
      ),
      fieldHint: 'Bangladeshi student expenses, coaching fee, books, snacks, rickshaw, allowance, mess meals',
      samplePhrases: const [
        'আজকে কোচিং ফি ১৫০০ টাকা দিলাম বিকাশে',
        'সকালে নাস্তা ৬০ টাকা, রিকশা ভাড়া ৪০ টাকা, ফটোকপি ৩০ টাকা আর আম্মু ৫০০০ টাকা পাঠিয়েছে',
        'আজকে আমার ২টা মিল হয়েছে আর ৫০০ টাকা বাজার জমা দিলাম',
      ],
    );
    if (spoken == null || spoken.trim().isEmpty || !mounted) return;

    setState(() => _isVoiceParsing = true);
    try {
      final aiConfig = context.read<AiConfigService>();
      final voiceService = const GeminiVoiceService();
      final items = await voiceService.parseStudentExpensesFromText(
        spokenText: spoken,
        config: aiConfig,
      );
      if (!mounted) return;
      if (items.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(context.trRead(
              'খরচের পরিমাণ বোঝা যায়নি। যেমন বলুন: "কোচিং ফি ১৫০০ টাকা দিলাম"।',
              'Could not detect an amount. Try: "Coaching fee 1500 taka".',
            )),
            backgroundColor: AppColors.error,
          ),
        );
        return;
      }
      await showModalBottomSheet<void>(
        context: context,
        useRootNavigator: true,
        isScrollControlled: true,
        backgroundColor: context.cardBg,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
        ),
        builder: (_) => _VoiceParsedPreviewSheet(
          transcript: spoken,
          initialItems: items,
        ),
      );
    } finally {
      if (mounted) setState(() => _isVoiceParsing = false);
    }
  }

  Future<void> _openBudgetDialog(StudentExpenseRepository repo) async {
    final ctrl = TextEditingController(
      text: repo.monthlyBudgetLimit > 0 ? repo.monthlyBudgetLimit.toStringAsFixed(0) : '',
    );
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(ctx.tr('মাসিক বাজেট লিমিট সেট করুন', 'Set Monthly Budget Limit')),
        content: AppLabeledField(
          label: ctx.tr('মাসিক খরচের সর্বোচ্চ সীমা (৳)', 'Monthly Spending Limit (৳)'),
          child: TextField(
            controller: ctrl,
            keyboardType: TextInputType.number,
            autofocus: true,
            decoration: AppLabeledField.decoration(hint: 'যেমন: 8000'),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(ctx.tr('বাতিল', 'Cancel')),
          ),
          FilledButton(
            onPressed: () async {
              final val = double.tryParse(ctrl.text.trim()) ?? 0;
              await repo.setMonthlyBudgetLimit(val);
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: Text(ctx.tr('সংরক্ষণ', 'Save')),
          ),
        ],
      ),
    );
  }

  void _shareGuardianWhatsApp(
    StudentExpenseRepository repo,
    MessMealRepository messRepo,
    String studentName,
  ) {
    final messDue = _computeMessMealBill(messRepo, studentName);
    final report = repo.buildGuardianWhatsappSummary(
      studentName: studentName,
      month: repo.selectedMonth,
      messMealDue: messDue,
    );
    Clipboard.setData(ClipboardData(text: report));
    launchUrl(
      Uri.https('wa.me', '/', {'text': report}),
      mode: LaunchMode.externalApplication,
    );
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(context.trRead(
          'মাসিক রিপোর্ট কপি হয়েছে ও WhatsApp ওপেন হচ্ছে!',
          'Monthly report copied & opening WhatsApp!',
        )),
        backgroundColor: AppColors.success,
      ),
    );
  }

  void _showReceiptFullScreen(String photoUrl) {
    final provider = AppImageHelper.provider(photoUrl);
    if (provider == null) return;
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.black,
        insetPadding: const EdgeInsets.all(14),
        child: Stack(
          children: [
            InteractiveViewer(
              child: Center(child: Image(image: provider, fit: BoxFit.contain)),
            ),
            Positioned(
              top: 8,
              right: 8,
              child: IconButton.filled(
                style: IconButton.styleFrom(backgroundColor: Colors.black54),
                icon: const Icon(Icons.close_rounded, color: Colors.white),
                onPressed: () => Navigator.pop(ctx),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isEn = context.isEnglish;
    final user = context.watch<AuthRepository>().currentUser;
    final uid = user?.id ?? 'guest';
    final studentName = user?.displayName ?? 'ছাত্র / বর্ডার';
    final repo = context.watch<StudentExpenseRepository>();
    final messRepo = context.watch<MessMealRepository>();

    if (_loadedUid != uid) {
      _loadedUid = uid;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) repo.ensureLoadedForUser(uid);
      });
    }

    final messMealBill = _computeMessMealBill(messRepo, studentName);

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        backgroundColor: context.scaffoldBg,
        appBar: AppBar(
          title: Text(context.tr('ছাত্র ও মেস হিসাব', 'Student & Mess Finance')),
          actions: [
            IconButton(
              icon: _isVoiceParsing
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.mic_rounded),
              tooltip: context.tr('ভয়েসে খরচ লিখুন', 'Voice Expense Entry'),
              onPressed: _isVoiceParsing ? null : _handleVoiceMultiEntry,
            ),
            IconButton(
              icon: const Icon(Icons.share_rounded),
              tooltip: context.tr('অভিভাবককে WhatsApp রিপোর্ট', 'Send Guardian Report'),
              onPressed: () => _shareGuardianWhatsApp(repo, messRepo, studentName),
            ),
          ],
          bottom: TabBar(
            labelColor: AppColors.primary,
            indicatorColor: AppColors.primary,
            labelStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
            tabs: [
              Tab(text: context.tr('আমার খরচ', 'My Expenses')),
              Tab(text: context.tr('মেস ও মিল', 'Mess & Meals')),
              Tab(text: context.tr('রিপোর্ট ও বাজেট', 'Reports')),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _buildMyExpensesTab(context, repo, messMealBill, isEn),
            const MessMealManagerScreen(embedded: true),
            _buildReportsTab(context, repo, messRepo, messMealBill, studentName, isEn),
          ],
        ),
      ),
    );
  }

  Widget _buildMyExpensesTab(
    BuildContext context,
    StudentExpenseRepository repo,
    double messMealBill,
    bool isEn,
  ) {
    final month = repo.selectedMonth;
    final income = repo.currentMonthIncome;
    final personalExp = repo.currentMonthExpense;
    final totalExp = personalExp + messMealBill;
    final balance = income - totalExp;
    final budget = repo.monthlyBudgetLimit;
    final budgetRatio = budget > 0 ? (totalExp / budget).clamp(0.0, 1.0) : 0.0;
    final overBudget = budget > 0 && totalExp > budget;

    final allMonthTx = repo.currentMonthTransactions;
    final filteredTx = _selectedFilterGroup == null
        ? allMonthTx
        : allMonthTx.where((t) => t.group == _selectedFilterGroup).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 28),
      children: [
        // Month Selector Row
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            IconButton(
              icon: const Icon(Icons.chevron_left_rounded),
              onPressed: () => repo.setSelectedMonth(DateTime(month.year, month.month - 1)),
            ),
            Text(
              _formatMonth(month, isEn),
              style: TextStyle(
                fontSize: 15.5,
                fontWeight: FontWeight.w800,
                color: context.textPrimary,
              ),
            ),
            IconButton(
              icon: const Icon(Icons.chevron_right_rounded),
              onPressed: () => repo.setSelectedMonth(DateTime(month.year, month.month + 1)),
            ),
          ],
        ),
        const SizedBox(height: 6),

        // Hero Gradient Summary Card
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF0F766E), Color(0xFF0D9488), Color(0xFF14B8A6)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(18),
            boxShadow: [
              BoxShadow(
                color: AppColors.primary.withValues(alpha: 0.25),
                blurRadius: 14,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    context.tr('হাতে অবশিষ্ট ব্যালেন্স', 'Remaining Balance'),
                    style: const TextStyle(color: Colors.white70, fontSize: 12.5),
                  ),
                  InkWell(
                    onTap: () => _openBudgetDialog(repo),
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.tune_rounded, color: Colors.white, size: 14),
                          const SizedBox(width: 4),
                          Text(
                            budget > 0
                                ? 'বাজেট: ৳${budget.toStringAsFixed(0)}'
                                : context.tr('বাজেট সেট করুন', 'Set Budget'),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                '${balance < 0 ? '-' : ''}৳${balance.abs().toStringAsFixed(0)}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _summaryMiniBox(
                      label: context.tr('মোট প্রাপ্ত / আয়', 'Total Income'),
                      value: '+৳${income.toStringAsFixed(0)}',
                      icon: Icons.arrow_downward_rounded,
                      iconColor: const Color(0xFF86EFAC),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _summaryMiniBox(
                      label: context.tr('মোট খরচ', 'Total Spent'),
                      value: '-৳${totalExp.toStringAsFixed(0)}',
                      icon: Icons.arrow_upward_rounded,
                      iconColor: const Color(0xFFFCA5A5),
                    ),
                  ),
                ],
              ),
              if (messMealBill > 0) ...[
                const SizedBox(height: 8),
                Text(
                  context.tr(
                    'এর মধ্যে মেস মিল বিল: ৳${messMealBill.toStringAsFixed(0)} + ব্যক্তিগত/পড়াশোনা: ৳${personalExp.toStringAsFixed(0)}',
                    'Includes Mess Meal: ৳${messMealBill.toStringAsFixed(0)} + Personal/Study: ৳${personalExp.toStringAsFixed(0)}',
                  ),
                  style: const TextStyle(color: Colors.white70, fontSize: 11),
                ),
              ],
              if (budget > 0) ...[
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: budgetRatio,
                    minHeight: 7,
                    backgroundColor: Colors.white24,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      overBudget ? const Color(0xFFFCA5A5) : Colors.white,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  overBudget
                      ? context.tr(
                          'সতর্কতা: মাসিক বাজেট ৳${(totalExp - budget).toStringAsFixed(0)} অতিক্রম করেছে!',
                          'Warning: Exceeded monthly budget by ৳${(totalExp - budget).toStringAsFixed(0)}!',
                        )
                      : context.tr(
                          'বাজেটের ${(budgetRatio * 100).toStringAsFixed(0)}% খরচ হয়েছে',
                          '${(budgetRatio * 100).toStringAsFixed(0)}% of budget used',
                        ),
                  style: TextStyle(
                    color: overBudget ? const Color(0xFFFEE2E2) : Colors.white70,
                    fontSize: 11,
                    fontWeight: overBudget ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),

        // 3 Quick Action Buttons
        Row(
          children: [
            Expanded(
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFFEA580C),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 11),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                icon: const Icon(Icons.remove_circle_outline_rounded, size: 18),
                label: Text(
                  context.tr('খরচ যোগ', 'Add Expense'),
                  style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                ),
                onPressed: () => _openAddTransactionSheet(isIncome: false),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF059669),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 11),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                icon: const Icon(Icons.add_circle_outline_rounded, size: 18),
                label: Text(
                  context.tr('টাকা পেয়েছি', 'Add Income'),
                  style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                ),
                onPressed: () => _openAddTransactionSheet(isIncome: true),
              ),
            ),
            const SizedBox(width: 8),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF4F46E5),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              icon: _isVoiceParsing
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : const Icon(Icons.mic_rounded, size: 18),
              label: Text(
                context.tr('ভয়েস', 'Voice'),
                style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
              ),
              onPressed: _isVoiceParsing ? null : _handleVoiceMultiEntry,
            ),
          ],
        ),
        const SizedBox(height: 14),

        // Category Group Filter Chips
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              ChoiceChip(
                selected: _selectedFilterGroup == null,
                selectedColor: AppColors.primaryLight,
                label: Text(context.tr('সব (${allMonthTx.length})', 'All (${allMonthTx.length})')),
                onSelected: (_) => setState(() => _selectedFilterGroup = null),
              ),
              const SizedBox(width: 6),
              ...StudentExpenseGroup.values.map((g) {
                final selected = _selectedFilterGroup == g;
                return Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: ChoiceChip(
                    selected: selected,
                    selectedColor: g.color.withValues(alpha: 0.18),
                    avatar: Icon(g.icon, size: 15, color: g.color),
                    label: Text(isEn ? g.labelEn : g.labelBn, style: const TextStyle(fontSize: 12)),
                    onSelected: (_) => setState(() => _selectedFilterGroup = g),
                  ),
                );
              }),
            ],
          ),
        ),
        const SizedBox(height: 12),

        if (filteredTx.isEmpty)
          Container(
            padding: const EdgeInsets.symmetric(vertical: 34, horizontal: 20),
            decoration: BoxDecoration(
              color: context.cardBg,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: context.borderCol),
            ),
            child: Column(
              children: [
                Icon(Icons.receipt_long_rounded, size: 46, color: context.textMuted),
                const SizedBox(height: 10),
                Text(
                  context.tr('এই মাসে কোনো হিসাব যুক্ত হয়নি', 'No records for this month yet'),
                  style: TextStyle(fontWeight: FontWeight.w700, color: context.textPrimary),
                ),
                const SizedBox(height: 4),
                Text(
                  context.tr(
                    'কোচিং ফি, বই-খাতা, নাস্তা, রিকশা ভাড়া বা বাসা থেকে পাওয়া টাকা — মুখে বলুন অথবা "খরচ যোগ" চাপুন।',
                    'Track coaching fees, books, snacks, transport or allowance via manual entry or Voice AI.',
                  ),
                  textAlign: TextAlign.center,
                  style: AppTextStyles.bodySmall.copyWith(color: context.textSecondary),
                ),
              ],
            ),
          )
        else
          ...filteredTx.map((tx) => _buildTransactionTile(context, repo, tx)),
      ],
    );
  }

  Widget _summaryMiniBox({
    required String label,
    required String value,
    required IconData icon,
    required Color iconColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(icon, color: iconColor, size: 18),
          const SizedBox(width: 6),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: const TextStyle(color: Colors.white70, fontSize: 10.5)),
                Text(
                  value,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTransactionTile(
    BuildContext context,
    StudentExpenseRepository repo,
    StudentTransaction tx,
  ) {
    final color = tx.group.color;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: context.cardBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: context.borderCol),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 20,
            backgroundColor: color.withValues(alpha: 0.14),
            child: Icon(tx.group.icon, color: color, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tx.categoryBn,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13.5,
                    color: context.textPrimary,
                  ),
                ),
                if (tx.note.isNotEmpty)
                  Text(
                    tx.note,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12, color: context.textSecondary),
                  ),
                const SizedBox(height: 3),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      _formatDateShort(tx.date),
                      style: TextStyle(fontSize: 11, color: context.textMuted),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                      decoration: BoxDecoration(
                        color: context.subtleBg,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        tx.paymentMethod,
                        style: TextStyle(fontSize: 10, color: context.textSecondary),
                      ),
                    ),
                    if (tx.receiptPhotoUrl != null && tx.receiptPhotoUrl!.isNotEmpty)
                      InkWell(
                        onTap: () => _showReceiptFullScreen(tx.receiptPhotoUrl!),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                          decoration: BoxDecoration(
                            color: AppColors.primary.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.receipt_rounded, size: 11, color: AppColors.primary),
                              SizedBox(width: 3),
                              Text(
                                'রসিদ দেখুন',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.primary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${tx.isIncome ? '+' : '-'}৳${tx.amount.toStringAsFixed(0)}',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 14.5,
                  color: tx.isIncome ? const Color(0xFF059669) : const Color(0xFFDC2626),
                ),
              ),
              InkWell(
                onTap: () => repo.deleteTransaction(tx.id),
                child: Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Icon(Icons.delete_outline_rounded, size: 17, color: context.textMuted),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildReportsTab(
    BuildContext context,
    StudentExpenseRepository repo,
    MessMealRepository messRepo,
    double messMealBill,
    String studentName,
    bool isEn,
  ) {
    final month = repo.selectedMonth;
    final prevMonth = DateTime(month.year, month.month - 1);
    final groups = repo.groupTotalsForMonth(month);
    final catTotals = repo.categoryTotalsForMonth(month).entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final thisMonthTotal = repo.currentMonthExpense + messMealBill;
    final prevMonthTotal = repo.totalExpenseForMonth(prevMonth);
    final diff = thisMonthTotal - prevMonthTotal;

    final groupEntries = <({String label, double amount, Color color, IconData icon})>[
      (
        label: isEn ? StudentExpenseGroup.education.labelEn : StudentExpenseGroup.education.labelBn,
        amount: groups[StudentExpenseGroup.education] ?? 0,
        color: StudentExpenseGroup.education.color,
        icon: StudentExpenseGroup.education.icon,
      ),
      (
        label: isEn ? StudentExpenseGroup.messFood.labelEn : StudentExpenseGroup.messFood.labelBn,
        amount: (groups[StudentExpenseGroup.messFood] ?? 0) + messMealBill,
        color: StudentExpenseGroup.messFood.color,
        icon: StudentExpenseGroup.messFood.icon,
      ),
      (
        label: isEn ? StudentExpenseGroup.transport.labelEn : StudentExpenseGroup.transport.labelBn,
        amount: groups[StudentExpenseGroup.transport] ?? 0,
        color: StudentExpenseGroup.transport.color,
        icon: StudentExpenseGroup.transport.icon,
      ),
      (
        label: isEn ? StudentExpenseGroup.personal.labelEn : StudentExpenseGroup.personal.labelBn,
        amount: groups[StudentExpenseGroup.personal] ?? 0,
        color: StudentExpenseGroup.personal.color,
        icon: StudentExpenseGroup.personal.icon,
      ),
    ];

    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 28),
      children: [
        // Month-vs-Month Comparison Card
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: context.cardBg,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: context.borderCol),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                context.tr('মাসভিত্তিক তুলনা', 'Month-vs-Month Comparison'),
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14, color: context.textPrimary),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(_formatMonth(month, isEn), style: TextStyle(fontSize: 11.5, color: context.textSecondary)),
                        Text(
                          '৳${thisMonthTotal.toStringAsFixed(0)}',
                          style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: context.textPrimary),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(_formatMonth(prevMonth, isEn), style: TextStyle(fontSize: 11.5, color: context.textSecondary)),
                        Text(
                          '৳${prevMonthTotal.toStringAsFixed(0)}',
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: context.textSecondary),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (prevMonthTotal > 0) ...[
                const SizedBox(height: 8),
                Text(
                  diff > 0
                      ? context.tr(
                          'গত মাসের তুলনায় ৳${diff.toStringAsFixed(0)} বেশি খরচ হয়েছে',
                          'Spent ৳${diff.toStringAsFixed(0)} more than last month',
                        )
                      : context.tr(
                          'গত মাসের তুলনায় ৳${diff.abs().toStringAsFixed(0)} সাশ্রয় হয়েছে!',
                          'Saved ৳${diff.abs().toStringAsFixed(0)} compared to last month!',
                        ),
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: diff > 0 ? const Color(0xFFDC2626) : const Color(0xFF059669),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Group Breakdown Bars
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: context.cardBg,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: context.borderCol),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                context.tr('কোন খাতে কত খরচ (%)', 'Spending by Group (%)'),
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14, color: context.textPrimary),
              ),
              const SizedBox(height: 12),
              ...groupEntries.map((g) {
                final pct = thisMonthTotal > 0 ? (g.amount / thisMonthTotal) : 0.0;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(g.icon, size: 16, color: g.color),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              g.label,
                              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5, color: context.textPrimary),
                            ),
                          ),
                          Text(
                            '৳${g.amount.toStringAsFixed(0)} (${(pct * 100).toStringAsFixed(0)}%)',
                            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5, color: g.color),
                          ),
                        ],
                      ),
                      const SizedBox(height: 5),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: LinearProgressIndicator(
                          value: pct.clamp(0.0, 1.0),
                          minHeight: 8,
                          backgroundColor: context.subtleBg,
                          valueColor: AlwaysStoppedAnimation<Color>(g.color),
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Detailed Category Breakdown
        if (catTotals.isNotEmpty) ...[
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: context.cardBg,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: context.borderCol),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.tr('বিস্তারিত ক্যাটাগরি হিসাব', 'Detailed Category Breakdown'),
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14, color: context.textPrimary),
                ),
                const SizedBox(height: 8),
                ...catTotals.map(
                  (e) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 5),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(e.key, style: TextStyle(fontSize: 13, color: context.textPrimary)),
                        Text(
                          '৳${e.value.toStringAsFixed(0)}',
                          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: context.textPrimary),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
        ],

        // Guardian WhatsApp Share Card
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFF25D366).withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFF25D366).withValues(alpha: 0.4)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.family_restroom_rounded, color: Color(0xFF128C7E)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      context.tr('অভিভাবককে মাসিক খরচের হিসাব পাঠান', 'Share Monthly Report with Parents'),
                      style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14, color: context.textPrimary),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                context.tr(
                  'এক ক্লিকেই পড়াশোনা, কোচিং, মেস মিল ও দৈনন্দিন খরচের সাজানো সারাংশ আব্বু-আম্মুর WhatsApp-এ পাঠিয়ে দিন।',
                  'Send a clean summary of your study, coaching, mess & daily expenses to parents on WhatsApp.',
                ),
                style: TextStyle(fontSize: 12, color: context.textSecondary),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF128C7E),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  icon: const Icon(Icons.share_rounded, size: 18),
                  label: Text(
                    context.tr('WhatsApp-এ রিপোর্ট পাঠান', 'Send Report on WhatsApp'),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  onPressed: () => _shareGuardianWhatsApp(repo, messRepo, studentName),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Modal Bottom Sheet to add a student expense or income with receipt photo support.
class _AddStudentTransactionSheet extends StatefulWidget {
  final bool initialIsIncome;

  const _AddStudentTransactionSheet({required this.initialIsIncome});

  @override
  State<_AddStudentTransactionSheet> createState() =>
      _AddStudentTransactionSheetState();
}

class _AddStudentTransactionSheetState extends State<_AddStudentTransactionSheet> {
  final _amountCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();
  final _customCatCtrl = TextEditingController();
  final MediaPicker _mediaPicker = getPlatformMediaPicker();

  late bool _isIncome;
  late StudentExpenseGroup _selectedGroup;
  late String _selectedCategory;
  String _paymentMethod = StudentExpenseRepository.paymentMethods.first;
  DateTime _selectedDate = DateTime.now();
  String? _receiptPhotoUrl;
  bool _isUploadingReceipt = false;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _isIncome = widget.initialIsIncome;
    if (_isIncome) {
      _selectedGroup = StudentExpenseGroup.income;
      _selectedCategory = StudentExpenseRepository.defaultIncomeCategories.first.labelBn;
    } else {
      _selectedGroup = StudentExpenseGroup.education;
      _selectedCategory = StudentExpenseRepository.defaultExpenseCategories.first.labelBn;
    }
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _noteCtrl.dispose();
    _customCatCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickReceipt(MediaSourceType source) async {
    try {
      final picked = await _mediaPicker.pickImage(
        source: source,
        maxWidth: 1200,
        maxHeight: 1600,
        imageQuality: 80,
      );
      if (picked == null || !mounted) return;
      setState(() => _isUploadingReceipt = true);
      final uploaded = await CloudinaryService.uploadImageBytes(
        bytes: picked.bytes,
        folder: 'tolate/receipts',
        fileName: 'receipt_${DateTime.now().millisecondsSinceEpoch}.jpg',
      );
      if (mounted) {
        setState(() {
          _receiptPhotoUrl = uploaded;
          _isUploadingReceipt = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _isUploadingReceipt = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(context.trRead('রসিদ ছবি আপলোড করা যায়নি।', 'Failed to upload receipt photo.')),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  Future<void> _save() async {
    final amount = double.tryParse(_amountCtrl.text.trim()) ?? 0;
    if (amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(context.trRead('সঠিক টাকার পরিমাণ লিখুন।', 'Please enter a valid amount.')),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }
    setState(() => _isSaving = true);
    try {
      await context.read<StudentExpenseRepository>().addTransaction(
            isIncome: _isIncome,
            group: _selectedGroup,
            categoryBn: _selectedCategory,
            amount: amount,
            paymentMethod: _paymentMethod,
            note: _noteCtrl.text,
            date: _selectedDate,
            receiptPhotoUrl: _receiptPhotoUrl,
          );
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(context.trRead('হিসাব সংরক্ষণ হয়েছে!', 'Transaction saved!')),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final repo = context.watch<StudentExpenseRepository>();
    final categories = _isIncome
        ? StudentExpenseRepository.defaultIncomeCategories
        : StudentExpenseRepository.defaultExpenseCategories;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        18,
        14,
        18,
        MediaQuery.of(context).viewInsets.bottom + 18,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade400,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 12),
            // Expense vs Income Toggle
            SegmentedButton<bool>(
              segments: [
                ButtonSegment(
                  value: false,
                  icon: const Icon(Icons.remove_circle_outline_rounded, size: 17),
                  label: Text(context.tr('খরচ', 'Expense')),
                ),
                ButtonSegment(
                  value: true,
                  icon: const Icon(Icons.add_circle_outline_rounded, size: 17),
                  label: Text(context.tr('আয় / টাকা পেয়েছি', 'Income')),
                ),
              ],
              selected: {_isIncome},
              onSelectionChanged: (set) {
                final next = set.first;
                setState(() {
                  _isIncome = next;
                  if (next) {
                    _selectedGroup = StudentExpenseGroup.income;
                    _selectedCategory = StudentExpenseRepository.defaultIncomeCategories.first.labelBn;
                  } else {
                    _selectedGroup = StudentExpenseGroup.education;
                    _selectedCategory = StudentExpenseRepository.defaultExpenseCategories.first.labelBn;
                  }
                });
              },
            ),
            const SizedBox(height: 14),

            // Amount Input
            AppLabeledField(
              label: context.tr('টাকার পরিমাণ (৳)', 'Amount (৳)'),
              child: TextField(
                controller: _amountCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                autofocus: true,
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                decoration: AppLabeledField.decoration(hint: 'যেমন: 1500'),
              ),
            ),
            const SizedBox(height: 14),

            // Category Chips
            Text(
              context.tr('ক্যাটাগরি নির্বাচন করুন', 'Select Category'),
              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: context.textPrimary),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                ...categories.map((c) {
                  final selected = _selectedCategory == c.labelBn;
                  return ChoiceChip(
                    visualDensity: VisualDensity.compact,
                    selected: selected,
                    selectedColor: c.group.color.withValues(alpha: 0.2),
                    avatar: Icon(c.icon, size: 15, color: c.group.color),
                    label: Text(c.labelBn, style: const TextStyle(fontSize: 11.5)),
                    onSelected: (_) => setState(() {
                      _selectedCategory = c.labelBn;
                      _selectedGroup = c.group;
                    }),
                  );
                }),
                ...repo.customCategories.map((custom) {
                  final selected = _selectedCategory == custom;
                  return ChoiceChip(
                    visualDensity: VisualDensity.compact,
                    selected: selected,
                    selectedColor: AppColors.primaryLight,
                    label: Text(custom, style: const TextStyle(fontSize: 11.5)),
                    onSelected: (_) => setState(() {
                      _selectedCategory = custom;
                      _selectedGroup = _isIncome
                          ? StudentExpenseGroup.income
                          : StudentExpenseRepository.inferGroupFromCategory(custom);
                    }),
                  );
                }),
                ActionChip(
                  visualDensity: VisualDensity.compact,
                  avatar: const Icon(Icons.add_rounded, size: 15),
                  label: Text(context.tr('নতুন', 'Custom'), style: const TextStyle(fontSize: 11.5)),
                  onPressed: () async {
                    _customCatCtrl.clear();
                    final added = await showDialog<String>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: Text(ctx.tr('নতুন ক্যাটাগরি যোগ করুন', 'Add Custom Category')),
                        content: TextField(
                          controller: _customCatCtrl,
                          autofocus: true,
                          decoration: AppLabeledField.decoration(hint: 'যেমন: জিম ফি / ল্যাব ফি'),
                        ),
                        actions: [
                          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(ctx.tr('বাতিল', 'Cancel'))),
                          FilledButton(
                            onPressed: () => Navigator.pop(ctx, _customCatCtrl.text.trim()),
                            child: Text(ctx.tr('যোগ করুন', 'Add')),
                          ),
                        ],
                      ),
                    );
                    if (added != null && added.isNotEmpty) {
                      await repo.addCustomCategory(added);
                      setState(() {
                        _selectedCategory = added;
                        _selectedGroup = _isIncome
                            ? StudentExpenseGroup.income
                            : StudentExpenseRepository.inferGroupFromCategory(added);
                      });
                    }
                  },
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Payment Method + Date Row
            Row(
              children: [
                Expanded(
                  child: AppLabeledField(
                    label: context.tr('পেমেন্ট মাধ্যম', 'Payment Method'),
                    child: DropdownButtonFormField<String>(
                      value: _paymentMethod,
                      isExpanded: true,
                      decoration: AppLabeledField.decoration(),
                      items: StudentExpenseRepository.paymentMethods
                          .map((m) => DropdownMenuItem(value: m, child: Text(m, style: const TextStyle(fontSize: 12.5))))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setState(() => _paymentMethod = v);
                      },
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: AppLabeledField(
                    label: context.tr('তারিখ', 'Date'),
                    child: InkWell(
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: _selectedDate,
                          firstDate: DateTime(2024),
                          lastDate: DateTime.now().add(const Duration(days: 30)),
                        );
                        if (picked != null) {
                          setState(() {
                            _selectedDate = DateTime(
                              picked.year,
                              picked.month,
                              picked.day,
                              DateTime.now().hour,
                              DateTime.now().minute,
                            );
                          });
                        }
                      },
                      child: InputDecorator(
                        decoration: AppLabeledField.decoration(),
                        child: Text(
                          '${_selectedDate.day}/${_selectedDate.month}/${_selectedDate.year}',
                          style: const TextStyle(fontSize: 13),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Note
            AppLabeledField(
              label: context.tr('বিবরণ / নোট (ঐচ্ছিক)', 'Note (Optional)'),
              child: TextField(
                controller: _noteCtrl,
                decoration: AppLabeledField.decoration(
                  hint: _isIncome
                      ? context.tr('যেমন: আব্বু বিকাশে পাঠিয়েছে', 'e.g. Sent by father via bKash')
                      : context.tr('যেমন: ফিজিক্স কোচিং ডিসেম্বর মাস', 'e.g. Physics coaching Dec fee'),
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Receipt Photo Attachment
            Row(
              children: [
                OutlinedButton.icon(
                  icon: _isUploadingReceipt
                      ? const SizedBox(
                          width: 15,
                          height: 15,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.camera_alt_outlined, size: 17),
                  label: Text(context.tr('রসিদ ছবি তুলুন', 'Camera Receipt'), style: const TextStyle(fontSize: 12)),
                  onPressed: _isUploadingReceipt ? null : () => _pickReceipt(MediaSourceType.camera),
                ),
                const SizedBox(width: 8),
                OutlinedButton.icon(
                  icon: const Icon(Icons.photo_library_outlined, size: 17),
                  label: Text(context.tr('গ্যালারি', 'Gallery'), style: const TextStyle(fontSize: 12)),
                  onPressed: _isUploadingReceipt ? null : () => _pickReceipt(MediaSourceType.gallery),
                ),
                if (_receiptPhotoUrl != null) ...[
                  const SizedBox(width: 8),
                  const Icon(Icons.check_circle_rounded, color: AppColors.success, size: 20),
                ],
              ],
            ),
            const SizedBox(height: 16),

            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: _isSaving ? null : _save,
              child: _isSaving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : Text(
                      context.tr('সংরক্ষণ করুন', 'Save Record'),
                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Multi-item Voice AI Preview Sheet: shows every parsed expense, income, or mess meal/bazar
/// and saves all selected items in one tap!
class _VoiceParsedPreviewSheet extends StatefulWidget {
  final String transcript;
  final List<VoiceStudentExpenseItem> initialItems;

  const _VoiceParsedPreviewSheet({
    required this.transcript,
    required this.initialItems,
  });

  @override
  State<_VoiceParsedPreviewSheet> createState() =>
      _VoiceParsedPreviewSheetState();
}

class _VoiceParsedPreviewSheetState extends State<_VoiceParsedPreviewSheet> {
  late final List<VoiceStudentExpenseItem> _items;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _items = List.of(widget.initialItems);
  }

  Future<void> _saveAll() async {
    if (_items.isEmpty) {
      Navigator.pop(context);
      return;
    }
    setState(() => _isSaving = true);
    try {
      final studentRepo = context.read<StudentExpenseRepository>();
      final messRepo = context.read<MessMealRepository>();
      final userName = context.read<AuthRepository>().currentUser?.displayName ?? 'আমি';

      int savedCount = 0;
      for (final item in _items) {
        if (item.entryType == 'mess_meal') {
          if (messRepo.boarders.isEmpty) {
            await messRepo.addBoarder(name: userName);
          }
          final targetId = messRepo.boarders.first.id;
          await messRepo.addMealEntry(
            boarderId: targetId,
            date: DateTime.now(),
            mealCount: item.amount,
            note: item.note.isNotEmpty ? item.note : widget.transcript,
          );
          savedCount++;
        } else if (item.entryType == 'mess_bazar') {
          await messRepo.addBazar(
            buyerName: userName,
            amount: item.amount,
            itemsNote: item.note.isNotEmpty ? item.note : 'ভয়েস বাজার এন্ট্রি',
          );
          savedCount++;
        } else {
          final isIncome = item.entryType == 'income';
          final group = StudentExpenseRepository.inferGroupFromCategory(
            item.categoryBn,
            isIncome: isIncome,
          );
          await studentRepo.addTransaction(
            isIncome: isIncome,
            group: group,
            categoryBn: item.categoryBn,
            amount: item.amount,
            paymentMethod: item.paymentMethod,
            note: item.note,
          );
          savedCount++;
        }
      }

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(context.trRead(
              'ভয়েস থেকে $savedCountটি হিসাব সফলভাবে সেভ হয়েছে!',
              'Saved $savedCount items from voice!',
            )),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        18,
        14,
        18,
        MediaQuery.of(context).viewInsets.bottom + 18,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.shade400,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Icon(Icons.auto_awesome_rounded, color: AppColors.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  context.tr(
                    'ভয়েস AI প্রিভিউ (${_items.length}টি আইটেম)',
                    'Voice AI Preview (${_items.length} items)',
                  ),
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: context.textPrimary),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: context.subtleBg,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              '“${widget.transcript}”',
              style: TextStyle(fontSize: 12, fontStyle: FontStyle.italic, color: context.textSecondary),
            ),
          ),
          const SizedBox(height: 12),
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 300),
            child: ListView.separated(
              shrinkWrap: true,
              itemCount: _items.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (ctx, i) {
                final item = _items[i];
                final isIncome = item.entryType == 'income';
                final isMeal = item.entryType == 'mess_meal';
                final isBazar = item.entryType == 'mess_bazar';
                final badgeColor = isIncome
                    ? const Color(0xFF059669)
                    : (isMeal || isBazar)
                        ? const Color(0xFFEA580C)
                        : const Color(0xFF4F46E5);

                return Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: context.cardBg,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: context.borderCol),
                  ),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 16,
                        backgroundColor: badgeColor.withValues(alpha: 0.14),
                        child: Icon(
                          isIncome
                              ? Icons.arrow_downward_rounded
                              : isMeal
                                  ? Icons.restaurant_rounded
                                  : Icons.receipt_rounded,
                          size: 16,
                          color: badgeColor,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.categoryBn,
                              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: context.textPrimary),
                            ),
                            Text(
                              '${item.paymentMethod}${item.note.isNotEmpty ? ' • ${item.note}' : ''}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontSize: 11, color: context.textSecondary),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        isMeal
                            ? '${item.amount} মিল'
                            : '${isIncome ? '+' : '-'}৳${item.amount.toStringAsFixed(0)}',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 14,
                          color: badgeColor,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close_rounded, size: 18),
                        onPressed: () => setState(() => _items.removeAt(i)),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 14),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            icon: _isSaving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                  )
                : const Icon(Icons.check_circle_outline_rounded),
            label: Text(
              context.tr('সবগুলো সেভ করুন (${_items.length})', 'Save All (${_items.length})'),
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5),
            ),
            onPressed: _isSaving || _items.isEmpty ? null : _saveAll,
          ),
        ],
      ),
    );
  }
}
