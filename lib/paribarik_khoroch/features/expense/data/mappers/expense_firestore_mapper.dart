import '../models/expense_model.dart';
import '../../../../shared/models/transaction_model.dart';
import '../../../../shared/enums/transaction_type.dart';
import '../../../../shared/enums/reimbursement_status.dart';

class ExpenseFirestoreMapper {
  static Map<String, dynamic> toFirestore(ExpenseModel model) => model.toMap();

  static ExpenseModel fromFirestore(Map<String, dynamic> data) =>
      ExpenseModel.fromMap(data);

  /// Bridge to application-wide TransactionModel for ledger & dashboard compatibility
  static TransactionModel toTransactionModel(ExpenseModel model) {
    final isCard = model.paidBy.toLowerCase().contains('credit card') ||
        model.paidBy.toLowerCase().contains('card');
    return TransactionModel(
      id: model.id,
      type: isCard ? TransactionType.creditCardPurchase : TransactionType.expense,
      date: model.date,
      amount: model.amount,
      paidBy: model.effectivePaidBy,
      enteredBy: model.enteredBy,
      forWhom: model.effectiveForWhom,
      category: model.effectiveCategory,
      subcategory: model.subCategory,
      item: model.effectiveItem,
      quantity: model.quantity,
      unit: model.unit == 'Other' ? (model.unitCustom ?? model.unit) : model.unit,
      unitPrice: model.unitPrice,
      note: model.note,
      receiptUrl: model.receiptUrl,
      isReimbursable: model.isReimbursable,
      reimbursementStatus: model.reimbursementStatus == 'pending'
          ? ReimbursementStatus.pending
          : model.reimbursementStatus == 'done'
              ? ReimbursementStatus.settled
              : null,
    );
  }

  static ExpenseModel fromTransactionModel(TransactionModel tx) {
    return ExpenseModel(
      id: tx.id,
      date: tx.date,
      forWhom: tx.forWhom ?? 'Family',
      category: tx.category ?? 'Other',
      subCategory: tx.subcategory,
      item: tx.item ?? 'Expense',
      quantity: tx.quantity,
      unit: tx.unit,
      unitPrice: tx.unitPrice,
      amount: tx.amount,
      paidBy: tx.paidBy,
      paymentMethod: 'Cash',
      note: tx.note,
      receiptUrl: tx.receiptUrl,
      enteredBy: tx.enteredBy,
      isReimbursable: tx.isReimbursable,
      reimbursementStatus: tx.reimbursementStatus?.name,
    );
  }
}
