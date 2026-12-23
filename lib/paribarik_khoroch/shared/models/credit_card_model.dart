import '../../app/constants/app_constants.dart';

class CreditCardModel {
  final String id;
  final String name;
  final double creditLimit;
  final double openingOutstanding;
  final double purchasesOutstanding;
  final double cashAdvanceOutstanding;
  final double paymentsApplied;
  final int statementDay;
  final int dueDay;
  final double minimumDue;
  final bool isDefault;

  CreditCardModel({
    required this.id,
    required this.name,
    this.creditLimit = 100000.0,
    this.openingOutstanding = 0.0,
    this.purchasesOutstanding = 0.0,
    this.cashAdvanceOutstanding = 0.0,
    this.paymentsApplied = 0.0,
    this.statementDay = 15,
    this.dueDay = 5,
    this.minimumDue = 0.0,
    this.isDefault = false,
  });

  double get totalOutstanding {
    final raw = openingOutstanding + purchasesOutstanding + cashAdvanceOutstanding - paymentsApplied;
    return raw > 0 ? raw : 0.0;
  }

  double get availableLimit {
    final limit = creditLimit - totalOutstanding;
    return limit > 0 ? limit : 0.0;
  }

  CreditCardModel copyWith({
    String? id,
    String? name,
    double? creditLimit,
    double? openingOutstanding,
    double? purchasesOutstanding,
    double? cashAdvanceOutstanding,
    double? paymentsApplied,
    int? statementDay,
    int? dueDay,
    double? minimumDue,
    bool? isDefault,
  }) {
    return CreditCardModel(
      id: id ?? this.id,
      name: name ?? this.name,
      creditLimit: creditLimit ?? this.creditLimit,
      openingOutstanding: openingOutstanding ?? this.openingOutstanding,
      purchasesOutstanding: purchasesOutstanding ?? this.purchasesOutstanding,
      cashAdvanceOutstanding: cashAdvanceOutstanding ?? this.cashAdvanceOutstanding,
      paymentsApplied: paymentsApplied ?? this.paymentsApplied,
      statementDay: statementDay ?? this.statementDay,
      dueDay: dueDay ?? this.dueDay,
      minimumDue: minimumDue ?? this.minimumDue,
      isDefault: isDefault ?? this.isDefault,
    );
  }

  Map<String, dynamic> toMap() => {
    'id': id,
    'name': name,
    'creditLimit': creditLimit,
    'openingOutstanding': openingOutstanding,
    'purchasesOutstanding': purchasesOutstanding,
    'cashAdvanceOutstanding': cashAdvanceOutstanding,
    'paymentsApplied': paymentsApplied,
    'statementDay': statementDay,
    'dueDay': dueDay,
    'minimumDue': minimumDue,
    'isDefault': isDefault,
  };

  factory CreditCardModel.fromMap(Map<String, dynamic> map) {
    return CreditCardModel(
      id: map['id'] ?? '',
      name: map['name'] ?? '',
      creditLimit: (map['creditLimit'] ?? 100000.0).toDouble(),
      openingOutstanding: (map['openingOutstanding'] ?? 0.0).toDouble(),
      purchasesOutstanding: (map['purchasesOutstanding'] ?? 0.0).toDouble(),
      cashAdvanceOutstanding: (map['cashAdvanceOutstanding'] ?? 0.0).toDouble(),
      paymentsApplied: (map['paymentsApplied'] ?? 0.0).toDouble(),
      statementDay: (map['statementDay'] ?? 15).toInt(),
      dueDay: (map['dueDay'] ?? 5).toInt(),
      minimumDue: (map['minimumDue'] ?? 0.0).toDouble(),
      isDefault: map['isDefault'] ?? false,
    );
  }

  static List<CreditCardModel> get defaultCards => [
    CreditCardModel(
      id: 'meghna_card',
      name: AppConstants.cardMeghna,
      statementDay: 21,
      dueDay: 6,
      isDefault: true,
    ),
    CreditCardModel(
      id: 'brac_card',
      name: AppConstants.cardBrac,
      statementDay: 22,
      dueDay: 7,
      isDefault: true,
    ),
  ];
}

