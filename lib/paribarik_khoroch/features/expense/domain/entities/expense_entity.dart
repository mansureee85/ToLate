class ExpenseEntity {
  final String id;
  final DateTime date;
  final String month;
  final String forWhom;
  final String category;
  final String item;
  final double? quantity;
  final String? unit;
  final double? unitPrice;
  final double amount;
  final String paidBy;
  final String paymentMethod;
  final String? note;
  final String? receiptUrl;
  final bool isReimbursable;
  final bool isDeleted;

  const ExpenseEntity({
    required this.id,
    required this.date,
    required this.month,
    required this.forWhom,
    required this.category,
    required this.item,
    this.quantity,
    this.unit,
    this.unitPrice,
    required this.amount,
    required this.paidBy,
    required this.paymentMethod,
    this.note,
    this.receiptUrl,
    this.isReimbursable = false,
    this.isDeleted = false,
  });
}

