import '../../../shared/enums/transaction_type.dart';

class VoiceParsedResult {
  final TransactionType transactionType;
  final double amount;
  final String forWhom;
  final String category;
  final String subcategory;
  final String item;
  final String paidBy;
  final String? receivedTo;
  final bool isOffice;
  final bool isReimbursable;
  final DateTime date;
  final String rawSpokenText;
  final String detectedReason;

  VoiceParsedResult({
    required this.transactionType,
    required this.amount,
    required this.forWhom,
    required this.category,
    required this.subcategory,
    required this.item,
    required this.paidBy,
    this.receivedTo,
    this.isOffice = false,
    this.isReimbursable = false,
    required this.date,
    required this.rawSpokenText,
    required this.detectedReason,
  });

  VoiceParsedResult copyWith({
    TransactionType? transactionType,
    double? amount,
    String? forWhom,
    String? category,
    String? subcategory,
    String? item,
    String? paidBy,
    String? receivedTo,
    bool? isOffice,
    bool? isReimbursable,
    DateTime? date,
    String? rawSpokenText,
    String? detectedReason,
  }) {
    return VoiceParsedResult(
      transactionType: transactionType ?? this.transactionType,
      amount: amount ?? this.amount,
      forWhom: forWhom ?? this.forWhom,
      category: category ?? this.category,
      subcategory: subcategory ?? this.subcategory,
      item: item ?? this.item,
      paidBy: paidBy ?? this.paidBy,
      receivedTo: receivedTo ?? this.receivedTo,
      isOffice: isOffice ?? this.isOffice,
      isReimbursable: isReimbursable ?? this.isReimbursable,
      date: date ?? this.date,
      rawSpokenText: rawSpokenText ?? this.rawSpokenText,
      detectedReason: detectedReason ?? this.detectedReason,
    );
  }
}

