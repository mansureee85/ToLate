import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../shared/controllers/finance_provider.dart';
import '../../../shared/enums/transaction_type.dart';

class MonthlyPdfReportService {
  static Future<void> openPreview(BuildContext context, FinanceProvider finance) async {
    final monthLabel = DateFormatter.formatMonthYear(finance.selectedDate);
    final safeMonth = monthLabel.replaceAll(' ', '_');
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => Scaffold(
          appBar: AppBar(title: Text('PDF প্রিভিউ • $monthLabel')),
          body: PdfPreview(
            pdfFileName: 'Paribarik_Report_$safeMonth.pdf',
            canChangeOrientation: false,
            canChangePageFormat: false,
            canDebug: false,
            build: (_) => buildMonthlySummaryBytes(finance),
          ),
        ),
      ),
    );
  }

  static Future<Uint8List> buildMonthlySummaryBytes(FinanceProvider finance) async {
    final doc = pw.Document();
    final monthLabel = DateFormatter.formatMonthYear(finance.selectedDate);
    final monthTxs = finance.getTransactions(monthKey: finance.currentMonthKey);

    final catTotals = <String, double>{};
    for (final tx in monthTxs) {
      if (tx.type == TransactionType.expense || tx.type == TransactionType.creditCardPurchase) {
        final cat = (tx.category ?? 'Other').trim();
        catTotals[cat] = (catTotals[cat] ?? 0) + tx.amount;
      }
    }
    final sortedCats = catTotals.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final sarminSpent = monthTxs
        .where((t) =>
            (t.type == TransactionType.expense || t.type == TransactionType.creditCardPurchase) &&
            t.paidBy.toLowerCase().contains('sarmin'))
        .fold(0.0, (s, t) => s + t.amount);

    String tk(double v) => 'BDT ${v.toStringAsFixed(0)}';

    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        build: (_) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Container(
              padding: const pw.EdgeInsets.all(14),
              decoration: pw.BoxDecoration(
                color: PdfColors.indigo900,
                borderRadius: pw.BorderRadius.circular(8),
              ),
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
                    pw.Text('PARIBARIK KHOROCH — MONTHLY REPORT', style: pw.TextStyle(color: PdfColors.white, fontSize: 15, fontWeight: pw.FontWeight.bold)),
                    pw.SizedBox(height: 3),
                    pw.Text('Month: $monthLabel', style: const pw.TextStyle(color: PdfColors.grey200, fontSize: 11)),
                  ]),
                  pw.Text('Generated: ${DateFormatter.formatShortDate(DateTime.now())}', style: const pw.TextStyle(color: PdfColors.grey200, fontSize: 10)),
                ],
              ),
            ),
            pw.SizedBox(height: 16),
            pw.Row(
              children: [
                _box('Total Income', tk(finance.thisMonthIncome), PdfColors.green800),
                pw.SizedBox(width: 10),
                _box('Family Expense', tk(finance.thisMonthRegularExpense), PdfColors.red800),
                pw.SizedBox(width: 10),
                _box('Office Expense', tk(finance.thisMonthOfficeExpense), PdfColors.teal800),
                pw.SizedBox(width: 10),
                _box('Current Balance', tk(finance.totalMoneyIHave), PdfColors.blue800),
              ],
            ),
            pw.SizedBox(height: 16),
            pw.Text('Account & Card Balances', style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold)),
            pw.SizedBox(height: 6),
            pw.TableHelper.fromTextArray(
              headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10),
              cellStyle: const pw.TextStyle(fontSize: 10),
              headerDecoration: const pw.BoxDecoration(color: PdfColors.grey200),
              headers: ['Account / Card', 'Type', 'Current Balance / Due'],
              data: [
                ...finance.accounts.map((a) => [a.displayName, 'Account', tk(a.currentBalance)]),
                ...finance.creditCards.map((c) => [c.name, 'Credit Card Due', tk(c.totalOutstanding)]),
              ],
            ),
            pw.SizedBox(height: 16),
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text('Sarmin Monthly Expense: ${tk(sarminSpent)}', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 11)),
                pw.Text('Pending Office Refund: ${tk(finance.pendingOfficeReimbursement)}', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 11)),
              ],
            ),
            pw.SizedBox(height: 14),
            pw.Text('Top Expense Categories ($monthLabel)', style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold)),
            pw.SizedBox(height: 6),
            pw.TableHelper.fromTextArray(
              headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10),
              cellStyle: const pw.TextStyle(fontSize: 10),
              headerDecoration: const pw.BoxDecoration(color: PdfColors.grey200),
              headers: ['Category', 'Amount'],
              data: sortedCats.take(12).map((e) => [e.key, tk(e.value)]).toList(),
            ),
          ],
        ),
      ),
    );

    return doc.save();
  }

  static pw.Widget _box(String label, String val, PdfColor color) => pw.Expanded(
        child: pw.Container(
          padding: const pw.EdgeInsets.all(10),
          decoration: pw.BoxDecoration(
            border: pw.Border.all(color: color, width: 1),
            borderRadius: pw.BorderRadius.circular(6),
          ),
          child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
            pw.Text(label, style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700)),
            pw.SizedBox(height: 3),
            pw.Text(val, style: pw.TextStyle(fontSize: 11.5, fontWeight: pw.FontWeight.bold, color: color)),
          ]),
        ),
      );
}
