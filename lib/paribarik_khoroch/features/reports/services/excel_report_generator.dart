import 'dart:typed_data';
import 'package:excel/excel.dart';
import '../../../shared/models/transaction_model.dart';
import '../../../shared/enums/transaction_type.dart';

class ExcelReportGenerator {
  static Uint8List? generateMonthlyWorkbook({
    required String monthKey,
    required double totalIncome,
    required double totalExpense,
    required List<TransactionModel> transactions,
  }) {
    final excel = Excel.createExcel();

    // 1. Summary Sheet
    final summarySheet = excel['Summary'];
    summarySheet.appendRow([TextCellValue('Month'), TextCellValue(monthKey)]);
    summarySheet.appendRow([TextCellValue('Total Income'), DoubleCellValue(totalIncome)]);
    summarySheet.appendRow([TextCellValue('Total Expense'), DoubleCellValue(totalExpense)]);
    summarySheet.appendRow([TextCellValue('Net Savings'), DoubleCellValue(totalIncome - totalExpense)]);

    // 2. Income Sheet
    final incomeSheet = excel['Income'];
    incomeSheet.appendRow([
      TextCellValue('Date'),
      TextCellValue('Source'),
      TextCellValue('Received To'),
      TextCellValue('Amount'),
      TextCellValue('Note'),
    ]);
    for (final tx in transactions.where((t) => t.type == TransactionType.income)) {
      incomeSheet.appendRow([
        TextCellValue('${tx.date.year}-${tx.date.month}-${tx.date.day}'),
        TextCellValue(tx.category ?? 'Income'),
        TextCellValue(tx.receivedTo ?? tx.paidBy),
        DoubleCellValue(tx.amount),
        TextCellValue(tx.note ?? ''),
      ]);
    }

    // 3. Expenses Sheet
    final expenseSheet = excel['Expenses'];
    expenseSheet.appendRow([
      TextCellValue('Date'),
      TextCellValue('Item'),
      TextCellValue('Category'),
      TextCellValue('For Whom'),
      TextCellValue('Quantity'),
      TextCellValue('Unit'),
      TextCellValue('Paid By'),
      TextCellValue('Amount'),
      TextCellValue('Note'),
    ]);
    for (final tx in transactions.where((t) => t.type == TransactionType.expense || t.type == TransactionType.creditCardPurchase)) {
      expenseSheet.appendRow([
        TextCellValue('${tx.date.year}-${tx.date.month}-${tx.date.day}'),
        TextCellValue(tx.item ?? ''),
        TextCellValue(tx.category ?? ''),
        TextCellValue(tx.forWhom ?? ''),
        DoubleCellValue(tx.quantity ?? 0),
        TextCellValue(tx.unit ?? ''),
        TextCellValue(tx.paidBy),
        DoubleCellValue(tx.amount),
        TextCellValue(tx.note ?? ''),
      ]);
    }

    // 4. Office Expenses Sheet
    final officeSheet = excel['Office Expenses'];
    officeSheet.appendRow([
      TextCellValue('Date'),
      TextCellValue('Item'),
      TextCellValue('Subcategory'),
      TextCellValue('Entered By'),
      TextCellValue('Paid By'),
      TextCellValue('Reimbursable'),
      TextCellValue('Amount'),
    ]);
    for (final tx in transactions.where((t) => t.category == 'Office' || t.forWhom == 'Office')) {
      officeSheet.appendRow([
        TextCellValue('${tx.date.year}-${tx.date.month}-${tx.date.day}'),
        TextCellValue(tx.item ?? ''),
        TextCellValue(tx.subcategory ?? ''),
        TextCellValue(tx.enteredBy),
        TextCellValue(tx.paidBy),
        TextCellValue(tx.isReimbursable ? 'Yes' : 'No'),
        DoubleCellValue(tx.amount),
      ]);
    }

    // 5. Transport Sheet
    final transportSheet = excel['Transport'];
    transportSheet.appendRow([
      TextCellValue('Date'),
      TextCellValue('Route / Mode'),
      TextCellValue('For Whom'),
      TextCellValue('Fare'),
    ]);
    for (final tx in transactions.where((t) => t.category == 'Transport')) {
      transportSheet.appendRow([
        TextCellValue('${tx.date.year}-${tx.date.month}-${tx.date.day}'),
        TextCellValue(tx.item ?? ''),
        TextCellValue(tx.forWhom ?? ''),
        DoubleCellValue(tx.amount),
      ]);
    }

    final bytes = excel.encode();
    return bytes != null ? Uint8List.fromList(bytes) : null;
  }
}

