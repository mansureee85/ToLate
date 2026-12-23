import 'dart:typed_data';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../../../shared/models/transaction_model.dart';
import '../../../shared/enums/transaction_type.dart';

class PdfReportGenerator {
  static Future<Uint8List> generateMonthlyReport({
    required String monthKey,
    required double totalIncome,
    required double totalExpense,
    required double netBalance,
    required List<TransactionModel> transactions,
  }) async {
    final pdf = pw.Document();

    final incomeList = transactions.where((t) => t.type == TransactionType.income).toList();
    final expenseList = transactions.where((t) => t.type == TransactionType.expense || t.type == TransactionType.creditCardPurchase).toList();

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        build: (pw.Context context) {
          return [
            pw.Header(
              level: 0,
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text('Paribarik Khoroch — Financial Report', style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold)),
                  pw.Text('Month: $monthKey', style: const pw.TextStyle(fontSize: 14)),
                ],
              ),
            ),
            pw.SizedBox(height: 12),
            pw.Container(
              padding: const pw.EdgeInsets.all(10),
              decoration: pw.BoxDecoration(
                border: pw.Border.all(color: PdfColors.grey),
                borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
              ),
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceAround,
                children: [
                  pw.Column(children: [
                    pw.Text('Total Income', style: const pw.TextStyle(fontSize: 11)),
                    pw.Text('Tk $totalIncome', style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold, color: PdfColors.green)),
                  ]),
                  pw.Column(children: [
                    pw.Text('Total Expense', style: const pw.TextStyle(fontSize: 11)),
                    pw.Text('Tk $totalExpense', style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold, color: PdfColors.red)),
                  ]),
                  pw.Column(children: [
                    pw.Text('Net Savings / Balance', style: const pw.TextStyle(fontSize: 11)),
                    pw.Text('Tk $netBalance', style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold, color: PdfColors.blue)),
                  ]),
                ],
              ),
            ),
            pw.SizedBox(height: 18),
            pw.Text('Expenses Breakdown', style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
            pw.SizedBox(height: 6),
            pw.Table.fromTextArray(
              headers: ['Date', 'Item / Category', 'For Whom', 'Paid By', 'Amount'],
              data: expenseList.map((e) => [
                '${e.date.day}/${e.date.month}',
                e.item ?? e.category ?? '',
                e.forWhom ?? '',
                e.paidBy,
                'Tk ${e.amount}',
              ]).toList(),
            ),
            pw.SizedBox(height: 18),
            pw.Text('Income Entries', style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
            pw.SizedBox(height: 6),
            pw.Table.fromTextArray(
              headers: ['Date', 'Source', 'Received To', 'Amount'],
              data: incomeList.map((i) => [
                '${i.date.day}/${i.date.month}',
                i.category ?? 'Income',
                i.receivedTo ?? i.paidBy,
                'Tk ${i.amount}',
              ]).toList(),
            ),
          ];
        },
      ),
    );

    return pdf.save();
  }

  static Future<void> shareOrPrintPdf(Uint8List bytes, String filename) async {
    await Printing.sharePdf(bytes: bytes, filename: filename);
  }
}

