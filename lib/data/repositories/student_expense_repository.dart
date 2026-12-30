import 'dart:async';
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';
import '../../core/services/firebase_service.dart';

/// Top-level category groups tailored for Mess / Hostel students & boarders.
enum StudentExpenseGroup {
  education,
  messFood,
  transport,
  personal,
  income;

  String get labelBn {
    switch (this) {
      case StudentExpenseGroup.education:
        return 'পড়াশোনা ও শিক্ষা';
      case StudentExpenseGroup.messFood:
        return 'থাকা ও খাওয়া';
      case StudentExpenseGroup.transport:
        return 'যাতায়াত';
      case StudentExpenseGroup.personal:
        return 'দৈনন্দিন ও ব্যক্তিগত';
      case StudentExpenseGroup.income:
        return 'আয় / টাকা পাওয়া';
    }
  }

  String get labelEn {
    switch (this) {
      case StudentExpenseGroup.education:
        return 'Education & Study';
      case StudentExpenseGroup.messFood:
        return 'Mess & Food';
      case StudentExpenseGroup.transport:
        return 'Transport';
      case StudentExpenseGroup.personal:
        return 'Personal & Daily';
      case StudentExpenseGroup.income:
        return 'Income / Allowance';
    }
  }

  Color get color {
    switch (this) {
      case StudentExpenseGroup.education:
        return const Color(0xFF4F46E5);
      case StudentExpenseGroup.messFood:
        return const Color(0xFFEA580C);
      case StudentExpenseGroup.transport:
        return const Color(0xFF0284C7);
      case StudentExpenseGroup.personal:
        return const Color(0xFF9333EA);
      case StudentExpenseGroup.income:
        return const Color(0xFF059669);
    }
  }

  IconData get icon {
    switch (this) {
      case StudentExpenseGroup.education:
        return Icons.school_rounded;
      case StudentExpenseGroup.messFood:
        return Icons.restaurant_rounded;
      case StudentExpenseGroup.transport:
        return Icons.directions_bus_rounded;
      case StudentExpenseGroup.personal:
        return Icons.shopping_bag_rounded;
      case StudentExpenseGroup.income:
        return Icons.account_balance_wallet_rounded;
    }
  }
}

/// Predefined student sub-category with icon & group.
class StudentCategoryMeta {
  final String id;
  final String labelBn;
  final String labelEn;
  final StudentExpenseGroup group;
  final IconData icon;

  const StudentCategoryMeta({
    required this.id,
    required this.labelBn,
    required this.labelEn,
    required this.group,
    required this.icon,
  });
}

/// A single student expense or income transaction (offline + Firestore synced).
class StudentTransaction {
  final String id;
  final bool isIncome;
  final StudentExpenseGroup group;
  final String categoryBn;
  final double amount;
  final String paymentMethod; // নগদ, বিকাশ, নগদ (Nagad), রকেট, ব্যাংক
  final String note;
  final DateTime date;
  final String? receiptPhotoUrl;

  const StudentTransaction({
    required this.id,
    required this.isIncome,
    required this.group,
    required this.categoryBn,
    required this.amount,
    this.paymentMethod = 'নগদ (Cash)',
    this.note = '',
    required this.date,
    this.receiptPhotoUrl,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'isIncome': isIncome,
        'group': group.name,
        'categoryBn': categoryBn,
        'amount': amount,
        'paymentMethod': paymentMethod,
        'note': note,
        'date': date.toIso8601String(),
        if (receiptPhotoUrl != null) 'receiptPhotoUrl': receiptPhotoUrl,
      };

  factory StudentTransaction.fromJson(Map<String, dynamic> json) {
    final groupStr = (json['group'] ?? 'personal').toString();
    final parsedGroup = StudentExpenseGroup.values.firstWhere(
      (g) => g.name == groupStr,
      orElse: () => (json['isIncome'] == true)
          ? StudentExpenseGroup.income
          : StudentExpenseGroup.personal,
    );
    return StudentTransaction(
      id: (json['id'] ?? '').toString(),
      isIncome: json['isIncome'] == true || parsedGroup == StudentExpenseGroup.income,
      group: parsedGroup,
      categoryBn: (json['categoryBn'] ?? 'অন্যান্য').toString(),
      amount: (json['amount'] as num?)?.toDouble() ?? 0,
      paymentMethod: (json['paymentMethod'] ?? 'নগদ (Cash)').toString(),
      note: (json['note'] ?? '').toString(),
      date: DateTime.tryParse((json['date'] ?? '').toString()) ?? DateTime.now(),
      receiptPhotoUrl: json['receiptPhotoUrl']?.toString(),
    );
  }
}

/// Manages Student / Mess Boarder personal, study, coaching, transport & income records
/// with per-user offline persistence + Cloud Firestore real-time sync.
class StudentExpenseRepository extends ChangeNotifier {
  static const Uuid _uuid = Uuid();

  static const List<StudentCategoryMeta> defaultExpenseCategories = [
    // Education
    StudentCategoryMeta(
      id: 'coaching_fee',
      labelBn: 'কোচিং / প্রাইভেট ফি',
      labelEn: 'Coaching / Private Fee',
      group: StudentExpenseGroup.education,
      icon: Icons.cast_for_education_rounded,
    ),
    StudentCategoryMeta(
      id: 'school_college_fee',
      labelBn: 'স্কুল / কলেজ / ভার্সিটি ফি',
      labelEn: 'School / College / Varsity Fee',
      group: StudentExpenseGroup.education,
      icon: Icons.account_balance_rounded,
    ),
    StudentCategoryMeta(
      id: 'books_stationery',
      labelBn: 'বই, খাতা, কলম',
      labelEn: 'Books & Stationery',
      group: StudentExpenseGroup.education,
      icon: Icons.menu_book_rounded,
    ),
    StudentCategoryMeta(
      id: 'photocopy_print',
      labelBn: 'ফটোকপি / প্রিন্ট',
      labelEn: 'Photocopy / Print',
      group: StudentExpenseGroup.education,
      icon: Icons.print_rounded,
    ),
    StudentCategoryMeta(
      id: 'exam_course_fee',
      labelBn: 'পরীক্ষা / ফর্ম ফিলাপ / কোর্স',
      labelEn: 'Exam / Course Fee',
      group: StudentExpenseGroup.education,
      icon: Icons.assignment_rounded,
    ),
    // Mess & Food
    StudentCategoryMeta(
      id: 'seat_rent',
      labelBn: 'সিট / রুম ভাড়া',
      labelEn: 'Seat / Room Rent',
      group: StudentExpenseGroup.messFood,
      icon: Icons.bed_rounded,
    ),
    StudentCategoryMeta(
      id: 'mess_bazar_deposit',
      labelBn: 'মেস মিল / বাজার জমা',
      labelEn: 'Mess Meal / Bazar',
      group: StudentExpenseGroup.messFood,
      icon: Icons.rice_bowl_rounded,
    ),
    StudentCategoryMeta(
      id: 'snacks_tea',
      labelBn: 'নাস্তা / চা-কফি / টিফিন',
      labelEn: 'Snacks / Tea / Tiffin',
      group: StudentExpenseGroup.messFood,
      icon: Icons.local_cafe_rounded,
    ),
    // Transport
    StudentCategoryMeta(
      id: 'local_transport',
      labelBn: 'রিকশা / বাস / অটো ভাড়া',
      labelEn: 'Rickshaw / Bus / Auto',
      group: StudentExpenseGroup.transport,
      icon: Icons.directions_bus_rounded,
    ),
    StudentCategoryMeta(
      id: 'home_ticket',
      labelBn: 'বাড়ি যাওয়ার টিকেট',
      labelEn: 'Home Travel Ticket',
      group: StudentExpenseGroup.transport,
      icon: Icons.train_rounded,
    ),
    // Personal & Daily
    StudentCategoryMeta(
      id: 'mobile_internet',
      labelBn: 'মোবাইল রিচার্জ / ইন্টারনেট',
      labelEn: 'Mobile / Internet Pack',
      group: StudentExpenseGroup.personal,
      icon: Icons.wifi_rounded,
    ),
    StudentCategoryMeta(
      id: 'laundry_salon',
      labelBn: 'লন্ড্রি / সেলুন',
      labelEn: 'Laundry / Salon',
      group: StudentExpenseGroup.personal,
      icon: Icons.local_laundry_service_rounded,
    ),
    StudentCategoryMeta(
      id: 'medicine_health',
      labelBn: 'ওষুধ ও ডাক্তার',
      labelEn: 'Medicine & Doctor',
      group: StudentExpenseGroup.personal,
      icon: Icons.medical_services_rounded,
    ),
    StudentCategoryMeta(
      id: 'clothes_personal',
      labelBn: 'জামাকাপড় / প্রসাধনী',
      labelEn: 'Clothes & Personal',
      group: StudentExpenseGroup.personal,
      icon: Icons.checkroom_rounded,
    ),
    StudentCategoryMeta(
      id: 'other_expense',
      labelBn: 'অন্যান্য খরচ',
      labelEn: 'Other Expense',
      group: StudentExpenseGroup.personal,
      icon: Icons.more_horiz_rounded,
    ),
  ];

  static const List<StudentCategoryMeta> defaultIncomeCategories = [
    StudentCategoryMeta(
      id: 'from_family',
      labelBn: 'বাসা থেকে পাওয়া টাকা',
      labelEn: 'Allowance from Family',
      group: StudentExpenseGroup.income,
      icon: Icons.family_restroom_rounded,
    ),
    StudentCategoryMeta(
      id: 'tuition_income',
      labelBn: 'টিউশনি / পার্ট-টাইম আয়',
      labelEn: 'Tuition / Part-Time',
      group: StudentExpenseGroup.income,
      icon: Icons.payments_rounded,
    ),
    StudentCategoryMeta(
      id: 'scholarship',
      labelBn: 'বৃত্তি / উপবৃত্তি',
      labelEn: 'Scholarship / Stipend',
      group: StudentExpenseGroup.income,
      icon: Icons.emoji_events_rounded,
    ),
    StudentCategoryMeta(
      id: 'other_income',
      labelBn: 'অন্যান্য আয়',
      labelEn: 'Other Income',
      group: StudentExpenseGroup.income,
      icon: Icons.add_card_rounded,
    ),
  ];

  static const List<String> paymentMethods = [
    'নগদ (Cash)',
    'বিকাশ',
    'নগদ (Nagad)',
    'রকেট',
    'ব্যাংক / কার্ড',
  ];

  String _activeUid = '';
  DateTime _selectedMonth = DateTime(DateTime.now().year, DateTime.now().month);
  double _monthlyBudgetLimit = 0;
  final List<StudentTransaction> _transactions = [];
  final List<String> _customCategories = [];
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _cloudSub;

  DateTime get selectedMonth => _selectedMonth;
  double get monthlyBudgetLimit => _monthlyBudgetLimit;
  List<String> get customCategories => List.unmodifiable(_customCategories);

  List<StudentTransaction> get allTransactions => List.unmodifiable(_transactions);

  List<StudentTransaction> transactionsForMonth(DateTime month) {
    final list = _transactions
        .where((t) => t.date.year == month.year && t.date.month == month.month)
        .toList();
    list.sort((a, b) => b.date.compareTo(a.date));
    return list;
  }

  List<StudentTransaction> get currentMonthTransactions =>
      transactionsForMonth(_selectedMonth);

  double totalIncomeForMonth(DateTime month) => transactionsForMonth(month)
      .where((t) => t.isIncome)
      .fold(0.0, (acc, t) => acc + t.amount);

  double totalExpenseForMonth(DateTime month) => transactionsForMonth(month)
      .where((t) => !t.isIncome)
      .fold(0.0, (acc, t) => acc + t.amount);

  double get currentMonthIncome => totalIncomeForMonth(_selectedMonth);
  double get currentMonthExpense => totalExpenseForMonth(_selectedMonth);

  Map<StudentExpenseGroup, double> groupTotalsForMonth(DateTime month) {
    final map = <StudentExpenseGroup, double>{
      StudentExpenseGroup.education: 0,
      StudentExpenseGroup.messFood: 0,
      StudentExpenseGroup.transport: 0,
      StudentExpenseGroup.personal: 0,
    };
    for (final t in transactionsForMonth(month)) {
      if (!t.isIncome) {
        map[t.group] = (map[t.group] ?? 0) + t.amount;
      }
    }
    return map;
  }

  Map<String, double> categoryTotalsForMonth(DateTime month) {
    final map = <String, double>{};
    for (final t in transactionsForMonth(month)) {
      if (!t.isIncome) {
        map[t.categoryBn] = (map[t.categoryBn] ?? 0) + t.amount;
      }
    }
    return map;
  }

  void setSelectedMonth(DateTime month) {
    _selectedMonth = DateTime(month.year, month.month);
    notifyListeners();
  }

  Future<void> ensureLoadedForUser(String uid) async {
    final cleanUid = uid.trim();
    if (cleanUid.isEmpty || cleanUid == _activeUid) return;
    _activeUid = cleanUid;
    _transactions.clear();
    _customCategories.clear();
    _monthlyBudgetLimit = 0;
    await _cloudSub?.cancel();
    _cloudSub = null;

    await _loadLocal(cleanUid);
    notifyListeners();
    _listenCloud(cleanUid);
  }

  Future<void> _loadLocal(String uid) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString('tolate_student_tx_$uid');
      if (raw != null && raw.isNotEmpty) {
        final decoded = jsonDecode(raw) as List<dynamic>;
        _transactions
          ..clear()
          ..addAll(decoded.map((e) => StudentTransaction.fromJson(Map<String, dynamic>.from(e as Map))));
      }
      _monthlyBudgetLimit = prefs.getDouble('tolate_student_budget_$uid') ?? 0;
      _customCategories
        ..clear()
        ..addAll(prefs.getStringList('tolate_student_cats_$uid') ?? const []);
    } catch (_) {}
  }

  Future<void> _saveLocal() async {
    if (_activeUid.isEmpty) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        'tolate_student_tx_$_activeUid',
        jsonEncode(_transactions.map((t) => t.toJson()).toList()),
      );
      await prefs.setDouble('tolate_student_budget_$_activeUid', _monthlyBudgetLimit);
      await prefs.setStringList('tolate_student_cats_$_activeUid', _customCategories);
    } catch (_) {}
  }

  void _listenCloud(String uid) {
    final firestore = FirebaseService.firestore;
    if (firestore == null || !FirebaseService.isConfigured) return;
    try {
      _cloudSub = firestore
          .collection('users')
          .doc(uid)
          .collection('student_expenses')
          .snapshots()
          .listen((snap) {
        if (snap.docs.isEmpty) return;
        final byId = <String, StudentTransaction>{
          for (final t in _transactions) t.id: t,
        };
        for (final doc in snap.docs) {
          final data = doc.data();
          data['id'] ??= doc.id;
          final tx = StudentTransaction.fromJson(data);
          if (tx.id.isNotEmpty) byId[tx.id] = tx;
        }
        _transactions
          ..clear()
          ..addAll(byId.values);
        _transactions.sort((a, b) => b.date.compareTo(a.date));
        unawaited(_saveLocal());
        notifyListeners();
      }, onError: (_) {});
    } catch (_) {}
  }

  Future<void> setMonthlyBudgetLimit(double limit) async {
    _monthlyBudgetLimit = limit < 0 ? 0 : limit;
    await _saveLocal();
    notifyListeners();
  }

  Future<void> addCustomCategory(String label) async {
    final clean = label.trim();
    if (clean.isEmpty || _customCategories.contains(clean)) return;
    _customCategories.add(clean);
    await _saveLocal();
    notifyListeners();
  }

  Future<StudentTransaction> addTransaction({
    required bool isIncome,
    required StudentExpenseGroup group,
    required String categoryBn,
    required double amount,
    String paymentMethod = 'নগদ (Cash)',
    String note = '',
    DateTime? date,
    String? receiptPhotoUrl,
  }) async {
    final tx = StudentTransaction(
      id: _uuid.v4(),
      isIncome: isIncome,
      group: isIncome ? StudentExpenseGroup.income : group,
      categoryBn: categoryBn.trim().isEmpty ? 'অন্যান্য খরচ' : categoryBn.trim(),
      amount: amount,
      paymentMethod: paymentMethod,
      note: note.trim(),
      date: date ?? DateTime.now(),
      receiptPhotoUrl: receiptPhotoUrl,
    );
    _transactions.insert(0, tx);
    await _saveLocal();
    notifyListeners();

    final firestore = FirebaseService.firestore;
    if (_activeUid.isNotEmpty && firestore != null && FirebaseService.isConfigured) {
      unawaited(
        firestore
            .collection('users')
            .doc(_activeUid)
            .collection('student_expenses')
            .doc(tx.id)
            .set(tx.toJson(), SetOptions(merge: true))
            .catchError((_) {}),
      );
    }
    return tx;
  }

  Future<void> deleteTransaction(String id) async {
    _transactions.removeWhere((t) => t.id == id);
    await _saveLocal();
    notifyListeners();

    final firestore = FirebaseService.firestore;
    if (_activeUid.isNotEmpty && firestore != null && FirebaseService.isConfigured) {
      unawaited(
        firestore
            .collection('users')
            .doc(_activeUid)
            .collection('student_expenses')
            .doc(id)
            .delete()
            .catchError((_) {}),
      );
    }
  }

  /// Builds a clean WhatsApp-ready monthly expense report for parents/guardians.
  String buildGuardianWhatsappSummary({
    required String studentName,
    required DateTime month,
    required double messMealDue,
  }) {
    const monthsBn = [
      'জানুয়ারি', 'ফেব্রুয়ারি', 'মার্চ', 'এপ্রিল', 'মে', 'জুন',
      'জুলাই', 'আগস্ট', 'সেপ্টেম্বর', 'অক্টোবর', 'নভেম্বর', 'ডিসেম্বর',
    ];
    final mLabel = '${monthsBn[month.month - 1]} ${month.year}';
    final income = totalIncomeForMonth(month);
    final personalExp = totalExpenseForMonth(month);
    final grandTotalExp = personalExp + messMealDue;
    final remaining = income - grandTotalExp;
    final groups = groupTotalsForMonth(month);

    final buf = StringBuffer()
      ..writeln('📊 *মাসিক খরচের হিসাব ($mLabel)*')
      ..writeln('👤 নাম: $studentName')
      ..writeln('━━━━━━━━━━━━━━━━━━━━')
      ..writeln('💰 মোট প্রাপ্ত টাকা / আয়: ৳${income.toStringAsFixed(0)}')
      ..writeln('💸 মোট খরচ: ৳${grandTotalExp.toStringAsFixed(0)}')
      ..writeln('   • পড়াশোনা ও শিক্ষা: ৳${(groups[StudentExpenseGroup.education] ?? 0).toStringAsFixed(0)}')
      ..writeln('   • থাকা ও খাবার: ৳${(groups[StudentExpenseGroup.messFood] ?? 0).toStringAsFixed(0)}')
      ..writeln('   • যাতায়াত: ৳${(groups[StudentExpenseGroup.transport] ?? 0).toStringAsFixed(0)}')
      ..writeln('   • দৈনন্দিন ও ব্যক্তিগত: ৳${(groups[StudentExpenseGroup.personal] ?? 0).toStringAsFixed(0)}');
    if (messMealDue > 0) {
      buf.writeln('   • মেস মিল বিল: ৳${messMealDue.toStringAsFixed(0)}');
    }
    buf
      ..writeln('━━━━━━━━━━━━━━━━━━━━')
      ..writeln(remaining >= 0
          ? '✅ হাতে অবশিষ্ট আছে: ৳${remaining.toStringAsFixed(0)}'
          : '⚠️ ঘাটতি / অতিরিক্ত খরচ: ৳${remaining.abs().toStringAsFixed(0)}')
      ..writeln('')
      ..writeln('— ToLate অ্যাপ থেকে পাঠানো হয়েছে');
    return buf.toString();
  }

  /// Resolves a category string to its matching group.
  static StudentExpenseGroup inferGroupFromCategory(String category, {bool isIncome = false}) {
    if (isIncome) return StudentExpenseGroup.income;
    final lower = category.toLowerCase();
    for (final c in defaultExpenseCategories) {
      if (c.labelBn == category || c.labelEn.toLowerCase() == lower || c.id == lower) {
        return c.group;
      }
    }
    if (lower.contains('কোচিং') ||
        lower.contains('প্রাইভেট') ||
        lower.contains('স্কুল') ||
        lower.contains('কলেজ') ||
        lower.contains('ভার্সিটি') ||
        lower.contains('বই') ||
        lower.contains('খাতা') ||
        lower.contains('কলম') ||
        lower.contains('ফটোকপি') ||
        lower.contains('পরীক্ষা') ||
        lower.contains('কোর্স') ||
        lower.contains('টিউশন ফি') ||
        lower.contains('study') ||
        lower.contains('coaching') ||
        lower.contains('book')) {
      return StudentExpenseGroup.education;
    }
    if (lower.contains('মিল') ||
        lower.contains('বাজার') ||
        lower.contains('সিট') ||
        lower.contains('রুম') ||
        lower.contains('নাস্তা') ||
        lower.contains('চা') ||
        lower.contains('কফি') ||
        lower.contains('খাবার') ||
        lower.contains('টিফিন') ||
        lower.contains('mess') ||
        lower.contains('food')) {
      return StudentExpenseGroup.messFood;
    }
    if (lower.contains('রিকশা') ||
        lower.contains('বাস') ||
        lower.contains('অটো') ||
        lower.contains('সিএনজি') ||
        lower.contains('ট্রেন') ||
        lower.contains('টিকেট') ||
        lower.contains('যাতায়াত') ||
        lower.contains('ভাড়া') && !lower.contains('রুম') && !lower.contains('সিট')) {
      return StudentExpenseGroup.transport;
    }
    return StudentExpenseGroup.personal;
  }

  @override
  void dispose() {
    _cloudSub?.cancel();
    super.dispose();
  }
}
