import 'package:uuid/uuid.dart';
import '../data/models/expense_model.dart';
import '../data/repositories/expense_repository.dart';
import 'receipt_parser.dart';

class ReceiptConfirmHandler {
  final ExpenseRepository repository;

  ReceiptConfirmHandler({required this.repository});

  Future<List<ExpenseModel>> confirmAndSaveAll({
    required List<ReceiptLineItem> items,
    required DateTime date,
    required String paidBy,
    required String paymentMethod,
    String? receiptUrl,
    String? merchant,
  }) async {
    final List<ExpenseModel> savedList = [];

    for (final item in items) {
      final expense = ExpenseModel(
        id: const Uuid().v4(),
        date: date,
        forWhom: item.forWhom ?? 'Family',
        category: item.category ?? 'Grocery',
        item: item.item,
        quantity: item.quantity,
        unit: item.unit,
        unitPrice: item.unitPrice,
        amount: item.amount,
        paidBy: paidBy,
        paymentMethod: paymentMethod,
        note: merchant != null ? 'Merchant: $merchant' : null,
        receiptUrl: receiptUrl,
        aiExtracted: true,
        aiConfidence: item.confidence,
        enteredBy: 'Mansur Rahman',
        createdAt: DateTime.now(),
      );

      final saved = await repository.createExpense(expense);
      if (saved != null) {
        savedList.add(saved);
        await repository.recordRecentItem(saved.effectiveItem);
      }
    }

    return savedList;
  }
}
