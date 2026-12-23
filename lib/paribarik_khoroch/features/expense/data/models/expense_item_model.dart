class ExpenseItemModel {
  final String id;
  final String name;
  final double? quantity;
  final String? unit;
  final double? unitPrice;
  final double amount;
  final String? category;

  const ExpenseItemModel({
    required this.id,
    required this.name,
    this.quantity,
    this.unit,
    this.unitPrice,
    required this.amount,
    this.category,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'quantity': quantity,
        'unit': unit,
        'unitPrice': unitPrice,
        'amount': amount,
        'category': category,
      };

  factory ExpenseItemModel.fromMap(Map<String, dynamic> map) {
    return ExpenseItemModel(
      id: map['id'] ?? '',
      name: map['name'] ?? '',
      quantity: (map['quantity'] as num?)?.toDouble(),
      unit: map['unit'],
      unitPrice: (map['unitPrice'] as num?)?.toDouble(),
      amount: (map['amount'] as num?)?.toDouble() ?? 0.0,
      category: map['category'],
    );
  }
}

