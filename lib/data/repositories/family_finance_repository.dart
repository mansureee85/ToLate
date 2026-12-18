import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

/// A single family income or expense transaction (full Paribarik Khoroch model).
class FamilyTransaction {
  final String id;
  final bool isIncome;
  final String category;
  final double amount;
  final String note;
  final DateTime date;
  final String paidBy; // কিভাবে / কোন মাধ্যম (Cash, Bank, bKash, Nagad, Rocket, Credit Card)
  final String forWhom; // কার উদ্দেশ্যে (পরিবার, নিজের জন্য, স্ত্রী/স্বামী, সন্তান, বাবা-মা, অফিস, দান)
  final String item; // পণ্য/আইটেম (যেমন: চাল, মাছ, ওষুধ)
  final double? quantity; // পরিমাণ
  final String unit; // একক (কেজি, লিটার, পিস, ডজন)
  final double? unitPrice; // একক দর
  final String eventName; // বিশেষ অনুষ্ঠান / সফর ট্যাগ
  final String accountingMonth; // আয়ের প্রযোজ্য মাস (YYYY-MM)
  final bool isMegaBazar; // মাসিক বড় বাজার কিনা
  final bool isReimbursable; // অফিস/অন্যের কাছ থেকে ফেরতযোগ্য কিনা
  final bool isReimbursed; // ফেরত পাওয়া গেছে কিনা

  const FamilyTransaction({
    required this.id,
    required this.isIncome,
    required this.category,
    required this.amount,
    required this.note,
    required this.date,
    this.paidBy = 'আমার পকেট (My Pocket)',
    this.forWhom = 'পরিবার (Family)',
    this.item = '',
    this.quantity,
    this.unit = '',
    this.unitPrice,
    this.eventName = '',
    this.accountingMonth = '',
    this.isMegaBazar = false,
    this.isReimbursable = false,
    this.isReimbursed = false,
  });

  FamilyTransaction copyWith({bool? isReimbursed}) => FamilyTransaction(
        id: id,
        isIncome: isIncome,
        category: category,
        amount: amount,
        note: note,
        date: date,
        paidBy: paidBy,
        forWhom: forWhom,
        item: item,
        quantity: quantity,
        unit: unit,
        unitPrice: unitPrice,
        eventName: eventName,
        accountingMonth: accountingMonth,
        isMegaBazar: isMegaBazar,
        isReimbursable: isReimbursable,
        isReimbursed: isReimbursed ?? this.isReimbursed,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'isIncome': isIncome,
        'category': category,
        'amount': amount,
        'note': note,
        'date': date.toIso8601String(),
        'paidBy': paidBy,
        'forWhom': forWhom,
        'item': item,
        'quantity': quantity,
        'unit': unit,
        'unitPrice': unitPrice,
        'eventName': eventName,
        'accountingMonth': accountingMonth,
        'isMegaBazar': isMegaBazar,
        'isReimbursable': isReimbursable,
        'isReimbursed': isReimbursed,
      };

  factory FamilyTransaction.fromJson(Map<String, dynamic> json) => FamilyTransaction(
        id: json['id'] as String? ?? '',
        isIncome: json['isIncome'] as bool? ?? false,
        category: json['category'] as String? ?? 'অন্যান্য',
        amount: (json['amount'] as num?)?.toDouble() ?? 0,
        note: json['note'] as String? ?? '',
        date: DateTime.tryParse(json['date'] as String? ?? '') ?? DateTime.now(),
        paidBy: json['paidBy'] as String? ?? 'আমার পকেট (My Pocket)',
        forWhom: json['forWhom'] as String? ?? 'পরিবার (Family)',
        item: json['item'] as String? ?? '',
        quantity: (json['quantity'] as num?)?.toDouble(),
        unit: json['unit'] as String? ?? '',
        unitPrice: (json['unitPrice'] as num?)?.toDouble(),
        eventName: json['eventName'] as String? ?? '',
        accountingMonth: json['accountingMonth'] as String? ?? '',
        isMegaBazar: json['isMegaBazar'] as bool? ?? false,
        isReimbursable: json['isReimbursable'] as bool? ?? false,
        isReimbursed: json['isReimbursed'] as bool? ?? false,
      );
}

/// Loan / ধার-দেনা entry (পাওনা = lent to someone, দেনা = borrowed from someone).
class FamilyLoanEntry {
  final String id;
  final String personName;
  final double amount;
  final bool isPayable; // true = দেনা (I owe), false = পাওনা (Owed to me)
  final String note;
  final bool isSettled;
  final DateTime createdAt;

  const FamilyLoanEntry({
    required this.id,
    required this.personName,
    required this.amount,
    required this.isPayable,
    required this.note,
    this.isSettled = false,
    required this.createdAt,
  });

  FamilyLoanEntry copyWith({bool? isSettled}) => FamilyLoanEntry(
        id: id,
        personName: personName,
        amount: amount,
        isPayable: isPayable,
        note: note,
        isSettled: isSettled ?? this.isSettled,
        createdAt: createdAt,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'personName': personName,
        'amount': amount,
        'isPayable': isPayable,
        'note': note,
        'isSettled': isSettled,
        'createdAt': createdAt.toIso8601String(),
      };

  factory FamilyLoanEntry.fromJson(Map<String, dynamic> json) => FamilyLoanEntry(
        id: json['id'] as String? ?? '',
        personName: json['personName'] as String? ?? '',
        amount: (json['amount'] as num?)?.toDouble() ?? 0,
        isPayable: json['isPayable'] as bool? ?? true,
        note: json['note'] as String? ?? '',
        isSettled: json['isSettled'] as bool? ?? false,
        createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ?? DateTime.now(),
      );
}

/// Recurring monthly bill reminder (School Fee, Internet Bill, Credit Card, Loan Installment).
class FamilyBillReminder {
  final String id;
  final String title;
  final double amount;
  final int dueDayOfMonth;
  final bool isPaidThisMonth;

  const FamilyBillReminder({
    required this.id,
    required this.title,
    required this.amount,
    required this.dueDayOfMonth,
    this.isPaidThisMonth = false,
  });

  FamilyBillReminder copyWith({bool? isPaidThisMonth}) => FamilyBillReminder(
        id: id,
        title: title,
        amount: amount,
        dueDayOfMonth: dueDayOfMonth,
        isPaidThisMonth: isPaidThisMonth ?? this.isPaidThisMonth,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'amount': amount,
        'dueDayOfMonth': dueDayOfMonth,
        'isPaidThisMonth': isPaidThisMonth,
      };

  factory FamilyBillReminder.fromJson(Map<String, dynamic> json) => FamilyBillReminder(
        id: json['id'] as String? ?? '',
        title: json['title'] as String? ?? '',
        amount: (json['amount'] as num?)?.toDouble() ?? 0,
        dueDayOfMonth: (json['dueDayOfMonth'] as num?)?.toInt() ?? 10,
        isPaidThisMonth: json['isPaidThisMonth'] as bool? ?? false,
      );
}

/// Credit Card model (adapted from Paribarik Khoroch).
class FamilyCreditCard {
  final String id;
  final String name;
  final double creditLimit;
  final double openingOutstanding;
  final double purchasesOutstanding;
  final double cashAdvanceOutstanding;
  final double paymentsApplied;
  final int statementDay; // 1..28
  final int dueDay; // 1..31

  const FamilyCreditCard({
    required this.id,
    required this.name,
    this.creditLimit = 100000.0,
    this.openingOutstanding = 0.0,
    this.purchasesOutstanding = 0.0,
    this.cashAdvanceOutstanding = 0.0,
    this.paymentsApplied = 0.0,
    this.statementDay = 15,
    this.dueDay = 5,
  });

  double get totalOutstanding {
    final raw = openingOutstanding +
        purchasesOutstanding +
        cashAdvanceOutstanding -
        paymentsApplied;
    return raw > 0 ? raw : 0.0;
  }

  double get availableLimit {
    final avail = creditLimit - totalOutstanding;
    return avail > 0 ? avail : 0.0;
  }

  double get utilizationRatio {
    if (creditLimit <= 0) return 0.0;
    return (totalOutstanding / creditLimit).clamp(0.0, 1.0);
  }

  FamilyCreditCard copyWith({
    String? name,
    double? creditLimit,
    double? openingOutstanding,
    double? purchasesOutstanding,
    double? cashAdvanceOutstanding,
    double? paymentsApplied,
    int? statementDay,
    int? dueDay,
  }) =>
      FamilyCreditCard(
        id: id,
        name: name ?? this.name,
        creditLimit: creditLimit ?? this.creditLimit,
        openingOutstanding: openingOutstanding ?? this.openingOutstanding,
        purchasesOutstanding: purchasesOutstanding ?? this.purchasesOutstanding,
        cashAdvanceOutstanding: cashAdvanceOutstanding ?? this.cashAdvanceOutstanding,
        paymentsApplied: paymentsApplied ?? this.paymentsApplied,
        statementDay: statementDay ?? this.statementDay,
        dueDay: dueDay ?? this.dueDay,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'creditLimit': creditLimit,
        'openingOutstanding': openingOutstanding,
        'purchasesOutstanding': purchasesOutstanding,
        'cashAdvanceOutstanding': cashAdvanceOutstanding,
        'paymentsApplied': paymentsApplied,
        'statementDay': statementDay,
        'dueDay': dueDay,
      };

  factory FamilyCreditCard.fromJson(Map<String, dynamic> json) => FamilyCreditCard(
        id: json['id'] as String? ?? '',
        name: json['name'] as String? ?? '',
        creditLimit: (json['creditLimit'] as num?)?.toDouble() ?? 100000.0,
        openingOutstanding: (json['openingOutstanding'] as num?)?.toDouble() ?? 0.0,
        purchasesOutstanding: (json['purchasesOutstanding'] as num?)?.toDouble() ?? 0.0,
        cashAdvanceOutstanding: (json['cashAdvanceOutstanding'] as num?)?.toDouble() ?? 0.0,
        paymentsApplied: (json['paymentsApplied'] as num?)?.toDouble() ?? 0.0,
        statementDay: (json['statementDay'] as num?)?.toInt() ?? 15,
        dueDay: (json['dueDay'] as num?)?.toInt() ?? 5,
      );
}

/// Credit Card transaction types: purchase, cashAdvance, payment, reward, charge.
enum CreditCardTxType { purchase, cashAdvance, payment, reward, charge }

class CreditCardTx {
  final String id;
  final String cardId;
  final CreditCardTxType type;
  final double amount;
  final String note;
  final DateTime date;

  const CreditCardTx({
    required this.id,
    required this.cardId,
    required this.type,
    required this.amount,
    required this.note,
    required this.date,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'cardId': cardId,
        'type': type.name,
        'amount': amount,
        'note': note,
        'date': date.toIso8601String(),
      };

  factory CreditCardTx.fromJson(Map<String, dynamic> json) {
    final typeName = json['type'] as String? ?? 'purchase';
    final parsedType = CreditCardTxType.values.firstWhere(
      (e) => e.name == typeName,
      orElse: () => CreditCardTxType.purchase,
    );
    return CreditCardTx(
      id: json['id'] as String? ?? '',
      cardId: json['cardId'] as String? ?? '',
      type: parsedType,
      amount: (json['amount'] as num?)?.toDouble() ?? 0,
      note: json['note'] as String? ?? '',
      date: DateTime.tryParse(json['date'] as String? ?? '') ?? DateTime.now(),
    );
  }
}

/// FIFO billing cycle summary for a credit card (last statement vs unbilled next cycle).
class CreditCardBillingSummary {
  final DateTime lastStatementDate;
  final DateTime currentDueDate;
  final DateTime nextStatementDate;
  final double currentBilledDue;
  final double nextCycleUnbilled;
  final int daysUntilDue;
  final List<CreditCardTx> cardTransactions;

  const CreditCardBillingSummary({
    required this.lastStatementDate,
    required this.currentDueDate,
    required this.nextStatementDate,
    required this.currentBilledDue,
    required this.nextCycleUnbilled,
    required this.daysUntilDue,
    required this.cardTransactions,
  });
}

/// Complete Family Finance Repository (Paribarik Khoroch integration inside ToLate).
class FamilyFinanceRepository extends ChangeNotifier {
  static const String _storageKey = 'tolate_family_finance_v1';

  static const List<String> expenseCategories = [
    'বাজার ও মুদি (Grocery)',
    'সবজি ও ফল',
    'মাছ ও মাংস',
    'চাল / তেল / পেঁয়াজ',
    'বাসা ভাড়া',
    'বিদ্যুৎ / গ্যাস / পানি / WiFi',
    'যাতায়াত ও টিকেট (Transport)',
    'বাইক / জ্বালানি (Bike & Fuel)',
    'মোবাইল রিচার্জ (Recharge)',
    'স্কুল ও পড়াশোনা (Education)',
    'চিকিৎসা ও ওষুধ (Medicine)',
    'শিশু ও প্যাম্পারস (Baby Care)',
    'খাবার ও চা/নাস্তা (Food)',
    'কাপড় ও শপিং (Clothing)',
    'দান / সাদাকাহ / যাকাত',
    'ক্রেডিট কার্ড ও ব্যাংক চার্জ',
    'অন্যান্য',
  ];

  static const List<String> incomeCategories = [
    'বেতন (Salary)',
    'বোনাস (Bonus)',
    'ব্যবসা (Business)',
    'বাসা ভাড়া আয়',
    'ভাতা / টিফিন / TDA',
    'ফ্রিল্যান্সিং',
    'অন্যান্য আয়',
  ];

  static const List<String> defaultWallets = [
    'আমার পকেট (My Pocket)',
    'পরিবারের নগদ (Family Cash)',
    'ব্যাংক অ্যাকাউন্ট (Bank)',
    'বিকাশ (bKash)',
    'নগদ (Nagad)',
    'রকেট (Rocket)',
  ];

  static const List<String> defaultForWhomList = [
    'পরিবার (Family)',
    'নিজের জন্য',
    'স্ত্রী / স্বামী',
    'সন্তান',
    'বাবা-মা',
    'অফিস (Office)',
    'অতিথি / আত্মীয়',
    'দান / সাদাকাহ',
  ];

  static const List<String> commonUnits = [
    '',
    'কেজি',
    'গ্রাম',
    'লিটার',
    'পিস',
    'ডজন',
    'প্যাকেট',
    'হালি',
  ];

  final List<FamilyTransaction> _transactions = [];
  final Map<String, double> _categoryBudgets = {};
  final List<FamilyLoanEntry> _loans = [];
  final List<FamilyBillReminder> _reminders = [];
  final List<FamilyCreditCard> _creditCards = [];
  final List<CreditCardTx> _cardTransactions = [];
  final Map<String, double> _walletOpeningBalances = {
    'আমার পকেট (My Pocket)': 0.0,
    'পরিবারের নগদ (Family Cash)': 0.0,
    'ব্যাংক অ্যাকাউন্ট (Bank)': 0.0,
    'বিকাশ (bKash)': 0.0,
    'নগদ (Nagad)': 0.0,
    'রকেট (Rocket)': 0.0,
  };
  final List<String> _customMembers = [];
  final List<String> _customIncomeSources = [];

  FamilyFinanceRepository() {
    _load();
  }

  List<FamilyTransaction> get transactions => List.unmodifiable(_transactions);
  Map<String, double> get categoryBudgets => Map.unmodifiable(_categoryBudgets);
  List<FamilyLoanEntry> get loans => List.unmodifiable(_loans);
  List<FamilyBillReminder> get reminders => List.unmodifiable(_reminders);
  List<FamilyCreditCard> get creditCards => List.unmodifiable(_creditCards);
  List<CreditCardTx> get cardTransactions => List.unmodifiable(_cardTransactions);

  List<String> get forWhomOptions => [...defaultForWhomList, ..._customMembers];
  List<String> get incomeSourceOptions => [...incomeCategories, ..._customIncomeSources];

  List<String> get paymentSourceOptions => [
        ...defaultWallets,
        ..._creditCards.map((c) => c.name),
      ];

  List<FamilyTransaction> transactionsForWallet(String walletName) =>
      _transactions.where((t) => t.paidBy == walletName).toList();

  double walletBalance(String walletName) {
    final opening = _walletOpeningBalances[walletName] ?? 0.0;
    double delta = 0.0;
    for (final tx in _transactions) {
      if (tx.paidBy == walletName) {
        delta += tx.isIncome ? tx.amount : -tx.amount;
      }
    }
    return opening + delta;
  }

  double get totalWalletBalance =>
      defaultWallets.fold(0.0, (s, w) => s + walletBalance(w));

  Map<String, double> get expenseByPerson {
    final map = <String, double>{};
    for (final tx in _transactions.where((t) => !t.isIncome)) {
      map[tx.forWhom] = (map[tx.forWhom] ?? 0) + tx.amount;
    }
    return map;
  }

  Map<String, double> get expenseBySource {
    final map = <String, double>{};
    for (final tx in _transactions.where((t) => !t.isIncome)) {
      map[tx.paidBy] = (map[tx.paidBy] ?? 0) + tx.amount;
    }
    return map;
  }

  Map<String, double> get expenseByCategory {
    final map = <String, double>{};
    for (final tx in _transactions.where((t) => !t.isIncome)) {
      map[tx.category] = (map[tx.category] ?? 0) + tx.amount;
    }
    return map;
  }

  Map<String, double> get expenseByEvent {
    final map = <String, double>{};
    for (final tx in _transactions.where((t) => !t.isIncome && t.eventName.isNotEmpty)) {
      map[tx.eventName] = (map[tx.eventName] ?? 0) + tx.amount;
    }
    return map;
  }

  double get totalCharitySpent => _transactions
      .where((t) =>
          !t.isIncome &&
          (t.category.contains('দান') || t.forWhom.contains('দান')))
      .fold(0.0, (s, t) => s + t.amount);

  double get pendingReimbursementTotal => _transactions
      .where((t) => !t.isIncome && t.isReimbursable && !t.isReimbursed)
      .fold(0.0, (s, t) => s + t.amount);

  double get totalCreditCardOutstanding =>
      _creditCards.fold(0.0, (s, c) => s + c.totalOutstanding);

  double get totalCreditCardLimit =>
      _creditCards.fold(0.0, (s, c) => s + c.creditLimit);

  double get totalIncome =>
      _transactions.where((t) => t.isIncome).fold(0.0, (s, t) => s + t.amount);

  double get totalExpense =>
      _transactions.where((t) => !t.isIncome).fold(0.0, (s, t) => s + t.amount);

  double get netBalance => totalIncome - totalExpense;

  double spentForCategory(String category) => _transactions
      .where((t) => !t.isIncome && t.category == category)
      .fold(0.0, (s, t) => s + t.amount);

  double get totalPayableLoans =>
      _loans.where((l) => !l.isSettled && l.isPayable).fold(0.0, (s, l) => s + l.amount);

  double get totalReceivableLoans =>
      _loans.where((l) => !l.isSettled && !l.isPayable).fold(0.0, (s, l) => s + l.amount);

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_storageKey);
      if (raw == null || raw.isEmpty) return;
      final map = jsonDecode(raw) as Map<String, dynamic>;
      _transactions
        ..clear()
        ..addAll((map['transactions'] as List<dynamic>? ?? [])
            .map((e) => FamilyTransaction.fromJson(e as Map<String, dynamic>)));
      _categoryBudgets.clear();
      (map['budgets'] as Map<String, dynamic>? ?? {}).forEach((k, v) {
        _categoryBudgets[k] = (v as num).toDouble();
      });
      _loans
        ..clear()
        ..addAll((map['loans'] as List<dynamic>? ?? [])
            .map((e) => FamilyLoanEntry.fromJson(e as Map<String, dynamic>)));
      _reminders
        ..clear()
        ..addAll((map['reminders'] as List<dynamic>? ?? [])
            .map((e) => FamilyBillReminder.fromJson(e as Map<String, dynamic>)));
      _creditCards
        ..clear()
        ..addAll((map['creditCards'] as List<dynamic>? ?? [])
            .map((e) => FamilyCreditCard.fromJson(e as Map<String, dynamic>)));
      _cardTransactions
        ..clear()
        ..addAll((map['cardTransactions'] as List<dynamic>? ?? [])
            .map((e) => CreditCardTx.fromJson(e as Map<String, dynamic>)));
      final savedWallets = map['walletOpenings'] as Map<String, dynamic>? ?? {};
      savedWallets.forEach((k, v) {
        _walletOpeningBalances[k] = (v as num).toDouble();
      });
      _customMembers
        ..clear()
        ..addAll((map['customMembers'] as List<dynamic>? ?? []).map((e) => e.toString()));
      notifyListeners();
    } catch (_) {}
  }

  Future<void> _save() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _storageKey,
        jsonEncode({
          'transactions': _transactions.map((e) => e.toJson()).toList(),
          'budgets': _categoryBudgets,
          'loans': _loans.map((e) => e.toJson()).toList(),
          'reminders': _reminders.map((e) => e.toJson()).toList(),
          'creditCards': _creditCards.map((e) => e.toJson()).toList(),
          'cardTransactions': _cardTransactions.map((e) => e.toJson()).toList(),
          'walletOpenings': _walletOpeningBalances,
          'customMembers': _customMembers,
        }),
      );
    } catch (_) {}
  }

  Future<void> addTransaction({
    required bool isIncome,
    required String category,
    required double amount,
    required String note,
    DateTime? date,
    String paidBy = 'আমার পকেট (My Pocket)',
    String forWhom = 'পরিবার (Family)',
    String item = '',
    double? quantity,
    String unit = '',
    double? unitPrice,
    String eventName = '',
    String accountingMonth = '',
    bool isMegaBazar = false,
    bool isReimbursable = false,
  }) async {
    final txDate = date ?? DateTime.now();
    _transactions.insert(
      0,
      FamilyTransaction(
        id: const Uuid().v4(),
        isIncome: isIncome,
        category: category,
        amount: amount,
        note: note.trim(),
        date: txDate,
        paidBy: paidBy,
        forWhom: forWhom,
        item: item.trim(),
        quantity: quantity,
        unit: unit.trim(),
        unitPrice: unitPrice,
        eventName: eventName.trim(),
        accountingMonth: accountingMonth.trim(),
        isMegaBazar: isMegaBazar,
        isReimbursable: isReimbursable,
      ),
    );

    // If paid via a tracked Credit Card, also update the Credit Card's purchase outstanding!
    if (!isIncome) {
      final cardIdx = _creditCards.indexWhere((c) => c.name == paidBy);
      if (cardIdx != -1) {
        final card = _creditCards[cardIdx];
        _creditCards[cardIdx] = card.copyWith(
          purchasesOutstanding: card.purchasesOutstanding + amount,
        );
        _cardTransactions.insert(
          0,
          CreditCardTx(
            id: const Uuid().v4(),
            cardId: card.id,
            type: CreditCardTxType.purchase,
            amount: amount,
            note: item.trim().isNotEmpty ? '${item.trim()} ($forWhom)' : '$category ($forWhom)',
            date: txDate,
          ),
        );
      }
    }

    notifyListeners();
    await _save();
  }

  Future<void> toggleReimbursed(String txId) async {
    final idx = _transactions.indexWhere((t) => t.id == txId);
    if (idx == -1) return;
    _transactions[idx] = _transactions[idx].copyWith(isReimbursed: !_transactions[idx].isReimbursed);
    notifyListeners();
    await _save();
  }

  Future<void> setWalletOpeningBalance(String walletName, double balance) async {
    _walletOpeningBalances[walletName] = balance;
    notifyListeners();
    await _save();
  }

  Future<void> transferBetweenWallets({
    required String fromWallet,
    required String toWallet,
    required double amount,
    String note = '',
  }) async {
    if (fromWallet == toWallet || amount <= 0) return;
    final now = DateTime.now();
    _transactions.insert(
      0,
      FamilyTransaction(
        id: const Uuid().v4(),
        isIncome: true,
        category: 'ওয়ালেট ট্রান্সফার',
        amount: amount,
        note: '$fromWallet → $toWallet${note.trim().isNotEmpty ? " (${note.trim()})" : ""}',
        date: now,
        paidBy: toWallet,
        forWhom: 'নিজের জন্য',
      ),
    );
    _transactions.insert(
      0,
      FamilyTransaction(
        id: const Uuid().v4(),
        isIncome: false,
        category: 'ওয়ালেট ট্রান্সফার',
        amount: amount,
        note: '$fromWallet → $toWallet${note.trim().isNotEmpty ? " (${note.trim()})" : ""}',
        date: now,
        paidBy: fromWallet,
        forWhom: 'নিজের জন্য',
      ),
    );
    notifyListeners();
    await _save();
  }

  Future<void> addFamilyMember(String name) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty || forWhomOptions.contains(trimmed)) return;
    _customMembers.add(trimmed);
    notifyListeners();
    await _save();
  }

  Future<void> addCustomIncomeSource(String source) async {
    final trimmed = source.trim();
    if (trimmed.isEmpty || incomeSourceOptions.contains(trimmed)) return;
    _customIncomeSources.add(trimmed);
    notifyListeners();
    await _save();
  }

  /// ATM Withdrawal with optional Split between My Pocket and Family Cash (Paribarik Khoroch).
  Future<void> recordAtmWithdrawal({
    required String fromBank,
    required double toPocketAmount,
    required double toFamilyCashAmount,
    String note = '',
  }) async {
    final total = toPocketAmount + toFamilyCashAmount;
    if (total <= 0) return;
    final now = DateTime.now();
    final suffix = note.trim().isNotEmpty ? ' (${note.trim()})' : '';

    _transactions.insert(
      0,
      FamilyTransaction(
        id: const Uuid().v4(),
        isIncome: false,
        category: 'ATM উত্তোলন',
        amount: total,
        note: 'ATM উত্তোলন$suffix',
        date: now,
        paidBy: fromBank,
        forWhom: 'নিজের জন্য',
      ),
    );
    if (toPocketAmount > 0) {
      _transactions.insert(
        0,
        FamilyTransaction(
          id: const Uuid().v4(),
          isIncome: true,
          category: 'ATM উত্তোলন',
          amount: toPocketAmount,
          note: '$fromBank → আমার পকেট$suffix',
          date: now,
          paidBy: defaultWallets[0],
          forWhom: 'নিজের জন্য',
        ),
      );
    }
    if (toFamilyCashAmount > 0) {
      _transactions.insert(
        0,
        FamilyTransaction(
          id: const Uuid().v4(),
          isIncome: true,
          category: 'ATM উত্তোলন',
          amount: toFamilyCashAmount,
          note: '$fromBank → পরিবারের নগদ$suffix',
          date: now,
          paidBy: defaultWallets[1],
          forWhom: 'পরিবার (Family)',
        ),
      );
    }
    notifyListeners();
    await _save();
  }

  /// Yearly Reward Points vs Bank Service Charge summary for a Credit Card.
  ({double rewards, double charges, double net, int rewardCount, int chargeCount})
      cardBenefitSummary(String cardId, {int? year}) {
    final txs = _cardTransactions.where((t) {
      if (t.cardId != cardId) return false;
      if (year != null && t.date.year != year) return false;
      return t.type == CreditCardTxType.reward || t.type == CreditCardTxType.charge;
    }).toList();
    double r = 0, c = 0;
    int rCnt = 0, cCnt = 0;
    for (final tx in txs) {
      if (tx.type == CreditCardTxType.reward) {
        r += tx.amount;
        rCnt++;
      } else {
        c += tx.amount;
        cCnt++;
      }
    }
    return (rewards: r, charges: c, net: r - c, rewardCount: rCnt, chargeCount: cCnt);
  }

  Future<void> setCategoryBudget(String category, double limitAmount) async {
    if (limitAmount <= 0) {
      _categoryBudgets.remove(category);
    } else {
      _categoryBudgets[category] = limitAmount;
    }
    notifyListeners();
    await _save();
  }

  Future<void> addLoan({
    required String personName,
    required double amount,
    required bool isPayable,
    required String note,
  }) async {
    _loans.insert(
      0,
      FamilyLoanEntry(
        id: const Uuid().v4(),
        personName: personName.trim(),
        amount: amount,
        isPayable: isPayable,
        note: note.trim(),
        createdAt: DateTime.now(),
      ),
    );
    notifyListeners();
    await _save();
  }

  Future<void> toggleLoanSettled(String loanId) async {
    final idx = _loans.indexWhere((l) => l.id == loanId);
    if (idx == -1) return;
    _loans[idx] = _loans[idx].copyWith(isSettled: !_loans[idx].isSettled);
    notifyListeners();
    await _save();
  }

  Future<void> addBillReminder({
    required String title,
    required double amount,
    required int dueDayOfMonth,
  }) async {
    _reminders.insert(
      0,
      FamilyBillReminder(
        id: const Uuid().v4(),
        title: title.trim(),
        amount: amount,
        dueDayOfMonth: dueDayOfMonth.clamp(1, 31),
      ),
    );
    notifyListeners();
    await _save();
  }

  Future<void> toggleBillPaid(String reminderId) async {
    final idx = _reminders.indexWhere((r) => r.id == reminderId);
    if (idx == -1) return;
    _reminders[idx] = _reminders[idx].copyWith(isPaidThisMonth: !_reminders[idx].isPaidThisMonth);
    notifyListeners();
    await _save();
  }

  // ---- Credit Card Management (adapted from Paribarik Khoroch) ----

  Future<FamilyCreditCard> addCreditCard({
    required String name,
    required double creditLimit,
    double openingOutstanding = 0.0,
    int statementDay = 15,
    int dueDay = 5,
  }) async {
    final card = FamilyCreditCard(
      id: const Uuid().v4(),
      name: name.trim(),
      creditLimit: creditLimit > 0 ? creditLimit : 100000.0,
      openingOutstanding: openingOutstanding > 0 ? openingOutstanding : 0.0,
      statementDay: statementDay.clamp(1, 28),
      dueDay: dueDay.clamp(1, 31),
    );
    _creditCards.add(card);
    notifyListeners();
    await _save();
    return card;
  }

  Future<void> updateCreditCard(FamilyCreditCard updated) async {
    final idx = _creditCards.indexWhere((c) => c.id == updated.id);
    if (idx == -1) return;
    _creditCards[idx] = updated;
    notifyListeners();
    await _save();
  }

  Future<void> deleteCreditCard(String cardId) async {
    _creditCards.removeWhere((c) => c.id == cardId);
    _cardTransactions.removeWhere((t) => t.cardId == cardId);
    notifyListeners();
    await _save();
  }

  Future<void> recordCardTransaction({
    required String cardId,
    required CreditCardTxType type,
    required double amount,
    required String note,
    DateTime? date,
    bool alsoLogFamilyExpenseOnPayment = true,
  }) async {
    if (amount <= 0) return;
    final idx = _creditCards.indexWhere((c) => c.id == cardId);
    if (idx == -1) return;

    final card = _creditCards[idx];
    final txDate = date ?? DateTime.now();

    _cardTransactions.insert(
      0,
      CreditCardTx(
        id: const Uuid().v4(),
        cardId: cardId,
        type: type,
        amount: amount,
        note: note.trim(),
        date: txDate,
      ),
    );

    if (type == CreditCardTxType.purchase) {
      _creditCards[idx] = card.copyWith(
        purchasesOutstanding: card.purchasesOutstanding + amount,
      );
    } else if (type == CreditCardTxType.cashAdvance) {
      _creditCards[idx] = card.copyWith(
        cashAdvanceOutstanding: card.cashAdvanceOutstanding + amount,
      );
    } else if (type == CreditCardTxType.payment) {
      _creditCards[idx] = card.copyWith(
        paymentsApplied: card.paymentsApplied + amount,
      );
      if (alsoLogFamilyExpenseOnPayment) {
        _transactions.insert(
          0,
          FamilyTransaction(
            id: const Uuid().v4(),
            isIncome: false,
            category: 'ক্রেডিট কার্ড',
            amount: amount,
            note: '${card.name}${note.trim().isNotEmpty ? " — ${note.trim()}" : ""}',
            date: txDate,
          ),
        );
      }
    }

    notifyListeners();
    await _save();
  }

  /// Calculates FIFO billing cycle (Billed Due vs Next Cycle Unbilled & Due Date).
  CreditCardBillingSummary calculateBillingSummary(
    FamilyCreditCard card, {
    DateTime? referenceDate,
  }) {
    final now = referenceDate ?? DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final stmtDay = card.statementDay.clamp(1, 28);

    final lastStmt = today.day >= stmtDay
        ? DateTime(today.year, today.month, stmtDay)
        : DateTime(today.year, today.month - 1, stmtDay);
    final nextStmt = DateTime(lastStmt.year, lastStmt.month + 1, stmtDay);
    final currentDue = lastStmt.add(const Duration(days: 15));

    final txs = _cardTransactions.where((t) => t.cardId == card.id).toList()
      ..sort((a, b) => b.date.compareTo(a.date));

    double billedCharges = 0;
    double unbilledCharges = 0;
    double totalPayments = 0;

    for (final tx in txs) {
      final d = DateTime(tx.date.year, tx.date.month, tx.date.day);
      if (tx.type == CreditCardTxType.payment) {
        totalPayments += tx.amount;
      } else if (!d.isAfter(lastStmt)) {
        billedCharges += tx.amount;
      } else {
        unbilledCharges += tx.amount;
      }
    }

    final grossCharges = card.openingOutstanding +
        card.purchasesOutstanding +
        card.cashAdvanceOutstanding;
    final trackedCharges = billedCharges + unbilledCharges;
    final rawUnrecorded =
        (grossCharges - trackedCharges) > 0.5 ? (grossCharges - trackedCharges) : 0.0;
    final effectivePayments =
        totalPayments > card.paymentsApplied ? totalPayments : card.paymentsApplied;

    // FIFO settlement: Opening/Unrecorded -> Current Billed -> Next Cycle Unbilled
    final remainingUnrecorded =
        (rawUnrecorded - effectivePayments).clamp(0.0, double.infinity);
    final payAfterUnrecorded =
        (effectivePayments - rawUnrecorded).clamp(0.0, double.infinity);
    final remainingBilledTx =
        (billedCharges - payAfterUnrecorded).clamp(0.0, double.infinity);
    final payAfterBilled =
        (payAfterUnrecorded - billedCharges).clamp(0.0, double.infinity);
    final unbilledAfterPay =
        (unbilledCharges - payAfterBilled).clamp(0.0, double.infinity);

    final daysUntilDue = currentDue.difference(today).inDays;

    return CreditCardBillingSummary(
      lastStatementDate: lastStmt,
      currentDueDate: currentDue,
      nextStatementDate: nextStmt,
      currentBilledDue: remainingUnrecorded + remainingBilledTx,
      nextCycleUnbilled: unbilledAfterPay,
      daysUntilDue: daysUntilDue,
      cardTransactions: txs,
    );
  }

  String generateMonthlySummaryText({bool isEnglish = false}) {
    final buf = StringBuffer();
    if (isEnglish) {
      buf.writeln('💰 Family Finance Summary (Paribarik Khoroch)');
      buf.writeln('Total Income: ৳${totalIncome.toStringAsFixed(0)}');
      buf.writeln('Total Expense: ৳${totalExpense.toStringAsFixed(0)}');
      buf.writeln('Net Balance: ৳${netBalance.toStringAsFixed(0)}');
      buf.writeln('Payable Loans: ৳${totalPayableLoans.toStringAsFixed(0)} | Receivable: ৳${totalReceivableLoans.toStringAsFixed(0)}');
      if (_creditCards.isNotEmpty) {
        buf.writeln('Credit Card Due: ৳${totalCreditCardOutstanding.toStringAsFixed(0)} / Limit ৳${totalCreditCardLimit.toStringAsFixed(0)}');
      }
    } else {
      buf.writeln('💰 পারিবারিক খরচ — মাসিক সারসংক্ষেপ');
      buf.writeln('মোট আয়: ৳${totalIncome.toStringAsFixed(0)}');
      buf.writeln('মোট ব্যয়: ৳${totalExpense.toStringAsFixed(0)}');
      buf.writeln('বর্তমান ব্যালেন্স: ৳${netBalance.toStringAsFixed(0)}');
      buf.writeln('বাকি দেনা: ৳${totalPayableLoans.toStringAsFixed(0)} | পাওনা: ৳${totalReceivableLoans.toStringAsFixed(0)}');
      if (_creditCards.isNotEmpty) {
        buf.writeln('ক্রেডিট কার্ড বকেয়া: ৳${totalCreditCardOutstanding.toStringAsFixed(0)} / লিমিট ৳${totalCreditCardLimit.toStringAsFixed(0)}');
      }
    }
    buf.writeln('\nToLate Bangladesh App');
    return buf.toString();
  }
}
