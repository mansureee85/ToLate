/// Monthly rent payment entry with digital receipt metadata
/// shared between verified tenants and landlords.
class RentPaymentModel {
  final String id;
  final String connectionId;
  final String listingId;
  final String listingTitle;
  final String ownerUserId;
  final String ownerName;
  final String tenantUserId;
  final String tenantName;
  final String monthLabel; // e.g. 'জানুয়ারি ২০২৬'
  final double amount;
  final bool isPaid;
  final DateTime? paidAt;
  final String receiptNumber;
  final DateTime createdAt;

  const RentPaymentModel({
    required this.id,
    required this.connectionId,
    required this.listingId,
    required this.listingTitle,
    required this.ownerUserId,
    required this.ownerName,
    required this.tenantUserId,
    required this.tenantName,
    required this.monthLabel,
    required this.amount,
    this.isPaid = false,
    this.paidAt,
    required this.receiptNumber,
    required this.createdAt,
  });

  RentPaymentModel copyWith({
    bool? isPaid,
    DateTime? paidAt,
  }) {
    return RentPaymentModel(
      id: id,
      connectionId: connectionId,
      listingId: listingId,
      listingTitle: listingTitle,
      ownerUserId: ownerUserId,
      ownerName: ownerName,
      tenantUserId: tenantUserId,
      tenantName: tenantName,
      monthLabel: monthLabel,
      amount: amount,
      isPaid: isPaid ?? this.isPaid,
      paidAt: paidAt ?? this.paidAt,
      receiptNumber: receiptNumber,
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'connectionId': connectionId,
        'listingId': listingId,
        'listingTitle': listingTitle,
        'ownerUserId': ownerUserId,
        'ownerName': ownerName,
        'tenantUserId': tenantUserId,
        'tenantName': tenantName,
        'monthLabel': monthLabel,
        'amount': amount,
        'isPaid': isPaid,
        'paidAt': paidAt?.toIso8601String(),
        'receiptNumber': receiptNumber,
        'createdAt': createdAt.toIso8601String(),
      };

  factory RentPaymentModel.fromJson(Map<String, dynamic> json) {
    return RentPaymentModel(
      id: json['id'] as String,
      connectionId: json['connectionId'] as String,
      listingId: json['listingId'] as String,
      listingTitle: json['listingTitle'] as String,
      ownerUserId: json['ownerUserId'] as String,
      ownerName: json['ownerName'] as String? ?? 'বাড়ির মালিক',
      tenantUserId: json['tenantUserId'] as String,
      tenantName: json['tenantName'] as String? ?? 'ভাড়াটিয়া',
      monthLabel: json['monthLabel'] as String,
      amount: (json['amount'] as num).toDouble(),
      isPaid: json['isPaid'] as bool? ?? false,
      paidAt: json['paidAt'] != null ? DateTime.parse(json['paidAt'] as String) : null,
      receiptNumber: json['receiptNumber'] as String,
      createdAt: DateTime.parse(json['createdAt'] as String),
    );
  }
}
