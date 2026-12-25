import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

/// A boarder/member inside a Mess or Hostel Meal Group.
class MessBoarder {
  final String id;
  final String name;
  final String? phone;
  final double fixedMonthlyCost; // Seat rent + Bua + WiFi + Utility share
  final bool nextDayMealOn;

  const MessBoarder({
    required this.id,
    required this.name,
    this.phone,
    this.fixedMonthlyCost = 0,
    this.nextDayMealOn = true,
  });

  MessBoarder copyWith({
    String? name,
    String? phone,
    double? fixedMonthlyCost,
    bool? nextDayMealOn,
  }) =>
      MessBoarder(
        id: id,
        name: name ?? this.name,
        phone: phone ?? this.phone,
        fixedMonthlyCost: fixedMonthlyCost ?? this.fixedMonthlyCost,
        nextDayMealOn: nextDayMealOn ?? this.nextDayMealOn,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'phone': phone,
        'fixedMonthlyCost': fixedMonthlyCost,
        'nextDayMealOn': nextDayMealOn,
      };

  factory MessBoarder.fromJson(Map<String, dynamic> json) => MessBoarder(
        id: json['id'] as String? ?? '',
        name: json['name'] as String? ?? '',
        phone: json['phone'] as String?,
        fixedMonthlyCost: (json['fixedMonthlyCost'] as num?)?.toDouble() ?? 0,
        nextDayMealOn: json['nextDayMealOn'] as bool? ?? true,
      );
}

/// Daily meal entry for a specific boarder on a specific date.
class MessMealEntry {
  final String id;
  final String boarderId;
  final DateTime date;
  final double mealCount; // e.g., 0.5, 1.0, 2.0, 3.0 (supports half & guest meals)
  final String? note;

  const MessMealEntry({
    required this.id,
    required this.boarderId,
    required this.date,
    required this.mealCount,
    this.note,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'boarderId': boarderId,
        'date': date.toIso8601String(),
        'mealCount': mealCount,
        'note': note,
      };

  factory MessMealEntry.fromJson(Map<String, dynamic> json) => MessMealEntry(
        id: json['id'] as String? ?? '',
        boarderId: json['boarderId'] as String? ?? '',
        date: DateTime.tryParse(json['date'] as String? ?? '') ?? DateTime.now(),
        mealCount: (json['mealCount'] as num?)?.toDouble() ?? 1.0,
        note: json['note'] as String?,
      );
}

/// Daily bazar (grocery) expense entry.
class MessBazarEntry {
  final String id;
  final String buyerName;
  final double amount;
  final String itemsNote;
  final DateTime date;

  const MessBazarEntry({
    required this.id,
    required this.buyerName,
    required this.amount,
    required this.itemsNote,
    required this.date,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'buyerName': buyerName,
        'amount': amount,
        'itemsNote': itemsNote,
        'date': date.toIso8601String(),
      };

  factory MessBazarEntry.fromJson(Map<String, dynamic> json) => MessBazarEntry(
        id: json['id'] as String? ?? '',
        buyerName: json['buyerName'] as String? ?? '',
        amount: (json['amount'] as num?)?.toDouble() ?? 0,
        itemsNote: json['itemsNote'] as String? ?? '',
        date: DateTime.tryParse(json['date'] as String? ?? '') ?? DateTime.now(),
      );
}

/// Cash deposit made by a boarder into the mess fund.
class MessDepositEntry {
  final String id;
  final String boarderId;
  final double amount;
  final DateTime date;

  const MessDepositEntry({
    required this.id,
    required this.boarderId,
    required this.amount,
    required this.date,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'boarderId': boarderId,
        'amount': amount,
        'date': date.toIso8601String(),
      };

  factory MessDepositEntry.fromJson(Map<String, dynamic> json) => MessDepositEntry(
        id: json['id'] as String? ?? '',
        boarderId: json['boarderId'] as String? ?? '',
        amount: (json['amount'] as num?)?.toDouble() ?? 0,
        date: DateTime.tryParse(json['date'] as String? ?? '') ?? DateTime.now(),
      );
}

/// Computed monthly balance summary for one boarder.
class BoarderMonthlySummary {
  final MessBoarder boarder;
  final double totalMeals;
  final double mealCost;
  final double fixedCost;
  final double totalDeposit;

  const BoarderMonthlySummary({
    required this.boarder,
    required this.totalMeals,
    required this.mealCost,
    required this.fixedCost,
    required this.totalDeposit,
  });

  double get totalPayable => mealCost + fixedCost;

  /// Positive = Refund (পাবে), Negative = Due (দেবে)
  double get netBalance => totalDeposit - totalPayable;
}

/// Complete Mess / Hostel Meal Manager Repository with auto meal-rate calculation.
class MessMealRepository extends ChangeNotifier {
  static const String _storageKey = 'tolate_mess_meal_v1';

  String _messName = 'আমার ছাত্র মেস';
  String _monthLabel = '${DateTime.now().month}/${DateTime.now().year}';
  final List<MessBoarder> _boarders = [];
  final List<MessMealEntry> _meals = [];
  final List<MessBazarEntry> _bazars = [];
  final List<MessDepositEntry> _deposits = [];

  MessMealRepository() {
    _load();
  }

  String get messName => _messName;
  String get monthLabel => _monthLabel;
  List<MessBoarder> get boarders => List.unmodifiable(_boarders);
  List<MessMealEntry> get meals => List.unmodifiable(_meals);
  List<MessBazarEntry> get bazars => List.unmodifiable(_bazars);
  List<MessDepositEntry> get deposits => List.unmodifiable(_deposits);

  double get totalMeals => _meals.fold(0.0, (sum, e) => sum + e.mealCount);
  double get totalBazar => _bazars.fold(0.0, (sum, e) => sum + e.amount);
  double get totalDeposits => _deposits.fold(0.0, (sum, e) => sum + e.amount);

  /// Automatic Bangladesh Mess Meal Rate = Total Bazar / Total Meals.
  double get mealRate => totalMeals > 0 ? totalBazar / totalMeals : 0.0;

  double get messCashInHand => totalDeposits - totalBazar;

  List<BoarderMonthlySummary> get boarderSummaries {
    final rate = mealRate;
    return _boarders.map((b) {
      final bMeals = _meals
          .where((m) => m.boarderId == b.id)
          .fold(0.0, (s, m) => s + m.mealCount);
      final bDep = _deposits
          .where((d) => d.boarderId == b.id)
          .fold(0.0, (s, d) => s + d.amount);
      return BoarderMonthlySummary(
        boarder: b,
        totalMeals: bMeals,
        mealCost: bMeals * rate,
        fixedCost: b.fixedMonthlyCost,
        totalDeposit: bDep,
      );
    }).toList();
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_storageKey);
      if (raw == null || raw.isEmpty) return;
      final map = jsonDecode(raw) as Map<String, dynamic>;
      _messName = map['messName'] as String? ?? _messName;
      _monthLabel = map['monthLabel'] as String? ?? _monthLabel;
      _boarders
        ..clear()
        ..addAll((map['boarders'] as List<dynamic>? ?? [])
            .map((e) => MessBoarder.fromJson(e as Map<String, dynamic>)));
      _meals
        ..clear()
        ..addAll((map['meals'] as List<dynamic>? ?? [])
            .map((e) => MessMealEntry.fromJson(e as Map<String, dynamic>)));
      _bazars
        ..clear()
        ..addAll((map['bazars'] as List<dynamic>? ?? [])
            .map((e) => MessBazarEntry.fromJson(e as Map<String, dynamic>)));
      _deposits
        ..clear()
        ..addAll((map['deposits'] as List<dynamic>? ?? [])
            .map((e) => MessDepositEntry.fromJson(e as Map<String, dynamic>)));
      notifyListeners();
    } catch (_) {}
  }

  Future<void> _save() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _storageKey,
        jsonEncode({
          'messName': _messName,
          'monthLabel': _monthLabel,
          'boarders': _boarders.map((e) => e.toJson()).toList(),
          'meals': _meals.map((e) => e.toJson()).toList(),
          'bazars': _bazars.map((e) => e.toJson()).toList(),
          'deposits': _deposits.map((e) => e.toJson()).toList(),
        }),
      );
    } catch (_) {}
  }

  Future<void> updateMessInfo({String? name, String? month}) async {
    if (name != null && name.trim().isNotEmpty) _messName = name.trim();
    if (month != null && month.trim().isNotEmpty) _monthLabel = month.trim();
    notifyListeners();
    await _save();
  }

  Future<MessBoarder> addBoarder({
    required String name,
    String? phone,
    double fixedMonthlyCost = 0,
  }) async {
    final b = MessBoarder(
      id: const Uuid().v4(),
      name: name.trim(),
      phone: phone?.trim().isNotEmpty == true ? phone!.trim() : null,
      fixedMonthlyCost: fixedMonthlyCost,
    );
    _boarders.add(b);
    notifyListeners();
    await _save();
    return b;
  }

  Future<void> toggleNextDayMeal(String boarderId) async {
    final idx = _boarders.indexWhere((b) => b.id == boarderId);
    if (idx == -1) return;
    _boarders[idx] = _boarders[idx].copyWith(nextDayMealOn: !_boarders[idx].nextDayMealOn);
    notifyListeners();
    await _save();
  }

  Future<void> addMealEntry({
    required String boarderId,
    required double mealCount,
    DateTime? date,
    String? note,
  }) async {
    if (mealCount < 0) {
      final currentTotal = _meals
          .where((m) => m.boarderId == boarderId)
          .fold(0.0, (s, m) => s + m.mealCount);
      if (currentTotal <= 0) return;
      final clampedDelta = (currentTotal + mealCount) < 0 ? -currentTotal : mealCount;
      _meals.insert(
        0,
        MessMealEntry(
          id: const Uuid().v4(),
          boarderId: boarderId,
          date: date ?? DateTime.now(),
          mealCount: clampedDelta,
          note: note?.trim().isNotEmpty == true ? note!.trim() : 'মিল সংশোধন',
        ),
      );
    } else {
      _meals.insert(
        0,
        MessMealEntry(
          id: const Uuid().v4(),
          boarderId: boarderId,
          date: date ?? DateTime.now(),
          mealCount: mealCount,
          note: note?.trim().isNotEmpty == true ? note!.trim() : null,
        ),
      );
    }
    notifyListeners();
    await _save();
  }

  Future<void> removeBoarder(String boarderId) async {
    _boarders.removeWhere((b) => b.id == boarderId);
    _meals.removeWhere((m) => m.boarderId == boarderId);
    _deposits.removeWhere((d) => d.boarderId == boarderId);
    notifyListeners();
    await _save();
  }

  Future<void> removeBazarEntry(String bazarId) async {
    _bazars.removeWhere((b) => b.id == bazarId);
    notifyListeners();
    await _save();
  }

  Future<void> resetMonth({String? newMonthLabel}) async {
    _meals.clear();
    _bazars.clear();
    _deposits.clear();
    if (newMonthLabel != null && newMonthLabel.trim().isNotEmpty) {
      _monthLabel = newMonthLabel.trim();
    } else {
      final now = DateTime.now();
      _monthLabel = '${now.month}/${now.year}';
    }
    notifyListeners();
    await _save();
  }

  Future<void> addBazar({
    required String buyerName,
    required double amount,
    required String itemsNote,
    DateTime? date,
  }) async {
    _bazars.insert(
      0,
      MessBazarEntry(
        id: const Uuid().v4(),
        buyerName: buyerName.trim(),
        amount: amount,
        itemsNote: itemsNote.trim(),
        date: date ?? DateTime.now(),
      ),
    );
    notifyListeners();
    await _save();
  }

  Future<void> addDeposit({
    required String boarderId,
    required double amount,
    DateTime? date,
  }) async {
    _deposits.insert(
      0,
      MessDepositEntry(
        id: const Uuid().v4(),
        boarderId: boarderId,
        amount: amount,
        date: date ?? DateTime.now(),
      ),
    );
    notifyListeners();
    await _save();
  }

  /// Generates a ready-to-share WhatsApp monthly mess settlement sheet.
  String generateWhatsAppReport({bool isEnglish = false}) {
    final buf = StringBuffer();
    if (isEnglish) {
      buf.writeln('🍽️ $_messName — Monthly Meal Sheet ($_monthLabel)');
      buf.writeln('Total Bazar: ৳${totalBazar.toStringAsFixed(0)} | Total Meals: ${totalMeals.toStringAsFixed(1)}');
      buf.writeln('Meal Rate: ৳${mealRate.toStringAsFixed(2)} / meal');
      buf.writeln('-----------------------------');
      for (final s in boarderSummaries) {
        final status = s.netBalance >= 0
            ? 'Refund ৳${s.netBalance.toStringAsFixed(0)}'
            : 'Due ৳${(-s.netBalance).toStringAsFixed(0)}';
        buf.writeln(
          '• ${s.boarder.name}: ${s.totalMeals.toStringAsFixed(1)} meals | Cost ৳${s.totalPayable.toStringAsFixed(0)} | Paid ৳${s.totalDeposit.toStringAsFixed(0)} → $status',
        );
      }
    } else {
      buf.writeln('🍽️ $_messName — মাসিক মিল হিসাব ($_monthLabel)');
      buf.writeln('মোট বাজার: ৳${totalBazar.toStringAsFixed(0)} | মোট মিল: ${totalMeals.toStringAsFixed(1)}');
      buf.writeln('মিল রেট: ৳${mealRate.toStringAsFixed(2)} / মিল');
      buf.writeln('-----------------------------');
      for (final s in boarderSummaries) {
        final status = s.netBalance >= 0
            ? 'পাবে ৳${s.netBalance.toStringAsFixed(0)}'
            : 'দেবে ৳${(-s.netBalance).toStringAsFixed(0)}';
        buf.writeln(
          '• ${s.boarder.name}: ${s.totalMeals.toStringAsFixed(1)} মিল | খরচ ৳${s.totalPayable.toStringAsFixed(0)} | জমা ৳${s.totalDeposit.toStringAsFixed(0)} → $status',
        );
      }
    }
    buf.writeln('\nToLate Bangladesh App');
    return buf.toString();
  }
}
