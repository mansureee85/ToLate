import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:provider/provider.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../shared/controllers/finance_provider.dart';
import '../../../../shared/enums/transaction_type.dart';
import '../../services/report_export_filter.dart';
import '../widgets/report_mindmap_card.dart';

class MonthlyReportPreviewScreen extends StatefulWidget {
  final FilteredReportData? customData;
  const MonthlyReportPreviewScreen({super.key, this.customData});

  @override
  State<MonthlyReportPreviewScreen> createState() => _MonthlyReportPreviewScreenState();
}

class _MonthlyReportPreviewScreenState extends State<MonthlyReportPreviewScreen> {
  final _captureKey = GlobalKey();
  final _transformController = TransformationController();
  bool _isExporting = false;

  @override
  void dispose() {
    _transformController.dispose();
    super.dispose();
  }

  Future<Uint8List?> _buildCrispPdfFromWidget() async {
    final boundary = _captureKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
    if (boundary == null) return null;

    final fullImage = await boundary.toImage(pixelRatio: 2.2);
    final imgW = fullImage.width.toDouble();
    final imgH = fullImage.height.toDouble();
    final pagePixelHeight = (imgW * (PdfPageFormat.a4.availableHeight / PdfPageFormat.a4.availableWidth)).floorToDouble();

    final doc = pw.Document();
    double y = 0;
    while (y < imgH) {
      final sliceH = (y + pagePixelHeight > imgH) ? (imgH - y) : pagePixelHeight;
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);
      canvas.drawRect(Rect.fromLTWH(0, 0, imgW, sliceH), Paint()..color = Colors.white);
      canvas.drawImageRect(
        fullImage,
        Rect.fromLTWH(0, y, imgW, sliceH),
        Rect.fromLTWH(0, 0, imgW, sliceH),
        Paint(),
      );
      final sliceImg = await recorder.endRecording().toImage(imgW.toInt(), sliceH.toInt());
      final byteData = await sliceImg.toByteData(format: ui.ImageByteFormat.png);
      sliceImg.dispose();
      if (byteData != null) {
        final pdfImg = pw.MemoryImage(byteData.buffer.asUint8List());
        doc.addPage(
          pw.Page(
            pageFormat: PdfPageFormat.a4,
            margin: const pw.EdgeInsets.all(16),
            build: (_) => pw.Align(
              alignment: pw.Alignment.topCenter,
              child: pw.Image(pdfImg, fit: pw.BoxFit.fitWidth),
            ),
          ),
        );
      }
      y += pagePixelHeight;
    }
    fullImage.dispose();
    return doc.save();
  }

  Future<void> _export({required bool share}) async {
    setState(() => _isExporting = true);
    try {
      final finance = context.read<FinanceProvider>();
      final fileTag = widget.customData?.fileTag ?? DateFormatter.formatMonthYear(finance.selectedDate).replaceAll(' ', '_');
      final bytes = await _buildCrispPdfFromWidget();
      if (bytes == null || !mounted) return;
      if (share) {
        await Printing.sharePdf(bytes: bytes, filename: 'ToLate_Report_$fileTag.pdf');
      } else {
        await Printing.layoutPdf(name: 'ToLate_Report_$fileTag.pdf', onLayout: (_) async => bytes);
      }
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final finance = context.watch<FinanceProvider>();
    final custom = widget.customData;
    final isCustom = custom != null;
    final scope = custom?.scope ?? ReportScope.all;
    final monthLabel = custom?.periodLabel ?? DateFormatter.formatMonthYear(finance.selectedDate);
    final bannerTitle = custom?.titleOverride ?? (isCustom ? 'ToLate খরচ হিসাব — এক্সপোর্ট রিপোর্ট' : 'ToLate খরচ হিসাব — মাসিক রিপোর্ট');
    final prevMonthDate = DateTime(finance.selectedDate.year, finance.selectedDate.month - 1, 1);
    final prevMonthLabel = DateFormatter.formatMonthYear(prevMonthDate);

    final monthTxs = List.of(custom?.transactions ?? finance.getTransactions(monthKey: finance.currentMonthKey))
      ..sort((a, b) => b.date.compareTo(a.date));
    final expenses = monthTxs
        .where((t) => t.type == TransactionType.expense || t.type == TransactionType.creditCardPurchase)
        .toList();
    final incomes = monthTxs.where((t) => t.type == TransactionType.income).toList();

    final catTotals = <String, double>{};
    final memberTotals = <String, double>{};
    for (final tx in expenses) {
      final cat = (tx.category ?? 'Other').trim();
      catTotals[cat] = (catTotals[cat] ?? 0) + tx.amount;
      final who = (tx.forWhom ?? 'Family').trim();
      memberTotals[who] = (memberTotals[who] ?? 0) + tx.amount;
    }
    final incomeBySrc = <String, double>{};
    for (final inc in incomes) {
      final src = (inc.category ?? inc.item ?? 'Income').trim();
      incomeBySrc[src] = (incomeBySrc[src] ?? 0) + inc.amount;
    }

    final sortedCats = catTotals.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final sortedMembers = memberTotals.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final top5 = List.of(expenses)..sort((a, b) => b.amount.compareTo(a.amount));
    final familyCashSpent = expenses
        .where((t) {
          final p = t.paidBy.toLowerCase();
          return p.contains('family cash') || p.contains('বাসার নগদ') || p.contains('sarmin');
        })
        .fold(0.0, (s, t) => s + t.amount);

    final income = isCustom ? custom.totalIncome : finance.thisMonthIncome;
    final prevIncome = finance.previousMonthIncome;
    final familyExp = isCustom
        ? expenses.where((t) => !t.isOffice && t.forWhom != 'Office').fold(0.0, (s, t) => s + t.amount)
        : finance.thisMonthRegularExpense;
    final prevFamilyExp = finance.previousMonthRegularExpense;
    final officeExp = isCustom
        ? expenses.where((t) => t.isOffice || t.forWhom == 'Office').fold(0.0, (s, t) => s + t.amount)
        : finance.thisMonthOfficeExpense;
    final totalExp = familyExp + officeExp;
    final prevTotalExp = finance.previousMonthExpense;
    final prevOfficeExp = (prevTotalExp - prevFamilyExp).clamp(0.0, double.infinity);

    final savings = income - familyExp;
    final savingsPct = income > 0 ? ((savings / income) * 100).toStringAsFixed(1) : '0.0';

    final activeLoans = finance.loans.where((l) => l.isActive && l.remainingAmount > 0).toList();
    final activeReceivables = finance.receivables.where((r) => r.isActive && r.remainingAmount > 0).toList();
    final cardDebt = finance.totalCreditCardDue;
    final bankLoans = activeLoans
        .where((l) => l.loanType.toLowerCase().contains('bank') || l.loanType.toLowerCase().contains('emi'))
        .toList();
    final personalLoans = activeLoans
        .where((l) => !l.loanType.toLowerCase().contains('bank') && !l.loanType.toLowerCase().contains('emi'))
        .toList();
    final bankDebt = bankLoans.fold(0.0, (s, l) => s + l.remainingAmount);
    final personalDebt = personalLoans.fold(0.0, (s, l) => s + l.remainingAmount);
    final grandDebt = cardDebt + bankDebt + personalDebt;

    final showAllDash = !isCustom || scope == ReportScope.all;
    final showExpenseSection = scope != ReportScope.incomeOnly;
    final showIncomeSection = showAllDash || scope == ReportScope.incomeOnly;
    const catPalette = [
      Color(0xFFDC2626),
      Color(0xFF0D9488),
      Color(0xFF2563EB),
      Color(0xFFD97706),
      Color(0xFF7C3AED),
      Color(0xFFDB2777),
    ];

    return Scaffold(
      backgroundColor: const Color(0xFFE5E7EB),
      appBar: AppBar(
        title: Text('রিপোর্ট প্রিভিউ • $monthLabel', style: const TextStyle(fontSize: 16)),
        actions: [
          IconButton(
            tooltip: 'জুম রিসেট',
            icon: const Icon(Icons.zoom_out_map),
            onPressed: () => _transformController.value = Matrix4.identity(),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 8, 14, 10),
          color: Colors.white,
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _isExporting ? null : () => _export(share: false),
                  icon: const Icon(Icons.download, size: 18),
                  label: const Text('ডাউনলোড / প্রিন্ট', style: TextStyle(fontWeight: FontWeight.bold)),
                  style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 12)),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton.icon(
                  onPressed: _isExporting ? null : () => _export(share: true),
                  icon: _isExporting
                      ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                      : const Icon(Icons.share, size: 18),
                  label: const Text('PDF শেয়ার করুন', style: TextStyle(fontWeight: FontWeight.bold)),
                  style: FilledButton.styleFrom(backgroundColor: AppColors.primary, padding: const EdgeInsets.symmetric(vertical: 12)),
                ),
              ),
            ],
          ),
        ),
      ),
      body: InteractiveViewer(
        transformationController: _transformController,
        minScale: 0.8,
        maxScale: 4.0,
        boundaryMargin: const EdgeInsets.all(24),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(12),
          child: RepaintBoundary(
            key: _captureKey,
            child: Container(
              color: Colors.white,
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Header Banner (overflow-safe)
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(colors: [Color(0xFF0F766E), Color(0xFF14B8A6)]),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(bannerTitle, style: const TextStyle(color: Colors.white, fontSize: 14.5, fontWeight: FontWeight.bold)),
                              const SizedBox(height: 3),
                              Text('সময়কাল: $monthLabel', style: const TextStyle(color: Colors.white70, fontSize: 11.5)),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(color: Colors.white.withOpacity(0.16), borderRadius: BorderRadius.circular(8)),
                          child: Text(DateFormatter.formatShortDate(DateTime.now()), style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w600)),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // 1. PowerPoint Split Fork Diagram (or Category Flowchart for single-scope expense exports)
                  if (showExpenseSection) ...[
                    if (showAllDash || (familyExp > 0 && officeExp > 0))
                      ExpenseForkDiagramCard(
                        totalValue: CurrencyFormatter.format(totalExp),
                        familyNode: InfographicNode(
                          label: 'পারিবারিক খরচ',
                          value: CurrencyFormatter.format(familyExp),
                          amount: familyExp,
                          color: const Color(0xFFDC2626),
                          icon: Icons.home_rounded,
                        ),
                        officeNode: InfographicNode(
                          label: 'অফিস খরচ',
                          value: CurrencyFormatter.format(officeExp),
                          amount: officeExp,
                          color: const Color(0xFF0D9488),
                          icon: Icons.business_center_rounded,
                        ),
                      )
                    else
                      DebtSpineFlowchartCard(
                        headerTitle: 'মোট খরচ (ক্যাটাগরি অনুযায়ী)',
                        headerIcon: Icons.trending_down_rounded,
                        headerStartColor: const Color(0xFFB91C1C),
                        headerEndColor: const Color(0xFFEF4444),
                        totalValue: CurrencyFormatter.format(totalExp),
                        totalAmount: totalExp,
                        items: sortedCats.take(6).toList().asMap().entries.map((entry) {
                          final color = catPalette[entry.key % catPalette.length];
                          return InfographicNode(
                            label: entry.value.key,
                            value: CurrencyFormatter.format(entry.value.value),
                            amount: entry.value.value,
                            color: color,
                            icon: Icons.label_important_rounded,
                          );
                        }).toList(),
                      ),
                  ],

                  // 2. PowerPoint Converging Mind-Map: Current Balance -> Accounts
                  if (showAllDash)
                    BalanceRadialMindMapCard(
                      totalValue: CurrencyFormatter.format(finance.totalMoneyIHave),
                      accounts: finance.accounts
                          .map((a) => InfographicNode(
                                label: a.displayName,
                                value: CurrencyFormatter.format(a.currentBalance),
                                amount: a.currentBalance,
                                color: _accountColor(a.displayName),
                              ))
                          .toList(),
                    ),

                  // 3. PowerPoint Chevron Arrow-Ribbon Flow: Total Income -> Sources
                  if (showIncomeSection)
                    IncomeChevronRibbonCard(
                      totalValue: CurrencyFormatter.format(income),
                      totalAmount: income,
                      sources: incomeBySrc.entries
                          .map((e) => InfographicNode(
                                label: e.key,
                                value: CurrencyFormatter.format(e.value),
                                amount: e.value,
                                color: const Color(0xFF059669),
                              ))
                          .toList(),
                    ),

                  // 4. PowerPoint Vertical Spine Flowchart: Total Debt -> Card / Bank / Personal (with sub-branches)
                  if (showAllDash)
                    DebtSpineFlowchartCard(
                      totalValue: CurrencyFormatter.format(grandDebt),
                      totalAmount: grandDebt,
                      items: [
                        InfographicNode(
                          label: 'ক্রেডিট কার্ড বকেয়া',
                          value: CurrencyFormatter.format(cardDebt),
                          amount: cardDebt,
                          color: AppColors.cardIndigo,
                          icon: Icons.credit_card_rounded,
                          subItems: finance.creditCards
                              .map((c) => InfographicNode(
                                    label: c.name,
                                    value: CurrencyFormatter.format(c.totalOutstanding),
                                    amount: c.totalOutstanding,
                                    color: AppColors.cardIndigo,
                                  ))
                              .toList(),
                        ),
                        InfographicNode(
                          label: 'ব্যাংক লোন',
                          value: CurrencyFormatter.format(bankDebt),
                          amount: bankDebt,
                          color: AppColors.liabilityPurple,
                          icon: Icons.account_balance_rounded,
                          subItems: bankLoans
                              .map((l) => InfographicNode(
                                    label: l.lender,
                                    value: CurrencyFormatter.format(l.remainingAmount),
                                    amount: l.remainingAmount,
                                    color: AppColors.liabilityPurple,
                                  ))
                              .toList(),
                        ),
                        InfographicNode(
                          label: 'ব্যক্তিগত ধার',
                          value: CurrencyFormatter.format(personalDebt),
                          amount: personalDebt,
                          color: Colors.deepOrange,
                          icon: Icons.people_alt_rounded,
                          subItems: personalLoans
                              .map((l) => InfographicNode(
                                    label: l.lender,
                                    value: CurrencyFormatter.format(l.remainingAmount),
                                    amount: l.remainingAmount,
                                    color: Colors.deepOrange,
                                  ))
                              .toList(),
                        ),
                      ],
                    ),

                  // Savings & Quick Highlights
                  if (showAllDash) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                      decoration: BoxDecoration(color: Colors.grey.shade100, borderRadius: BorderRadius.circular(8), border: Border.all(color: Colors.grey.shade300)),
                      child: Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        spacing: 12,
                        runSpacing: 4,
                        children: [
                          Text('নিট সঞ্চয়: ${CurrencyFormatter.format(savings)} ($savingsPct%)', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: savings >= 0 ? AppColors.incomeGreen : AppColors.expenseRed)),
                          Text('বাসার নগদ খরচ: ${CurrencyFormatter.format(familyCashSpent)}', style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold)),
                          Text('বাকি অফিস রিফান্ড: ${CurrencyFormatter.format(finance.pendingOfficeReimbursement)}', style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: Colors.teal)),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                  ],

                  // Dedicated Month-over-Month Comparison Section (for monthly full report)
                  if (!isCustom) ...[
                    _secTitle('গত মাসের সাথে তুলনা ($prevMonthLabel বনাম $monthLabel)'),
                    _comparisonTable(
                      prevLabel: prevMonthLabel,
                      currLabel: monthLabel,
                      rows: [
                        ('মোট আয়', prevIncome, income, true),
                        ('পারিবারিক খরচ', prevFamilyExp, familyExp, false),
                        ('অফিস খরচ', prevOfficeExp, officeExp, false),
                        ('সর্বমোট খরচ', prevTotalExp, totalExp, false),
                      ],
                    ),
                    const SizedBox(height: 14),
                  ],

                  if (showAllDash) ...[
                    _secTitle('ক্রেডিট কার্ড লিমিট ও বকেয়া'),
                    _table(
                      headers: const ['ক্রেডিট কার্ড', 'মোট বকেয়া', 'মোট লিমিট', 'বাকি লিমিট'],
                      rows: finance.creditCards
                          .map((c) => [c.name, CurrencyFormatter.format(c.totalOutstanding), CurrencyFormatter.format(c.creditLimit), CurrencyFormatter.format(c.availableLimit)])
                          .toList(),
                    ),
                    const SizedBox(height: 14),
                  ],

                  _secTitle('ক্যাটাগরি অনুযায়ী খরচ'),
                  _table(
                    headers: const ['ক্যাটাগরি', 'টাকা'],
                    rows: sortedCats.map((e) => [e.key, CurrencyFormatter.format(e.value)]).toList(),
                  ),
                  const SizedBox(height: 14),

                  _secTitle('সদস্য অনুযায়ী খরচ'),
                  _table(
                    headers: const ['কার জন্য', 'টাকা'],
                    rows: sortedMembers.map((e) => [e.key, CurrencyFormatter.format(e.value)]).toList(),
                  ),
                  const SizedBox(height: 14),

                  if (top5.isNotEmpty) ...[
                    _secTitle('শীর্ষ ৫টি বড় খরচ ($monthLabel)'),
                    _table(
                      headers: const ['তারিখ', 'বিবরণ', 'ক্যাটাগরি', 'টাকা'],
                      rows: top5.take(5).map((t) => [
                            DateFormatter.formatShortDate(t.date),
                            t.item ?? t.category ?? '-',
                            t.category ?? '-',
                            CurrencyFormatter.format(t.amount),
                          ]).toList(),
                    ),
                    const SizedBox(height: 14),
                  ],

                  if (activeLoans.isNotEmpty || activeReceivables.isNotEmpty) ...[
                    _secTitle('লোন ও পাওনা বিস্তারিত'),
                    if (activeLoans.isNotEmpty)
                      _table(
                        headers: const ['লোন / ধার', 'ধরন', 'মূল', 'বাকি'],
                        rows: activeLoans.map((l) => [l.lender, l.loanType, CurrencyFormatter.format(l.originalAmount), CurrencyFormatter.format(l.remainingAmount)]).toList(),
                      ),
                    if (activeReceivables.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      _table(
                        headers: const ['পাওনা (ব্যক্তি)', 'কারণ', 'মূল', 'বাকি'],
                        rows: activeReceivables.map((r) => [r.personName, r.purpose ?? '-', CurrencyFormatter.format(r.originalAmount), CurrencyFormatter.format(r.remainingAmount)]).toList(),
                      ),
                    ],
                    const SizedBox(height: 14),
                  ],

                  _secTitle('সব লেনদেন — $monthLabel (${monthTxs.length}টি)'),
                  _table(
                    headers: const ['তারিখ', 'বিবরণ', 'খাত', 'টাকা'],
                    rows: monthTxs.map((t) => [
                          DateFormatter.formatShortDate(t.date),
                          (t.item != null && t.item!.trim().isNotEmpty) ? t.item!.trim() : (t.category ?? t.type.name),
                          t.forWhom ?? '-',
                          CurrencyFormatter.format(t.amount),
                        ]).toList(),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _comparisonTable({
    required String prevLabel,
    required String currLabel,
    required List<(String, double, double, bool)> rows,
  }) {
    return Table(
      border: TableBorder.all(color: Colors.grey.shade300, width: 0.7),
      defaultVerticalAlignment: TableCellVerticalAlignment.middle,
      children: [
        TableRow(
          decoration: BoxDecoration(color: Colors.indigo.shade50),
          children: ['খাত', prevLabel, currLabel, 'পরিবর্তন']
              .map((h) => Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                    child: Text(h, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold)),
                  ))
              .toList(),
        ),
        ...rows.map((r) {
          final (label, prev, curr, higherIsBetter) = r;
          final diff = curr - prev;
          String changeText;
          Color changeColor = Colors.grey.shade700;
          if (prev <= 0 && curr <= 0) {
            changeText = '০%';
          } else if (prev <= 0) {
            changeText = 'নতুন';
            changeColor = higherIsBetter ? AppColors.incomeGreen : AppColors.expenseRed;
          } else {
            final pct = (diff / prev * 100);
            changeText = '${pct >= 0 ? '↑' : '↓'} ${pct.abs().toStringAsFixed(0)}%';
            final good = higherIsBetter ? diff >= 0 : diff <= 0;
            changeColor = good ? AppColors.incomeGreen : AppColors.expenseRed;
          }
          return TableRow(
            children: [
              Padding(padding: const EdgeInsets.all(6), child: Text(label, style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600))),
              Padding(padding: const EdgeInsets.all(6), child: Text(CurrencyFormatter.format(prev), style: const TextStyle(fontSize: 10))),
              Padding(padding: const EdgeInsets.all(6), child: Text(CurrencyFormatter.format(curr), style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold))),
              Padding(padding: const EdgeInsets.all(6), child: Text(changeText, style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: changeColor))),
            ],
          );
        }),
      ],
    );
  }

  Color _accountColor(String name) {
    final lower = name.toLowerCase();
    if (lower.contains('bkash')) return const Color(0xFFD81B60);
    if (lower.contains('nagad')) return const Color(0xFFEA580C);
    if (lower.contains('rocket')) return const Color(0xFF7C3AED);
    if (lower.contains('sarmin')) return const Color(0xFF0D9488);
    if (lower.contains('pocket')) return const Color(0xFFD97706);
    if (lower.contains('pubali') || lower.contains('bank')) return const Color(0xFF1D4ED8);
    return AppColors.balanceBlue;
  }

  Widget _secTitle(String t) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text(t, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF1A237E))),
      );

  Widget _table({required List<String> headers, required List<List<String>> rows}) {
    if (rows.isEmpty) {
      return Text('কোনো তথ্য নেই', style: TextStyle(fontSize: 11.5, color: Colors.grey.shade600));
    }
    return Table(
      border: TableBorder.all(color: Colors.grey.shade300, width: 0.7),
      defaultVerticalAlignment: TableCellVerticalAlignment.middle,
      children: [
        TableRow(
          decoration: BoxDecoration(color: Colors.indigo.shade50),
          children: headers
              .map((h) => Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                    child: Text(h, style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold)),
                  ))
              .toList(),
        ),
        ...rows.map((r) => TableRow(
              children: r
                  .map((cell) => Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
                        child: Text(cell, style: const TextStyle(fontSize: 10.5)),
                      ))
                  .toList(),
            )),
      ],
    );
  }
}
