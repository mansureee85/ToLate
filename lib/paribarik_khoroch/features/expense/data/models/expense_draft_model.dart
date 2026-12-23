class ExpenseDraftModel {
  final String? forWhom;
  final String? category;
  final String? item;
  final double? quantity;
  final String? unit;
  final double? unitPrice;
  final double? amount;
  final String? paidBy;
  final String? paymentMethod;
  final String? note;
  final String? receiptPath;

  const ExpenseDraftModel({
    this.forWhom,
    this.category,
    this.item,
    this.quantity,
    this.unit,
    this.unitPrice,
    this.amount,
    this.paidBy,
    this.paymentMethod,
    this.note,
    this.receiptPath,
  });

  Map<String, dynamic> toMap() => {
        'forWhom': forWhom,
        'category': category,
        'item': item,
        'quantity': quantity,
        'unit': unit,
        'unitPrice': unitPrice,
        'amount': amount,
        'paidBy': paidBy,
        'paymentMethod': paymentMethod,
        'note': note,
        'receiptPath': receiptPath,
      };

  factory ExpenseDraftModel.fromMap(Map<String, dynamic> map) {
    return ExpenseDraftModel(
      forWhom: map['forWhom'],
      category: map['category'],
      item: map['item'],
      quantity: (map['quantity'] as num?)?.toDouble(),
      unit: map['unit'],
      unitPrice: (map['unitPrice'] as num?)?.toDouble(),
      amount: (map['amount'] as num?)?.toDouble(),
      paidBy: map['paidBy'],
      paymentMethod: map['paymentMethod'],
      note: map['note'],
      receiptPath: map['receiptPath'],
    );
  }
}

