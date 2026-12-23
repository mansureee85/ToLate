import 'package:intl/intl.dart';

class ExpenseModel {
  final String id;
  final String type; // 'expense'
  final DateTime date;
  final String month; // YYYY-MM
  final String forWhom;
  final String? forWhomCustom;
  final String category;
  final String? categoryCustom;
  final String? subCategory;
  final String item;
  final String? itemCustom;
  final double? quantity;
  final String? unit;
  final String? unitCustom;
  final double? unitPrice;
  final double amount;
  final String paidBy;
  final String? paidByCustom;
  final String paymentMethod;
  final String? paymentMethodCustom;
  final String? note;
  final String? receiptUrl;
  final String? receiptThumbnail;
  final bool aiExtracted;
  final String? aiConfidence; // 'high', 'medium', 'low'
  final String enteredBy;
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool isReimbursable;
  final String? reimbursementStatus; // 'pending', 'partial', 'done'
  final bool isDeleted;

  ExpenseModel({
    required this.id,
    this.type = 'expense',
    required this.date,
    String? month,
    required this.forWhom,
    this.forWhomCustom,
    required this.category,
    this.categoryCustom,
    this.subCategory,
    required this.item,
    this.itemCustom,
    this.quantity,
    this.unit,
    this.unitCustom,
    this.unitPrice,
    required this.amount,
    required this.paidBy,
    this.paidByCustom,
    this.paymentMethod = 'Cash',
    this.paymentMethodCustom,
    this.note,
    this.receiptUrl,
    this.receiptThumbnail,
    this.aiExtracted = false,
    this.aiConfidence,
    required this.enteredBy,
    DateTime? createdAt,
    DateTime? updatedAt,
    this.isReimbursable = false,
    this.reimbursementStatus,
    this.isDeleted = false,
  })  : month = month ?? DateFormat('yyyy-MM').format(date),
        createdAt = createdAt ?? DateTime.now(),
        updatedAt = updatedAt ?? DateTime.now();

  String get effectiveItem => item == 'Other' ? (itemCustom ?? item) : item;
  String get effectiveCategory => category == 'Other' ? (categoryCustom ?? category) : category;
  String get effectiveForWhom => forWhom == 'Other' ? (forWhomCustom ?? forWhom) : forWhom;
  String get effectivePaidBy => paidBy == 'Other' ? (paidByCustom ?? paidBy) : paidBy;
  String get effectivePaymentMethod =>
      paymentMethod == 'Other' ? (paymentMethodCustom ?? paymentMethod) : paymentMethod;

  ExpenseModel copyWith({
    String? id,
    String? type,
    DateTime? date,
    String? month,
    String? forWhom,
    String? forWhomCustom,
    String? category,
    String? categoryCustom,
    String? subCategory,
    String? item,
    String? itemCustom,
    double? quantity,
    String? unit,
    String? unitCustom,
    double? unitPrice,
    double? amount,
    String? paidBy,
    String? paidByCustom,
    String? paymentMethod,
    String? paymentMethodCustom,
    String? note,
    String? receiptUrl,
    String? receiptThumbnail,
    bool? aiExtracted,
    String? aiConfidence,
    String? enteredBy,
    DateTime? createdAt,
    DateTime? updatedAt,
    bool? isReimbursable,
    String? reimbursementStatus,
    bool? isDeleted,
  }) {
    return ExpenseModel(
      id: id ?? this.id,
      type: type ?? this.type,
      date: date ?? this.date,
      month: month ?? this.month,
      forWhom: forWhom ?? this.forWhom,
      forWhomCustom: forWhomCustom ?? this.forWhomCustom,
      category: category ?? this.category,
      categoryCustom: categoryCustom ?? this.categoryCustom,
      subCategory: subCategory ?? this.subCategory,
      item: item ?? this.item,
      itemCustom: itemCustom ?? this.itemCustom,
      quantity: quantity ?? this.quantity,
      unit: unit ?? this.unit,
      unitCustom: unitCustom ?? this.unitCustom,
      unitPrice: unitPrice ?? this.unitPrice,
      amount: amount ?? this.amount,
      paidBy: paidBy ?? this.paidBy,
      paidByCustom: paidByCustom ?? this.paidByCustom,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      paymentMethodCustom: paymentMethodCustom ?? this.paymentMethodCustom,
      note: note ?? this.note,
      receiptUrl: receiptUrl ?? this.receiptUrl,
      receiptThumbnail: receiptThumbnail ?? this.receiptThumbnail,
      aiExtracted: aiExtracted ?? this.aiExtracted,
      aiConfidence: aiConfidence ?? this.aiConfidence,
      enteredBy: enteredBy ?? this.enteredBy,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      isReimbursable: isReimbursable ?? this.isReimbursable,
      reimbursementStatus: reimbursementStatus ?? this.reimbursementStatus,
      isDeleted: isDeleted ?? this.isDeleted,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'type': type,
        'date': date.toIso8601String(),
        'month': month,
        'forWhom': forWhom,
        'forWhomCustom': forWhomCustom,
        'category': category,
        'categoryCustom': categoryCustom,
        'subCategory': subCategory,
        'item': item,
        'itemCustom': itemCustom,
        'quantity': quantity,
        'unit': unit,
        'unitCustom': unitCustom,
        'unitPrice': unitPrice,
        'amount': amount,
        'paidBy': paidBy,
        'paidByCustom': paidByCustom,
        'paymentMethod': paymentMethod,
        'paymentMethodCustom': paymentMethodCustom,
        'note': note,
        'receiptUrl': receiptUrl,
        'receiptThumbnail': receiptThumbnail,
        'aiExtracted': aiExtracted,
        'aiConfidence': aiConfidence,
        'enteredBy': enteredBy,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
        'isReimbursable': isReimbursable,
        'reimbursementStatus': reimbursementStatus,
        'isDeleted': isDeleted,
      };

  factory ExpenseModel.fromMap(Map<String, dynamic> map) {
    final d = map['date'] != null ? DateTime.parse(map['date']) : DateTime.now();
    return ExpenseModel(
      id: map['id'] ?? '',
      type: map['type'] ?? 'expense',
      date: d,
      month: map['month'] ?? DateFormat('yyyy-MM').format(d),
      forWhom: map['forWhom'] ?? 'Family',
      forWhomCustom: map['forWhomCustom'],
      category: map['category'] ?? 'Other',
      categoryCustom: map['categoryCustom'],
      subCategory: map['subCategory'],
      item: map['item'] ?? '',
      itemCustom: map['itemCustom'],
      quantity: (map['quantity'] as num?)?.toDouble(),
      unit: map['unit'],
      unitCustom: map['unitCustom'],
      unitPrice: (map['unitPrice'] as num?)?.toDouble(),
      amount: (map['amount'] as num?)?.toDouble() ?? 0.0,
      paidBy: map['paidBy'] ?? 'Mansur Pocket',
      paidByCustom: map['paidByCustom'],
      paymentMethod: map['paymentMethod'] ?? 'Cash',
      paymentMethodCustom: map['paymentMethodCustom'],
      note: map['note'],
      receiptUrl: map['receiptUrl'],
      receiptThumbnail: map['receiptThumbnail'],
      aiExtracted: map['aiExtracted'] ?? false,
      aiConfidence: map['aiConfidence'],
      enteredBy: map['enteredBy'] ?? 'Mansur Rahman',
      createdAt: map['createdAt'] != null ? DateTime.parse(map['createdAt']) : DateTime.now(),
      updatedAt: map['updatedAt'] != null ? DateTime.parse(map['updatedAt']) : DateTime.now(),
      isReimbursable: map['isReimbursable'] ?? false,
      reimbursementStatus: map['reimbursementStatus'],
      isDeleted: map['isDeleted'] ?? false,
    );
  }
}

