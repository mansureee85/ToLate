class OfficeMealModel {
  final String id;
  final String monthKey; // yyyy-MM
  final int totalMeals;
  final double mealRate;
  final double khalaBill;
  final double amountPaid;
  final String? notes;
  final DateTime updatedAt;

  OfficeMealModel({
    required this.id,
    required this.monthKey,
    this.totalMeals = 0,
    this.mealRate = 0.0,
    this.khalaBill = 500.0,
    this.amountPaid = 0.0,
    this.notes,
    DateTime? updatedAt,
  }) : updatedAt = updatedAt ?? DateTime.now();

  double get totalMealCost => (totalMeals * mealRate) + khalaBill;

  double get outstanding {
    final diff = totalMealCost - amountPaid;
    return diff > 0 ? diff : 0.0;
  }

  double get advance {
    final diff = amountPaid - totalMealCost;
    return diff > 0 ? diff : 0.0;
  }

  OfficeMealModel copyWith({
    String? id,
    String? monthKey,
    int? totalMeals,
    double? mealRate,
    double? khalaBill,
    double? amountPaid,
    String? notes,
    DateTime? updatedAt,
  }) {
    return OfficeMealModel(
      id: id ?? this.id,
      monthKey: monthKey ?? this.monthKey,
      totalMeals: totalMeals ?? this.totalMeals,
      mealRate: mealRate ?? this.mealRate,
      khalaBill: khalaBill ?? this.khalaBill,
      amountPaid: amountPaid ?? this.amountPaid,
      notes: notes ?? this.notes,
      updatedAt: updatedAt ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() => {
    'id': id,
    'monthKey': monthKey,
    'totalMeals': totalMeals,
    'mealRate': mealRate,
    'khalaBill': khalaBill,
    'amountPaid': amountPaid,
    'notes': notes,
    'updatedAt': updatedAt.toIso8601String(),
  };

  factory OfficeMealModel.fromMap(Map<String, dynamic> map) {
    return OfficeMealModel(
      id: map['id'] ?? '',
      monthKey: map['monthKey'] ?? '',
      totalMeals: (map['totalMeals'] ?? 0).toInt(),
      mealRate: (map['mealRate'] ?? 0.0).toDouble(),
      khalaBill: (map['khalaBill'] ?? 0.0).toDouble(),
      amountPaid: (map['amountPaid'] ?? 0.0).toDouble(),
      notes: map['notes'],
      updatedAt: map['updatedAt'] != null ? DateTime.parse(map['updatedAt']) : DateTime.now(),
    );
  }
}

