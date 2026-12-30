import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../shared/controllers/finance_provider.dart';
import '../../../../shared/models/transaction_model.dart';
import '../../../expense/data/models/expense_model.dart';
import '../../../expense/presentation/screens/expense_edit_screen.dart';
import '../../../expense/presentation/screens/expense_entry_screen.dart';
import '../../../reports/presentation/screens/monthly_report_preview_screen.dart';
import '../../../reports/services/report_export_filter.dart';
import '../../../smart_location/presentation/screens/personal_grooming_screen.dart';
import '../../domain/member_profile_stats.dart';
import '../../domain/member_special_categories.dart';
import '../../domain/profile_expense_filter_helper.dart';
import '../../domain/profile_time_filter.dart';
import '../widgets/mansur_section_toggle.dart';
import '../widgets/profile_expense_list_tile.dart';
import '../widgets/profile_stats_summary_card.dart';
import '../widgets/profile_time_filter_bar.dart';

class MemberProfileDetailScreen extends StatefulWidget {
  final String memberName;
  final String memberBanglaName;

  const MemberProfileDetailScreen({super.key, required this.memberName, this.memberBanglaName = ''});

  @override
  State<MemberProfileDetailScreen> createState() => _MemberProfileDetailScreenState();
}

class _MemberProfileDetailScreenState extends State<MemberProfileDetailScreen> {
  ProfileTimeFilter _timeFilter = ProfileTimeFilter.monthly;
  DateTimeRange? _customRange;
  bool _isMansurOfficeSection = false;

  void _pickRange() async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
      initialDateRange: _customRange ?? DateTimeRange(start: DateTime.now().subtract(const Duration(days: 7)), end: DateTime.now()),
    );
    if (picked != null) setState(() { _customRange = picked; _timeFilter = ProfileTimeFilter.custom; });
  }

  void _editTransaction(TransactionModel tx) {
    final finance = context.read<FinanceProvider>();
    final model = ExpenseModel(
      id: tx.id,
      date: tx.date,
      forWhom: tx.forWhom ?? widget.memberName,
      category: tx.category ?? 'Other',
      subCategory: tx.subcategory,
      item: tx.item ?? tx.category ?? 'খরচ',
      quantity: tx.quantity,
      unit: tx.unit,
      unitPrice: tx.unitPrice,
      amount: tx.amount,
      paidBy: tx.paidBy,
      note: tx.note,
      enteredBy: tx.enteredBy,
      isReimbursable: tx.isReimbursable,
      createdAt: tx.createdAt,
      updatedAt: tx.updatedAt,
    );
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => ExpenseEditScreen(expense: model)),
    ).then((_) => finance.init());
  }

  void _openCategoryDrill({
    required String title,
    required Color color,
    required bool Function(TransactionModel) matcher,
  }) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => _MemberCategoryDrillScreen(
          memberName: widget.memberName,
          categoryTitle: title,
          accentColor: color,
          initialFilter: _timeFilter,
          isMansurOfficeSection: _isMansurOfficeSection,
          matcher: matcher,
          onEdit: _editTransaction,
        ),
      ),
    );
  }

  void _exportPdf(double total, List<TransactionModel> expenses) {
    final display = MemberSpecialCategories.displayName(widget.memberName);
    final title = widget.memberName.toLowerCase().contains('mansur') && _isMansurOfficeSection
        ? '$display (Office)'
        : display;
    final data = FilteredReportData(
      periodLabel: _timeFilter.labelBangla,
      fileTag: widget.memberName.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '_'),
      transactions: expenses,
      totalIncome: 0,
      totalExpense: total,
      scope: ReportScope.personWise,
      titleOverride: '$title — খরচের স্টেটমেন্ট',
    );
    Navigator.push(context, MaterialPageRoute(builder: (_) => MonthlyReportPreviewScreen(customData: data)));
  }

  @override
  Widget build(BuildContext context) {
    final finance = context.watch<FinanceProvider>();
    final isMansur = widget.memberName.toLowerCase().contains('mansur');
    final isParents = MemberSpecialCategories.isParentsMember(widget.memberName);
    final expenses = ProfileExpenseFilterHelper.filterExpenses(
      allTransactions: finance.getTransactions(),
      memberName: widget.memberName,
      timeFilter: _timeFilter,
      customRange: _customRange,
      isMansurOfficeSection: _isMansurOfficeSection,
    );
    final daysDiv = switch (_timeFilter) {
      ProfileTimeFilter.daily => 1,
      ProfileTimeFilter.weekly => 7,
      ProfileTimeFilter.yearly => 365,
      _ => 30,
    };
    final stats = MemberProfileStats.fromTransactions(expenses, daysDiv);
    final display = MemberSpecialCategories.displayName(widget.memberName);
    final title = isMansur && _isMansurOfficeSection ? '$display (Office)' : display;

    final specialDefs = isMansur && _isMansurOfficeSection
        ? const <MemberCategoryBoxDef>[]
        : MemberSpecialCategories.specialBoxesFor(widget.memberName);

    // Remaining category groups not already covered by special boxes
    final matchedIds = <String>{};
    for (final def in specialDefs) {
      for (final tx in expenses) {
        if (def.matches(tx)) matchedIds.add(tx.id);
      }
    }
    final otherCatTotals = <String, List<TransactionModel>>{};
    for (final tx in expenses) {
      if (matchedIds.contains(tx.id)) continue;
      final cat = (tx.category ?? 'Other').trim().isEmpty ? 'Other' : tx.category!.trim();
      otherCatTotals.putIfAbsent(cat, () => []).add(tx);
    }
    final otherCatsSorted = otherCatTotals.entries.toList()
      ..sort((a, b) => b.value.fold(0.0, (s, t) => s + t.amount).compareTo(a.value.fold(0.0, (s, t) => s + t.amount)));

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FB),
      appBar: AppBar(
        title: Text(title),
        actions: [
          IconButton(
            icon: const Icon(Icons.picture_as_pdf),
            tooltip: 'Download PDF Statement',
            onPressed: expenses.isEmpty ? null : () => _exportPdf(stats.totalSpent, expenses),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          if (isMansur)
            MansurSectionToggle(isOfficeSection: _isMansurOfficeSection, onToggle: (val) => setState(() => _isMansurOfficeSection = val)),
          ProfileTimeFilterBar(
            selectedFilter: _timeFilter,
            onFilterChanged: (f) => setState(() => _timeFilter = f),
            onSelectCustomRange: _pickRange,
          ),
          ProfileStatsSummaryCard(stats: stats, periodLabel: _timeFilter.labelBangla),

          // Mansur Personal Grooming & 15-Day Hygiene Log card inside Mansur's Profile
          if (isMansur && !_isMansurOfficeSection)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 2, 14, 12),
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const PersonalGroomingScreen()),
                ),
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFF00695C).withValues(alpha: 0.35), width: 1.2),
                  ),
                  child: const Row(
                    children: [
                      CircleAvatar(
                        backgroundColor: Color(0xFFE0F2F1),
                        child: Icon(Icons.clean_hands_rounded, color: Color(0xFF00695C), size: 22),
                      ),
                      SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'ব্যক্তিগত পরিচ্ছন্নতা ও গ্রুমিং লগ',
                              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF0F172A)),
                            ),
                            SizedBox(height: 2),
                            Text(
                              '১৫ দিন পর পর অ্যালার্ম, চুল-দাড়ি ও সারা বছরের তারিখ রিপোর্ট',
                              style: TextStyle(fontSize: 11.5, color: Color(0xFF475569)),
                            ),
                          ],
                        ),
                      ),
                      Icon(Icons.chevron_right_rounded, color: Color(0xFF00695C)),
                    ],
                  ),
                ),
              ),
            ),

          // Quick Add buttons for Parents (Monthly Allowance ৳5,000 & Annual Paddy)
          if (isParents)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 2, 14, 10),
              child: Row(
                children: [
                  Expanded(
                    child: FilledButton.tonalIcon(
                      icon: const Icon(Icons.payments_outlined, size: 17, color: Color(0xFF2E7D32)),
                      label: const Text('+ মাসিক ভাতা (৳৫,০০০)', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF2E7D32))),
                      style: FilledButton.styleFrom(backgroundColor: Colors.green.shade50, padding: const EdgeInsets.symmetric(vertical: 10)),
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => ExpenseEntryScreen(
                            initialForWhom: widget.memberName,
                            initialCategory: 'Monthly Allowance',
                            initialAmount: 5000,
                            initialItem: 'বাবা-মায়ের মাসিক ভাতা',
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton.tonalIcon(
                      icon: const Icon(Icons.grass_rounded, size: 17, color: Color(0xFF6D4C41)),
                      label: const Text('+ বাৎসরিক ধান', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF6D4C41))),
                      style: FilledButton.styleFrom(backgroundColor: Colors.brown.shade50, padding: const EdgeInsets.symmetric(vertical: 10)),
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => ExpenseEntryScreen(
                            initialForWhom: widget.memberName,
                            initialCategory: 'Grocery',
                            initialItem: 'বাবা-মায়ের বাৎসরিক ধান ক্রয়',
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

          // Special Highlighted Category Boxes Grid
          if (specialDefs.isNotEmpty) ...[
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: Text('প্রধান খরচের খাত (ক্লিক করে দিন/মাস/বছর দেখুন)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5, color: Color(0xFF1E293B))),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: specialDefs.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10,
                  childAspectRatio: 1.75,
                ),
                itemBuilder: (_, idx) {
                  final def = specialDefs[idx];
                  final list = expenses.where(def.matches).toList();
                  final sum = list.fold(0.0, (s, t) => s + t.amount);
                  return InkWell(
                    onTap: () => _openCategoryDrill(title: def.title, color: def.color, matcher: def.matches),
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: def.color.withValues(alpha: 0.35), width: 1.2),
                        boxShadow: [BoxShadow(color: def.color.withValues(alpha: 0.06), blurRadius: 6, offset: const Offset(0, 2))],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(6),
                                decoration: BoxDecoration(color: def.color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(8)),
                                child: Icon(def.icon, size: 17, color: def.color),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  def.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5, color: def.color),
                                ),
                              ),
                            ],
                          ),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                '৳${sum.toStringAsFixed(0)}',
                                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17, color: Color(0xFF0F172A)),
                              ),
                              Text(
                                '${list.length}টি এন্ট্রি ›',
                                style: TextStyle(fontSize: 11, color: Colors.grey.shade600, fontWeight: FontWeight.w600),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 12),
          ],

          // Other Category Boxes (Clickable)
          if (otherCatsSorted.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: Text(
                specialDefs.isNotEmpty ? 'অন্যান্য ক্যাটাগরি' : 'ক্যাটাগরি অনুযায়ী খরচ (ক্লিক করে দেখুন)',
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5, color: Color(0xFF1E293B)),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: otherCatsSorted.map((entry) {
                  final cat = entry.key;
                  final sum = entry.value.fold(0.0, (s, t) => s + t.amount);
                  return InkWell(
                    onTap: () => _openCategoryDrill(
                      title: cat,
                      color: AppColors.primary,
                      matcher: (tx) => ((tx.category ?? 'Other').trim().isEmpty ? 'Other' : tx.category!.trim()) == cat,
                    ),
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.grey.shade300),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(cat, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12.5)),
                          const SizedBox(width: 6),
                          Text('৳${sum.toStringAsFixed(0)}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5, color: AppColors.primary)),
                          const Icon(Icons.chevron_right, size: 16, color: Colors.grey),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 12),
          ],

          // All Expenses List (Editable on tap!)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 6),
            child: Text('সব খরচ (${expenses.length}টি • ট্যাপ করে এডিট করুন)', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5, color: Color(0xFF1E293B))),
          ),
          if (expenses.isEmpty)
            const Padding(
              padding: EdgeInsets.all(32),
              child: Center(child: Text('এই সময়ের মধ্যে কোনো খরচ পাওয়া যায়নি', style: TextStyle(color: AppColors.textSecondary))),
            )
          else
            ...expenses.map((tx) => ProfileExpenseListTile(transaction: tx, onTap: () => _editTransaction(tx))),
        ],
      ),
    );
  }
}

class _MemberCategoryDrillScreen extends StatefulWidget {
  final String memberName;
  final String categoryTitle;
  final Color accentColor;
  final ProfileTimeFilter initialFilter;
  final bool isMansurOfficeSection;
  final bool Function(TransactionModel) matcher;
  final void Function(TransactionModel) onEdit;

  const _MemberCategoryDrillScreen({
    required this.memberName,
    required this.categoryTitle,
    required this.accentColor,
    required this.initialFilter,
    required this.isMansurOfficeSection,
    required this.matcher,
    required this.onEdit,
  });

  @override
  State<_MemberCategoryDrillScreen> createState() => _MemberCategoryDrillScreenState();
}

class _MemberCategoryDrillScreenState extends State<_MemberCategoryDrillScreen> {
  late ProfileTimeFilter _filter;
  DateTimeRange? _customRange;

  @override
  void initState() {
    super.initState();
    _filter = widget.initialFilter;
  }

  void _pickRange() async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
      initialDateRange: _customRange ?? DateTimeRange(start: DateTime.now().subtract(const Duration(days: 30)), end: DateTime.now()),
    );
    if (picked != null) setState(() { _customRange = picked; _filter = ProfileTimeFilter.custom; });
  }

  @override
  Widget build(BuildContext context) {
    final finance = context.watch<FinanceProvider>();
    final all = ProfileExpenseFilterHelper.filterExpenses(
      allTransactions: finance.getTransactions(),
      memberName: widget.memberName,
      timeFilter: _filter,
      customRange: _customRange,
      isMansurOfficeSection: widget.isMansurOfficeSection,
    ).where(widget.matcher).toList();
    final total = all.fold(0.0, (s, t) => s + t.amount);
    final display = MemberSpecialCategories.displayName(widget.memberName);

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FB),
      appBar: AppBar(
        title: Text('$display • ${widget.categoryTitle}', style: const TextStyle(fontSize: 15.5)),
        backgroundColor: widget.accentColor,
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          ProfileTimeFilterBar(
            selectedFilter: _filter,
            onFilterChanged: (f) => setState(() => _filter = f),
            onSelectCustomRange: _pickRange,
          ),
          Container(
            margin: const EdgeInsets.fromLTRB(14, 2, 14, 10),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: widget.accentColor.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: widget.accentColor.withValues(alpha: 0.35)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${widget.categoryTitle} (${_filter.labelBangla})', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5, color: widget.accentColor)),
                    Text('মোট ${all.length}টি এন্ট্রি • ট্যাপ করে এডিট করুন', style: TextStyle(fontSize: 11.5, color: Colors.grey.shade700)),
                  ],
                ),
                Text('৳${total.toStringAsFixed(0)}', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 22, color: widget.accentColor)),
              ],
            ),
          ),
          Expanded(
            child: all.isEmpty
                ? const Center(child: Text('এই সময়ের মধ্যে কোনো খরচ পাওয়া যায়নি', style: TextStyle(color: AppColors.textSecondary)))
                : ListView.builder(
                    padding: const EdgeInsets.only(bottom: 20),
                    itemCount: all.length,
                    itemBuilder: (_, idx) => ProfileExpenseListTile(
                      transaction: all[idx],
                      onTap: () => widget.onEdit(all[idx]),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
