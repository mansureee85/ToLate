class OfficeMealModel {
  final String id;
  final String month; // YYYY-MM
  final double totalMeals;
  final double mealRate;
  final double khalaBill;
  final double amountPaid;
  final String paidBy;
  final String? note;
  final String enteredBy;
  final DateTime createdAt;
  final DateTime updatedAt;

  OfficeMealModel({
    required this.id,
    required this.month,
    required this.totalMeals,
    required this.mealRate,
    this.khalaBill = 500.0,
    this.amountPaid = 0.0,
    required this.paidBy,
    this.note,
    required this.enteredBy,
    DateTime? createdAt,
    DateTime? updatedAt,
  })  : createdAt = createdAt ?? DateTime.now(),
        updatedAt = updatedAt ?? DateTime.now();

  double get totalMealCost => (totalMeals * mealRate) + khalaBill;
  double get outstanding => amountPaid < totalMealCost ? totalMealCost - amountPaid : 0.0;
  double get advance => amountPaid > totalMealCost ? amountPaid - totalMealCost : 0.0;

  Map<String, dynamic> toMap() => {
    'id': id,
    'month': month,
    'totalMeals': totalMeals,
    'mealRate': mealRate,
    'khalaBill': khalaBill,
    'totalMealCost': totalMealCost,
    'amountPaid': amountPaid,
    'outstanding': outstanding,
    'advance': advance,
    'paidBy': paidBy,
    'note': note,
    'enteredBy': enteredBy,
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
  };

  factory OfficeMealModel.fromMap(Map<String, dynamic> map) {
    return OfficeMealModel(
      id: map['id'] ?? '',
      month: map['month'] ?? '',
      totalMeals: (map['totalMeals'] ?? 0.0).toDouble(),
      mealRate: (map['mealRate'] ?? 0.0).toDouble(),
      khalaBill: (map['khalaBill'] ?? 0.0).toDouble(),
      amountPaid: (map['amountPaid'] ?? 0.0).toDouble(),
      paidBy: map['paidBy'] ?? '',
      note: map['note'],
      enteredBy: map['enteredBy'] ?? '',
      createdAt: map['createdAt'] != null ? DateTime.tryParse(map['createdAt']) : null,
      updatedAt: map['updatedAt'] != null ? DateTime.tryParse(map['updatedAt']) : null,
    );
  }

  OfficeMealModel copyWith({
    String? id,
    String? month,
    double? totalMeals,
    double? mealRate,
    double? khalaBill,
    double? amountPaid,
    String? paidBy,
    String? note,
    String? enteredBy,
  }) {
    return OfficeMealModel(
      id: id ?? this.id,
      month: month ?? this.month,
      totalMeals: totalMeals ?? this.totalMeals,
      mealRate: mealRate ?? this.mealRate,
      khalaBill: khalaBill ?? this.khalaBill,
      amountPaid: amountPaid ?? this.amountPaid,
      paidBy: paidBy ?? this.paidBy,
      note: note ?? this.note,
      enteredBy: enteredBy ?? this.enteredBy,
      createdAt: createdAt,
      updatedAt: DateTime.now(),
    );
  }
}

