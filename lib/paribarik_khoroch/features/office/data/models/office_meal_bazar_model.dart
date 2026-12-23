import 'package:intl/intl.dart';

class OfficeMealBazarModel {
  final String id;
  final DateTime date;
  final String month;
  final String item;
  final double? quantity;
  final String? unit;
  final double amount;
  final String paidBy;
  final String? note;
  final String enteredBy;
  final DateTime createdAt;

  OfficeMealBazarModel({
    required this.id,
    required this.date,
    String? month,
    required this.item,
    this.quantity,
    this.unit,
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
    'item': item,
    'quantity': quantity,
    'unit': unit,
    'amount': amount,
    'paidBy': paidBy,
    'note': note,
    'enteredBy': enteredBy,
    'createdAt': createdAt.toIso8601String(),
  };

  factory OfficeMealBazarModel.fromMap(Map<String, dynamic> map) {
    return OfficeMealBazarModel(
      id: map['id'] ?? '',
      date: DateTime.tryParse(map['date'] ?? '') ?? DateTime.now(),
      month: map['month'],
      item: map['item'] ?? '',
      quantity: (map['quantity'] != null) ? (map['quantity'] as num).toDouble() : null,
      unit: map['unit'],
      amount: (map['amount'] ?? 0.0).toDouble(),
      paidBy: map['paidBy'] ?? '',
      note: map['note'],
      enteredBy: map['enteredBy'] ?? '',
      createdAt: map['createdAt'] != null ? DateTime.tryParse(map['createdAt']) : null,
    );
  }
}

