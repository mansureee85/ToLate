import '../enums/transaction_type.dart';
import '../enums/reimbursement_status.dart';

class TransactionModel {
  final String id;
  final TransactionType type;
  final DateTime date;
  final double amount;
  final String paidBy; // Source account/card/wallet
  final String enteredBy; // Mansur Rahman / Sarmin Khatun
  final String? receivedTo; // Destination account/wallet for transfers/income
  final String? forWhom; // Family member / Family / Office / Other
  final String? category;
  final String? subcategory;
  final String? item;
  final double? quantity;
  final String? unit;
  final double? unitPrice;
  final String? note;
  final String? receiptUrl;
  final bool isReimbursable;
  final ReimbursementStatus? reimbursementStatus;
  final double reimbursedAmount;
  final String? referenceId; // Loan ID, Card ID, etc.
  final String? accountingMonth; // e.g. "2026-11" (if salary received in late Oct for Nov)
  final String? eventName; // Optional occasion/trip tag (e.g. "ডিপপ্রকৌশল ঢাকা সফর")
  final bool isPending; // For Confirm Before Post
  final DateTime createdAt;
  final DateTime updatedAt;

  TransactionModel({
    required this.id,
    required this.type,
    required this.date,
    required this.amount,
    required this.paidBy,
    required this.enteredBy,
    this.receivedTo,
    this.forWhom,
    this.category,
    this.subcategory,
    this.item,
    this.quantity,
    this.unit,
    this.unitPrice,
    this.note,
    this.receiptUrl,
    this.isReimbursable = false,
    this.reimbursementStatus,
    this.reimbursedAmount = 0.0,
    this.referenceId,
    this.accountingMonth,
    this.eventName,
    this.isPending = false,
    DateTime? createdAt,
    DateTime? updatedAt,
  })  : createdAt = createdAt ?? DateTime.now(),
        updatedAt = updatedAt ?? DateTime.now();

  double get pendingReimbursementAmount {
    if (!isReimbursable) return 0.0;
    final pending = amount - reimbursedAmount;
    return pending > 0 ? pending : 0.0;
  }

  String get effectiveMonthKey =>
      accountingMonth != null && accountingMonth!.isNotEmpty
          ? accountingMonth!
          : '${date.year}-${date.month.toString().padLeft(2, '0')}';

  bool get isOffice =>
      forWhom == 'Office' ||
      category == 'Office' ||
      category == 'Office Food' ||
      category == 'Office Meal' ||
      category == 'Office Personal' ||
      (subcategory != null && subcategory!.toLowerCase().contains('office'));

  bool get isMonthlyMegaBazar =>
      (subcategory != null &&
          (subcategory!.toLowerCase().contains('mega') ||
              subcategory!.toLowerCase().contains('monthly bazar') ||
              subcategory!.toLowerCase().contains('মাসিক বাজার') ||
              subcategory!.toLowerCase().contains('বড় বাজার'))) ||
      (note != null &&
          (note!.toLowerCase().contains('mega bazar') ||
              note!.toLowerCase().contains('মাসিক বাজার') ||
              note!.toLowerCase().contains('বড় বাজার')));

  TransactionModel copyWith({
    String? id,
    TransactionType? type,
    DateTime? date,
    double? amount,
    String? paidBy,
    String? enteredBy,
    String? receivedTo,
    String? forWhom,
    String? category,
    String? subcategory,
    String? item,
    double? quantity,
    String? unit,
    double? unitPrice,
    String? note,
    String? receiptUrl,
    bool? isReimbursable,
    ReimbursementStatus? reimbursementStatus,
    double? reimbursedAmount,
    String? referenceId,
    String? accountingMonth,
    String? eventName,
    bool? isPending,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return TransactionModel(
      id: id ?? this.id,
      type: type ?? this.type,
      date: date ?? this.date,
      amount: amount ?? this.amount,
      paidBy: paidBy ?? this.paidBy,
      enteredBy: enteredBy ?? this.enteredBy,
      receivedTo: receivedTo ?? this.receivedTo,
      forWhom: forWhom ?? this.forWhom,
      category: category ?? this.category,
      subcategory: subcategory ?? this.subcategory,
      item: item ?? this.item,
      quantity: quantity ?? this.quantity,
      unit: unit ?? this.unit,
      unitPrice: unitPrice ?? this.unitPrice,
      note: note ?? this.note,
      receiptUrl: receiptUrl ?? this.receiptUrl,
      isReimbursable: isReimbursable ?? this.isReimbursable,
      reimbursementStatus: reimbursementStatus ?? this.reimbursementStatus,
      reimbursedAmount: reimbursedAmount ?? this.reimbursedAmount,
      referenceId: referenceId ?? this.referenceId,
      accountingMonth: accountingMonth ?? this.accountingMonth,
      eventName: eventName ?? this.eventName,
      isPending: isPending ?? this.isPending,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() => {
    'id': id,
    'type': type.name,
    'date': date.toIso8601String(),
    'amount': amount,
    'paidBy': paidBy,
    'enteredBy': enteredBy,
    'receivedTo': receivedTo,
    'forWhom': forWhom,
    'category': category,
    'subcategory': subcategory,
    'item': item,
    'quantity': quantity,
    'unit': unit,
    'unitPrice': unitPrice,
    'note': note,
    'receiptUrl': receiptUrl,
    'isReimbursable': isReimbursable,
    'reimbursementStatus': reimbursementStatus?.name,
    'reimbursedAmount': reimbursedAmount,
    'referenceId': referenceId,
    'accountingMonth': accountingMonth,
    'eventName': eventName,
    'isPending': isPending,
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
  };

  factory TransactionModel.fromMap(Map<String, dynamic> map) {
    return TransactionModel(
      id: map['id'] ?? '',
      type: TransactionType.values.firstWhere(
        (e) => e.name == map['type'],
        orElse: () => TransactionType.expense,
      ),
      date: map['date'] != null ? DateTime.parse(map['date']) : DateTime.now(),
      amount: (map['amount'] ?? 0.0).toDouble(),
      paidBy: map['paidBy'] ?? '',
      enteredBy: map['enteredBy'] ?? '',
      receivedTo: map['receivedTo'],
      forWhom: map['forWhom'],
      category: map['category'],
      subcategory: map['subcategory'],
      item: map['item'],
      quantity: map['quantity'] != null ? (map['quantity'] as num).toDouble() : null,
      unit: map['unit'],
      unitPrice: map['unitPrice'] != null ? (map['unitPrice'] as num).toDouble() : null,
      note: map['note'],
      receiptUrl: map['receiptUrl'],
      isReimbursable: map['isReimbursable'] ?? false,
      reimbursementStatus: map['reimbursementStatus'] != null
          ? ReimbursementStatus.values.firstWhere(
              (e) => e.name == map['reimbursementStatus'],
              orElse: () => ReimbursementStatus.pending,
            )
          : null,
      reimbursedAmount: (map['reimbursedAmount'] ?? 0.0).toDouble(),
      referenceId: map['referenceId'],
      accountingMonth: map['accountingMonth'],
      eventName: map['eventName'],
      isPending: map['isPending'] ?? false,
      createdAt: map['createdAt'] != null ? DateTime.parse(map['createdAt']) : DateTime.now(),
      updatedAt: map['updatedAt'] != null ? DateTime.parse(map['updatedAt']) : DateTime.now(),
    );
  }
}

