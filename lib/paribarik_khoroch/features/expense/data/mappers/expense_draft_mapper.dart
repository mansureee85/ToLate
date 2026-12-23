import '../models/expense_draft_model.dart';
import '../models/expense_model.dart';

class ExpenseDraftMapper {
  static ExpenseDraftModel fromExpense(ExpenseModel model) {
    return ExpenseDraftModel(
      forWhom: model.forWhom,
      category: model.category,
      item: model.item,
      quantity: model.quantity,
      unit: model.unit,
      unitPrice: model.unitPrice,
      amount: model.amount,
      paidBy: model.paidBy,
      paymentMethod: model.paymentMethod,
      note: model.note,
      receiptPath: model.receiptUrl,
    );
  }

  static Map<String, dynamic> toMap(ExpenseDraftModel draft) => draft.toMap();
  static ExpenseDraftModel fromMap(Map<String, dynamic> map) =>
      ExpenseDraftModel.fromMap(map);
}

