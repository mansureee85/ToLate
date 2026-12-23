class ReceivableModel {
  final String id;
  final String personName; // e.g. Assistant Engineer / Sir
  final double originalAmount;
  final double openingBalance;
  final double receivedAmount;
  final DateTime date;
  final DateTime? dueDate;
  final String? purpose;
  final String? notes;
  final bool isActive;

  ReceivableModel({
    required this.id,
    required this.personName,
    this.originalAmount = 0.0,
    this.openingBalance = 0.0,
    this.receivedAmount = 0.0,
    required this.date,
    this.dueDate,
    this.purpose,
    this.notes,
    this.isActive = true,
  });

  double get remainingAmount {
    final base = openingBalance > 0 ? openingBalance : originalAmount;
    final remaining = base - receivedAmount;
    return remaining > 0 ? remaining : 0.0;
  }

  ReceivableModel copyWith({
    String? id,
    String? personName,
    double? originalAmount,
    double? openingBalance,
    double? receivedAmount,
    DateTime? date,
    DateTime? dueDate,
    String? purpose,
    String? notes,
    bool? isActive,
  }) {
    return ReceivableModel(
      id: id ?? this.id,
      personName: personName ?? this.personName,
      originalAmount: originalAmount ?? this.originalAmount,
      openingBalance: openingBalance ?? this.openingBalance,
      receivedAmount: receivedAmount ?? this.receivedAmount,
      date: date ?? this.date,
      dueDate: dueDate ?? this.dueDate,
      purpose: purpose ?? this.purpose,
      notes: notes ?? this.notes,
      isActive: isActive ?? this.isActive,
    );
  }

  Map<String, dynamic> toMap() => {
    'id': id,
    'personName': personName,
    'originalAmount': originalAmount,
    'openingBalance': openingBalance,
    'receivedAmount': receivedAmount,
    'date': date.toIso8601String(),
    'dueDate': dueDate?.toIso8601String(),
    'purpose': purpose,
    'notes': notes,
    'isActive': isActive,
  };

  factory ReceivableModel.fromMap(Map<String, dynamic> map) {
    return ReceivableModel(
      id: map['id'] ?? '',
      personName: map['personName'] ?? '',
      originalAmount: (map['originalAmount'] ?? 0.0).toDouble(),
      openingBalance: (map['openingBalance'] ?? 0.0).toDouble(),
      receivedAmount: (map['receivedAmount'] ?? 0.0).toDouble(),
      date: map['date'] != null ? DateTime.parse(map['date']) : DateTime.now(),
      dueDate: map['dueDate'] != null ? DateTime.parse(map['dueDate']) : null,
      purpose: map['purpose'],
      notes: map['notes'],
      isActive: map['isActive'] ?? true,
    );
  }

  static List<ReceivableModel> get defaultReceivables => [
    ReceivableModel(
      id: 'receivable_ae',
      personName: 'Assistant Engineer / Sir',
      originalAmount: 18000.0,
      openingBalance: 18000.0,
      date: DateTime.now(),
      purpose: 'Personal short loan',
    ),
  ];
}

