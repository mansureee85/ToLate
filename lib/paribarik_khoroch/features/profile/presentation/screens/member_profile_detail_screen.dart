import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../shared/controllers/finance_provider.dart';
import '../../domain/member_profile_stats.dart';
import '../../domain/profile_expense_filter_helper.dart';
import '../../domain/profile_time_filter.dart';
import '../../../reports/presentation/screens/monthly_report_preview_screen.dart';
import '../../../reports/services/report_export_filter.dart';
import '../../../../shared/models/transaction_model.dart';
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

  void _exportPdf(double total, List<TransactionModel> expenses) {
    final title = widget.memberName.toLowerCase().contains('mansur') && _isMansurOfficeSection
        ? '${widget.memberName} (Office)'
        : widget.memberName;
    final data = FilteredReportData(
      periodLabel: _timeFilter.labelBangla,
      fileTag: title.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '_'),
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
    final expenses = ProfileExpenseFilterHelper.filterExpenses(
      allTransactions: finance.getTransactions(),
      memberName: widget.memberName,
      timeFilter: _timeFilter,
      customRange: _customRange,
      isMansurOfficeSection: _isMansurOfficeSection,
    );
    final stats = MemberProfileStats.fromTransactions(expenses, _timeFilter == ProfileTimeFilter.daily ? 1 : 30);
    final title = isMansur && _isMansurOfficeSection ? '${widget.memberName} (Office)' : widget.memberName;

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
      body: Column(
        children: [
          if (isMansur)
            MansurSectionToggle(isOfficeSection: _isMansurOfficeSection, onToggle: (val) => setState(() => _isMansurOfficeSection = val)),
          ProfileTimeFilterBar(selectedFilter: _timeFilter, onFilterChanged: (f) => setState(() => _timeFilter = f), onSelectCustomRange: _pickRange),
          ProfileStatsSummaryCard(stats: stats, periodLabel: _timeFilter.labelBangla),
          Expanded(
            child: expenses.isEmpty
                ? const Center(child: Text('এই সময়ের মধ্যে কোনো খরচ পাওয়া যায়নি', style: TextStyle(color: AppColors.textSecondary)))
                : ListView.builder(
                    padding: const EdgeInsets.only(bottom: 16),
                    itemCount: expenses.length,
                    itemBuilder: (_, idx) {
                      final tx = expenses[idx];
                      return ProfileExpenseListTile(
                        transaction: tx,
                        onTap: () {
                          showDialog(
                            context: context,
                            builder: (dCtx) => AlertDialog(
                              title: Text(tx.item ?? tx.category ?? 'লেনদেন বিবরণ'),
                              content: Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('পরিমাণ: ৳${tx.amount.toStringAsFixed(0)}', style: const TextStyle(fontWeight: FontWeight.bold)),
                                  const SizedBox(height: 6),
                                  Text('ক্যাটাগরি: ${tx.category ?? '-'}'),
                                  Text('মাধ্যম: ${tx.paidBy}'),
                                  if ((tx.note ?? '').trim().isNotEmpty) ...[
                                    const SizedBox(height: 6),
                                    Text('নোট: ${tx.note}'),
                                  ],
                                ],
                              ),
                              actions: [
                                TextButton(onPressed: () => Navigator.pop(dCtx), child: const Text('বন্ধ করুন')),
                              ],
                            ),
                          );
                        },
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

