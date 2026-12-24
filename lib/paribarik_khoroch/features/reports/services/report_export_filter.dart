import '../../../shared/enums/transaction_type.dart';
import '../../../shared/models/transaction_model.dart';

enum ReportPeriod { selectedMonth, last3Months, last6Months, fullYear, custom }

enum ReportScope { all, officeOnly, familyPersonal, personWise, incomeOnly }

class FilteredReportData {
  final String periodLabel;
  final String fileTag;
  final List<TransactionModel> transactions;
  final double totalIncome;
  final double totalExpense;
  final ReportScope scope;
  final String? titleOverride;

  const FilteredReportData({
    required this.periodLabel,
    required this.fileTag,
    required this.transactions,
    required this.totalIncome,
    required this.totalExpense,
    this.scope = ReportScope.all,
    this.titleOverride,
  });

  double get netBalance => totalIncome - totalExpense;
}

class ReportExportFilter {
  static FilteredReportData build({
    required List<TransactionModel> allTransactions,
    required DateTime selectedDate,
    required ReportPeriod period,
    required ReportScope scope,
    required bool hasOfficeAccess,
    String? personName,
    DateTime? customStart,
    DateTime? customEnd,
  }) {
    final (start, end, pLabel, pTag) = _resolveRange(selectedDate, period, customStart, customEnd);
    final base = allTransactions.where((t) {
      if (t.isPending) return false;
      final d = DateTime(t.date.year, t.date.month, t.date.day);
      if (d.isBefore(start) || d.isAfter(end)) return false;
      if (!hasOfficeAccess && (t.isOffice || t.forWhom == 'Office')) return false;
      return true;
    }).toList();

    final filtered = base.where((t) => _matchesScope(t, scope, personName)).toList()
      ..sort((a, b) => a.date.compareTo(b.date));

    final income = filtered.where((t) => t.type == TransactionType.income).fold(0.0, (s, t) => s + t.amount);
    final expense = filtered
        .where((t) => t.type == TransactionType.expense || t.type == TransactionType.creditCardPurchase)
        .fold(0.0, (s, t) => s + t.amount);

    final sTag = scope == ReportScope.personWise && personName != null ? personName.toLowerCase().replaceAll(' ', '_') : scope.name;
    return FilteredReportData(
      periodLabel: '$pLabel (${_scopeLabel(scope, personName)})',
      fileTag: '${pTag}_$sTag',
      transactions: filtered,
      totalIncome: income,
      totalExpense: expense,
      scope: scope,
    );
  }

  static (DateTime, DateTime, String, String) _resolveRange(DateTime sel, ReportPeriod p, DateTime? cs, DateTime? ce) {
    final monthEnd = DateTime(sel.year, sel.month + 1, 0);
    return switch (p) {
      ReportPeriod.selectedMonth => (DateTime(sel.year, sel.month, 1), monthEnd, '${sel.year}-${sel.month.toString().padLeft(2, '0')}', '${sel.year}_${sel.month}'),
      ReportPeriod.last3Months => (DateTime(sel.year, sel.month - 2, 1), monthEnd, 'Last 3 Months', 'last_3m_${sel.year}_${sel.month}'),
      ReportPeriod.last6Months => (DateTime(sel.year, sel.month - 5, 1), monthEnd, 'Last 6 Months', 'last_6m_${sel.year}_${sel.month}'),
      ReportPeriod.fullYear => (DateTime(sel.year, 1, 1), DateTime(sel.year, 12, 31), 'Full Year ${sel.year}', 'year_${sel.year}'),
      ReportPeriod.custom => (
          DateTime((cs ?? sel).year, (cs ?? sel).month, (cs ?? sel).day),
          DateTime((ce ?? sel).year, (ce ?? sel).month, (ce ?? sel).day),
          '${_fmt(cs ?? sel)} to ${_fmt(ce ?? sel)}',
          'custom_${_fmt(cs ?? sel)}_${_fmt(ce ?? sel)}',
        ),
    };
  }

  static bool _matchesScope(TransactionModel t, ReportScope scope, String? person) {
    final isOffice = t.isOffice || t.forWhom == 'Office';
    return switch (scope) {
      ReportScope.all => true,
      ReportScope.officeOnly => isOffice,
      ReportScope.familyPersonal => !isOffice && (t.type == TransactionType.expense || t.type == TransactionType.creditCardPurchase),
      ReportScope.incomeOnly => t.type == TransactionType.income,
      ReportScope.personWise => person != null && (t.forWhom ?? '').toLowerCase().contains(person.split(' ').first.toLowerCase()),
    };
  }

  static String _scopeLabel(ReportScope s, String? p) => switch (s) {
        ReportScope.all => 'All',
        ReportScope.officeOnly => 'Office',
        ReportScope.familyPersonal => 'Family & Personal',
        ReportScope.incomeOnly => 'Income Only',
        ReportScope.personWise => p ?? 'Person',
      };

  static String _fmt(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}
