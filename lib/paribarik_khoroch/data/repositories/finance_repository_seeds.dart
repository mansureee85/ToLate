part of 'finance_repository_impl.dart';

extension _FinanceRepositorySeeds on FinanceRepositoryImpl {
  Future<void> _ensureUserInitialSeeds(SharedPreferences prefs) async {
    if (!kIsWeb && Platform.environment.containsKey('FLUTTER_TEST')) return;
    bool changed = false;
    if (!(prefs.getBool('mfs_wallets_seeded_v1') ?? false)) {
      void ensureWallet(String id, String name, double initialBal) {
        final idx = _accounts.indexWhere((a) => a.id == id || a.name.toLowerCase() == name.toLowerCase());
        if (idx == -1) {
          _accounts.add(AccountModel(id: id, name: name, openingBalance: initialBal, currentBalance: initialBal, isDefault: true));
          changed = true;
        } else if (_accounts[idx].openingBalance == 0 && _accounts[idx].currentBalance == 0 && initialBal > 0) {
          _accounts[idx] = _accounts[idx].copyWith(openingBalance: initialBal, currentBalance: initialBal);
          changed = true;
        }
      }
      ensureWallet('bkash', 'bKash', 24.0);
      ensureWallet('nagad', 'Nagad', 34.0);
      ensureWallet('rocket', 'Rocket', 56.0);
      await prefs.setBool('mfs_wallets_seeded_v1', true);
    }
    if (!(prefs.getBool('brac_real_loan_seeded_v1') ?? false)) {
      final hasBrac = _loans.any((l) => l.id == 'brac_loan' || l.lender.toLowerCase().contains('brac'));
      if (!hasBrac) {
        _loans.add(LoanModel.defaultBracBankLoan);
        changed = true;
      }
      await prefs.setBool('brac_real_loan_seeded_v1', true);
    }
    if (!(prefs.getBool('fix_fuler_chara_840_v1') ?? false)) {
      final txIdx = _transactions.indexWhere(
        (t) =>
            t.type == TransactionType.expense &&
            t.amount == 840.0 &&
            (t.item?.contains('ফুলের চারা') ?? false) &&
            t.paidBy.toLowerCase().contains('pocket'),
      );
      if (txIdx != -1) {
        _transactions[txIdx] = _transactions[txIdx].copyWith(paidBy: 'Prior Payment');
        _adjustAccountBalance('mansur_pocket', 840.0);
        changed = true;
      }
      await prefs.setBool('fix_fuler_chara_840_v1', true);
    }
    if (changed) await _persist();
  }

  void _cleanupLegacySeeds() {
    const legacyLoanIds = {'brac_loan', 'debt_aihan', 'debt_big_sister'};
    const legacyReceivableIds = {'receivable_ae'};
    _loans.removeWhere((l) => legacyLoanIds.contains(l.id));
    _receivables.removeWhere((r) => legacyReceivableIds.contains(r.id));
    _transactions.removeWhere((t) => legacyLoanIds.contains(t.referenceId) || legacyReceivableIds.contains(t.referenceId));
  }

  bool _migrateSharminToSarmin() {
    bool changed = false;
    String fix(String s) => s.replaceAll('Sharmin', 'Sarmin').replaceAll('sharmin', 'sarmin');

    for (int i = 0; i < _accounts.length; i++) {
      final a = _accounts[i];
      if (a.name.contains('Sharmin') || (a.customName?.contains('Sharmin') ?? false)) {
        _accounts[i] = a.copyWith(
          name: fix(a.name),
          customName: a.customName != null ? fix(a.customName!) : null,
        );
        changed = true;
      }
    }
    for (int i = 0; i < _familyMembers.length; i++) {
      final m = _familyMembers[i];
      if (m.name.contains('Sharmin')) {
        _familyMembers[i] = FamilyMemberModel(
          id: m.id,
          name: fix(m.name),
          isDefault: m.isDefault,
          isActive: m.isActive,
        );
        changed = true;
      }
    }
    for (int i = 0; i < _transactions.length; i++) {
      final t = _transactions[i];
      final needsFix = (t.forWhom?.contains('Sharmin') ?? false) ||
          t.paidBy.contains('Sharmin') ||
          t.enteredBy.contains('Sharmin') ||
          (t.receivedTo?.contains('Sharmin') ?? false);
      if (needsFix) {
        _transactions[i] = t.copyWith(
          forWhom: t.forWhom != null ? fix(t.forWhom!) : null,
          paidBy: fix(t.paidBy),
          enteredBy: fix(t.enteredBy),
          receivedTo: t.receivedTo != null ? fix(t.receivedTo!) : null,
        );
        changed = true;
      }
    }
    if (_settings.activeUser.contains('Sharmin')) {
      _settings = _settings.copyWith(activeUser: fix(_settings.activeUser));
      changed = true;
    }
    return changed;
  }

  void _seedInitialDefaults() {
    _accounts = List.from(AccountModel.defaultAccounts);
    _creditCards = List.from(CreditCardModel.defaultCards);
    _loans = [];
    _receivables = [];
    _familyMembers = List.from(FamilyMemberModel.defaultMembers);
    _transportRoutes = List.from(TransportRouteModel.defaultSavedRoutes);
    _mealRecords = [];
    _transactions = [];
    _auditLogs = [];
    _settings = AppSettingsModel();
  }

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    final data = _toMap();
    await prefs.setString(FinanceRepositoryImpl._prefKeyData, jsonEncode(data));
    if (_hasMeaningfulData && !AppConstants.isSarminLockedBuild) {
      CloudSyncService.instance.pushFullSnapshot(data);
    }
  }

  Map<String, dynamic> _toMap() => {
    'accounts': _accounts.map((e) => e.toMap()).toList(),
    'creditCards': _creditCards.map((e) => e.toMap()).toList(),
    'loans': _loans.map((e) => e.toMap()).toList(),
    'receivables': _receivables.map((e) => e.toMap()).toList(),
    'familyMembers': _familyMembers.map((e) => e.toMap()).toList(),
    'transportRoutes': _transportRoutes.map((e) => e.toMap()).toList(),
    'mealRecords': _mealRecords.map((e) => e.toMap()).toList(),
    'transactions': _transactions.map((e) => e.toMap()).toList(),
    'auditLogs': _auditLogs.map((e) => e.toMap()).toList(),
    'settings': _settings.toMap(),
  };

  void _loadFromMap(Map<String, dynamic> data) {
    if (data['accounts'] is List) {
      try {
        _accounts = (data['accounts'] as List).map((e) => AccountModel.fromMap(e)).toList();
      } catch (_) {}
    }
    if (data['creditCards'] is List) {
      try {
        _creditCards = (data['creditCards'] as List).map((e) => CreditCardModel.fromMap(e)).toList();
        for (int i = 0; i < _creditCards.length; i++) {
          final c = _creditCards[i];
          if (c.id == 'meghna_card' && c.statementDay == 15) {
            _creditCards[i] = c.copyWith(statementDay: 21, dueDay: 6);
          } else if (c.id == 'brac_card' && c.statementDay == 15) {
            _creditCards[i] = c.copyWith(statementDay: 22, dueDay: 7);
          }
        }
      } catch (_) {}
    }
    if (data['loans'] is List) {
      try {
        _loans = (data['loans'] as List).map((e) => LoanModel.fromMap(e)).toList();
        for (int i = 0; i < _loans.length; i++) {
          final l = _loans[i];
          if (l.id == 'brac_loan' && l.totalInstallments == 0 && l.originalAmount == 500000.0 && l.monthlyInstallment == 21000.0) {
            _loans[i] = LoanModel.defaultBracBankLoan.copyWith(paidAmount: l.paidAmount);
          }
        }
      } catch (_) {}
    }
    if (data['receivables'] is List) {
      try {
        _receivables = (data['receivables'] as List).map((e) => ReceivableModel.fromMap(e)).toList();
      } catch (_) {}
    }
    if (data['familyMembers'] is List) {
      try {
        _familyMembers = (data['familyMembers'] as List).map((e) => FamilyMemberModel.fromMap(e)).toList();
      } catch (_) {}
    }
    if (data['transportRoutes'] is List) {
      try {
        _transportRoutes = (data['transportRoutes'] as List).map((e) => TransportRouteModel.fromMap(e)).toList();
      } catch (_) {}
    }
    if (data['mealRecords'] is List) {
      try {
        _mealRecords = (data['mealRecords'] as List).map((e) => OfficeMealModel.fromMap(e)).toList();
      } catch (_) {}
    }
    if (data['transactions'] is List) {
      try {
        _transactions = (data['transactions'] as List).map((e) => TransactionModel.fromMap(e)).toList();
      } catch (_) {}
    }
    if (data['auditLogs'] is List) {
      try {
        _auditLogs = (data['auditLogs'] as List).map((e) => AuditLogModel.fromMap(e)).toList();
      } catch (_) {}
    }
    if (data['settings'] is Map) {
      try {
        _settings = AppSettingsModel.fromMap(Map<String, dynamic>.from(data['settings']));
      } catch (_) {}
    }
  }
}
