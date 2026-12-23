import 'package:intl/intl.dart';

class OfficePersonalModel {
  final String id;
  final DateTime date;
  final String month;
  final String category; // 'Office Personal'
  final String item;
  final double amount;
  final String paidBy;
  final String? note;
  final String enteredBy;
  final DateTime createdAt;

  OfficePersonalModel({
    required this.id,
    required this.date,
    String? month,
    this.category = 'Office Personal',
    required this.item,
    required this.amount,
    required this.paidBy,
    this.note,
    required this.enteredBy,
    DateTime? createdAt,
  })  : month = month ?? DateFormat('yyyy-MM').format(date),
        createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toMap() => {
    'id': id,
    'date': date.toIso8601String(),
    'month': month,
    'category': category,
    'item': item,
    'amount': amount,
    'paidBy': paidBy,
    'note': note,
    'enteredBy': enteredBy,
    'createdAt': createdAt.toIso8601String(),
  };

  factory OfficePersonalModel.fromMap(Map<String, dynamic> map) {
    return OfficePersonalModel(
      id: map['id'] ?? '',
      date: DateTime.tryParse(map['date'] ?? '') ?? DateTime.now(),
      month: map['month'],
      category: map['category'] ?? 'Office Personal',
      item: map['item'] ?? '',
      amount: (map['amount'] ?? 0.0).toDouble(),
      paidBy: map['paidBy'] ?? '',
      note: map['note'],
      enteredBy: map['enteredBy'] ?? '',
      createdAt: map['createdAt'] != null ? DateTime.tryParse(map['createdAt']) : null,
    );
  }
}

