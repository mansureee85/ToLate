class BikeProfileModel {
  final String bikeName;
  final int oilChangeIntervalKm;
  final String oilGrade;
  final double petrolPricePerLiter;
  final double octanePricePerLiter;
  final double dieselPricePerLiter;

  const BikeProfileModel({
    this.bikeName = 'Bajaj Platina 110',
    this.oilChangeIntervalKm = 1200,
    this.oilGrade = '10W-30 (JASO MA2)',
    this.petrolPricePerLiter = 122.0,
    this.octanePricePerLiter = 126.0,
    this.dieselPricePerLiter = 105.0,
  });

  BikeProfileModel copyWith({
    String? bikeName,
    int? oilChangeIntervalKm,
    String? oilGrade,
    double? petrolPricePerLiter,
    double? octanePricePerLiter,
    double? dieselPricePerLiter,
  }) =>
      BikeProfileModel(
        bikeName: bikeName ?? this.bikeName,
        oilChangeIntervalKm: oilChangeIntervalKm ?? this.oilChangeIntervalKm,
        oilGrade: oilGrade ?? this.oilGrade,
        petrolPricePerLiter: petrolPricePerLiter ?? this.petrolPricePerLiter,
        octanePricePerLiter: octanePricePerLiter ?? this.octanePricePerLiter,
        dieselPricePerLiter: dieselPricePerLiter ?? this.dieselPricePerLiter,
      );

  Map<String, dynamic> toMap() => {
        'bikeName': bikeName,
        'oilChangeIntervalKm': oilChangeIntervalKm,
        'oilGrade': oilGrade,
        'petrolPricePerLiter': petrolPricePerLiter,
        'octanePricePerLiter': octanePricePerLiter,
        'dieselPricePerLiter': dieselPricePerLiter,
      };

  factory BikeProfileModel.fromMap(Map<String, dynamic> m) => BikeProfileModel(
        bikeName: (m['bikeName']?.toString().trim().isNotEmpty == true)
            ? m['bikeName'].toString().trim()
            : 'Bajaj Platina 110',
        oilChangeIntervalKm: (m['oilChangeIntervalKm'] is num)
            ? (m['oilChangeIntervalKm'] as num).toInt().clamp(300, 10000)
            : 1200,
        oilGrade: (m['oilGrade']?.toString().trim().isNotEmpty == true)
            ? m['oilGrade'].toString().trim()
            : '10W-30 (JASO MA2)',
        petrolPricePerLiter: (m['petrolPricePerLiter'] is num && (m['petrolPricePerLiter'] as num) > 0)
            ? (m['petrolPricePerLiter'] as num).toDouble()
            : 122.0,
        octanePricePerLiter: (m['octanePricePerLiter'] is num && (m['octanePricePerLiter'] as num) > 0)
            ? (m['octanePricePerLiter'] as num).toDouble()
            : 126.0,
        dieselPricePerLiter: (m['dieselPricePerLiter'] is num && (m['dieselPricePerLiter'] as num) > 0)
            ? (m['dieselPricePerLiter'] as num).toDouble()
            : 105.0,
      );
}

class BikeLogEntry {
  final String id;
  final String type; // 'fuel' | 'oil'
  final DateTime date;
  final double odometerKm;
  final double amount;
  final double? liters;
  final String paidBy;
  final String? photoPath;
  final String? note;

  const BikeLogEntry({
    required this.id,
    required this.type,
    required this.date,
    required this.odometerKm,
    required this.amount,
    this.liters,
    required this.paidBy,
    this.photoPath,
    this.note,
  });

  bool get isFuel => type == 'fuel';
  bool get isOil => type == 'oil';

  Map<String, dynamic> toMap() => {
        'id': id,
        'type': type,
        'dateIso': date.toIso8601String(),
        'odometerKm': odometerKm,
        'amount': amount,
        'liters': liters,
        'paidBy': paidBy,
        'photoPath': photoPath,
        'note': note,
      };

  factory BikeLogEntry.fromMap(Map<String, dynamic> m) => BikeLogEntry(
        id: (m['id'] ?? '').toString(),
        type: (m['type'] ?? 'fuel').toString(),
        date: DateTime.tryParse((m['dateIso'] ?? '').toString()) ?? DateTime.now(),
        odometerKm: (m['odometerKm'] is num) ? (m['odometerKm'] as num).toDouble() : 0.0,
        amount: (m['amount'] is num) ? (m['amount'] as num).toDouble() : 0.0,
        liters: (m['liters'] is num) ? (m['liters'] as num).toDouble() : null,
        paidBy: (m['paidBy'] ?? 'Mansur Pocket').toString(),
        photoPath: m['photoPath']?.toString(),
        note: m['note']?.toString(),
      );
}
