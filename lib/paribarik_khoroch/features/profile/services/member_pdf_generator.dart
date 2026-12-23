import 'dart:typed_data';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../../../shared/models/transaction_model.dart';
import '../../../core/utils/date_formatter.dart';

class MemberPdfGenerator {
  static Future<Uint8List> generateStatement({
    required String memberName,
    required String periodLabel,
    required double totalAmount,
    required List<TransactionModel> transactions,
  }) async {
    final pdf = pw.Document();

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (pw.Context context) {
          return [
            pw.Header(
              level: 0,
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text('Paribarik Khoroch - Member Statement', style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold)),
                      pw.Text('Member: $memberName', style: pw.TextStyle(fontSize: 14, color: PdfColors.blueGrey800)),
                    ],
                  ),
                  pw.Text('Period: $periodLabel', style: const pw.TextStyle(fontSize: 12, color: PdfColors.grey700)),
                ],
              ),
            ),
            pw.SizedBox(height: 12),
            pw.Container(
              padding: const pw.EdgeInsets.all(12),
              decoration: pw.BoxDecoration(
                color: PdfColors.grey100,
                borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
                border: pw.Border.all(color: PdfColors.grey300),
              ),
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text('Total Expenses: Tk ${totalAmount.toStringAsFixed(2)}', style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold, color: PdfColors.red800)),
                  pw.Text('Total Entries: ${transactions.length}', style: const pw.TextStyle(fontSize: 12)),
                ],
              ),
            ),
            pw.SizedBox(height: 16),
            pw.TableHelper.fromTextArray(
              headers: ['Date', 'Item / Description', 'Category', 'Paid By', 'Amount (Tk)'],
              data: transactions.map((t) => [
                DateFormatter.formatShortDate(t.date),
                t.item ?? t.category ?? 'Expense',
                t.category ?? '-',
                t.paidBy,
                t.amount.toStringAsFixed(2),
              ]).toList(),
              headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, color: PdfColors.white, fontSize: 10),
              headerDecoration: const pw.BoxDecoration(color: PdfColors.blueGrey800),
              cellStyle: const pw.TextStyle(fontSize: 9),
              cellAlignment: pw.Alignment.centerLeft,
              cellAlignments: {4: pw.Alignment.centerRight},
              rowDecoration: const pw.BoxDecoration(border: pw.Border(bottom: pw.BorderSide(color: PdfColors.grey200, width: 0.5))),
            ),
          ];
        },
      ),
    );

    return pdf.save();
  }

  static Future<void> printOrShare({
    required String memberName,
    required String periodLabel,
    required double totalAmount,
    required List<TransactionModel> transactions,
  }) async {
    final bytes = await generateStatement(
      memberName: memberName,
      periodLabel: periodLabel,
      totalAmount: totalAmount,
      transactions: transactions,
    );
    await Printing.sharePdf(
      bytes: bytes,
      filename: '${memberName.replaceAll(" ", "_")}_statement.pdf',
    );
  }
}

