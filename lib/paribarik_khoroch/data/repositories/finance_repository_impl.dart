import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';
import '../../app/constants/app_constants.dart';
import '../../shared/models/account_model.dart';
import '../../shared/models/credit_card_model.dart';
import '../../shared/models/loan_model.dart';
import '../../shared/models/receivable_model.dart';
import '../../shared/models/family_member_model.dart';
import '../../shared/models/transport_route_model.dart';
import '../../shared/models/office_meal_model.dart';
import '../../shared/models/transaction_model.dart';
import '../../shared/models/app_settings_model.dart';
import '../../shared/models/audit_log_model.dart';
import '../../shared/enums/transaction_type.dart';
import '../../shared/enums/reimbursement_status.dart';
import '../../core/services/cloud_sync_service.dart';
import 'finance_repository.dart';

part 'finance_repository_seeds.dart';
part 'finance_repository_ledger.dart';
class FinanceRepositoryImpl implements FinanceRepository {
  static final FinanceRepositoryImpl sharedInstance = FinanceRepositoryImpl();
  static const String _prefKeyData = 'tolate_finance_master_data_v2';
  final _uuid = const Uuid();

  List<AccountModel> _accounts = [];
  List<CreditCardModel> _creditCards = [];
  List<LoanModel> _loans = [];
  List<ReceivableModel> _receivables = [];
  List<FamilyMemberModel> _familyMembers = [];
  List<TransportRouteModel> _transportRoutes = [];
  List<OfficeMealModel> _mealRecords = [];
  List<TransactionModel> _transactions = [];
  List<AuditLogModel> _auditLogs = [];
  AppSettingsModel _settings = AppSettingsModel();
  bool _hadLocalDataOnBoot = false;

  bool get _hasMeaningfulData =>
      _transactions.isNotEmpty ||
      _receivables.isNotEmpty ||
      _mealRecords.isNotEmpty ||
      _loans.length > 1 ||
      _accounts.any((a) =>
          a.currentBalance != 0 &&
          a.id != 'bkash' &&
          a.id != 'nagad' &&
          a.id != 'rocket');

  @override
  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonStr = prefs.getString(_prefKeyData);
    if (jsonStr != null && jsonStr.isNotEmpty) {
      try {
        final data = jsonDecode(jsonStr) as Map<String, dynamic>;
        _loadFromMap(data);
        _hadLocalDataOnBoot = _hasMeaningfulData;
        final cleanedLegacy = prefs.getBool('legacy_default_seeds_removed_v2') ?? false;
        if (!cleanedLegacy) {
          _cleanupLegacySeeds();
          await prefs.setBool('legacy_default_seeds_removed_v2', true);
          await _persist();
        }
        if (_migrateSharminToSarmin()) {
          await _persist();
        }
        await _ensureUserInitialSeeds(prefs);
        return;
      } catch (_) {
        await prefs.setString('${_prefKeyData}_corrupt_backup', jsonStr);
      }
    }
    _hadLocalDataOnBoot = false;
    _seedInitialDefaults();
    await prefs.setBool('legacy_default_seeds_removed_v2', true);
    await _ensureUserInitialSeeds(prefs);
    await _persist();
  }

  @override
  Future<bool> restoreFromCloudIfFreshInstall() async {
    if (_hadLocalDataOnBoot) {
      if (_hasMeaningfulData) {
        CloudSyncService.instance.pushFullSnapshot(_toMap());
      }
      return false;
    }
    final cloudData = await CloudSyncService.instance.fetchFullSnapshot();
    if (cloudData == null) return false;
    _loadFromMap(cloudData);
    _hadLocalDataOnBoot = true;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefKeyData, jsonEncode(_toMap()));
    return true;
  }


  @override
  List<AccountModel> getAccounts() => List.unmodifiable(_accounts);

  @override
  Future<void> updateAccount(AccountModel account) async {
    final index = _accounts.indexWhere((e) => e.id == account.id);
    if (index != -1) {
      _accounts[index] = account;
    } else {
      _accounts.add(account);
    }
    await _persist();
  }

  @override
  Future<void> setOpeningBalance(String targetId, String targetType, double amount, String performedBy) async {
    if (targetType == 'account') {
      final idx = _accounts.indexWhere((e) => e.id == targetId);
      if (idx != -1) {
        final old = _accounts[idx];
        final diff = amount - old.openingBalance;
        _accounts[idx] = old.copyWith(
          openingBalance: amount,
          currentBalance: old.currentBalance + diff,
        );
      }
    } else if (targetType == 'creditCard') {
      final idx = _creditCards.indexWhere((e) => e.id == targetId);
      if (idx != -1) {
        _creditCards[idx] = _creditCards[idx].copyWith(openingOutstanding: amount);
      }
    } else if (targetType == 'loan') {
      final idx = _loans.indexWhere((e) => e.id == targetId);
      if (idx != -1) {
        _loans[idx] = _loans[idx].copyWith(openingBalance: amount);
      }
    } else if (targetType == 'receivable') {
      final idx = _receivables.indexWhere((e) => e.id == targetId);
      if (idx != -1) {
        _receivables[idx] = _receivables[idx].copyWith(openingBalance: amount);
      }
    }

    final audit = AuditLogModel(
      id: _uuid.v4(),
      timestamp: DateTime.now(),
      action: 'SET_OPENING_BALANCE',
      targetType: targetType,
      targetId: targetId,
      details: 'Opening balance set to $amount',
      performedBy: performedBy,
    );
    _auditLogs.add(audit);
    await _persist();
  }

  @override
  List<CreditCardModel> getCreditCards() => List.unmodifiable(_creditCards);

  @override
  Future<void> addCreditCard(CreditCardModel card) async {
    _creditCards.add(card);
    await _persist();
  }

  @override
  Future<void> updateCreditCard(CreditCardModel card) async {
    final idx = _creditCards.indexWhere((e) => e.id == card.id);
    if (idx != -1) {
      _creditCards[idx] = card;
    } else {
      _creditCards.add(card);
    }
    await _persist();
  }

  @override
  Future<void> deleteCreditCard(String id) async {
    _creditCards.removeWhere((e) => e.id == id);
    await _persist();
  }

  @override
  List<LoanModel> getLoans() => List.unmodifiable(_loans);

  @override
  Future<void> addLoan(LoanModel loan) async {
    _loans.add(loan);
    await _persist();
  }

  @override
  Future<void> updateLoan(LoanModel loan) async {
    final idx = _loans.indexWhere((e) => e.id == loan.id);
    if (idx != -1) {
      _loans[idx] = loan;
      await _persist();
    }
  }

  @override
  Future<void> deleteLoan(String id) async {
    _loans.removeWhere((e) => e.id == id);
    _transactions.removeWhere((t) => t.referenceId == id);
    await _persist();
  }

  @override
  List<ReceivableModel> getReceivables() => List.unmodifiable(_receivables);

  @override
  Future<void> addReceivable(ReceivableModel receivable) async {
    _receivables.add(receivable);
    await _persist();
  }

  @override
  Future<void> updateReceivable(ReceivableModel receivable) async {
    final idx = _receivables.indexWhere((e) => e.id == receivable.id);
    if (idx != -1) {
      _receivables[idx] = receivable;
      await _persist();
    }
  }

  @override
  Future<void> deleteReceivable(String id) async {
    _receivables.removeWhere((e) => e.id == id);
    _transactions.removeWhere((t) => t.referenceId == id);
    await _persist();
  }

  @override
  List<FamilyMemberModel> getFamilyMembers() => List.unmodifiable(_familyMembers);

  @override
  Future<void> addFamilyMember(FamilyMemberModel member) async {
    _familyMembers.add(member);
    await _persist();
  }

  @override
  List<TransportRouteModel> getTransportRoutes() => List.unmodifiable(_transportRoutes);

  @override
  Future<void> addTransportRoute(TransportRouteModel route) async {
    final idx = _transportRoutes.indexWhere((e) => e.id == route.id);
    if (idx != -1) {
      _transportRoutes[idx] = route;
    } else {
      _transportRoutes.add(route);
    }
    await _persist();
  }

  @override
  Future<void> deleteTransportRoute(String id) async {
    _transportRoutes.removeWhere((e) => e.id == id);
    await _persist();
  }

  @override
  List<OfficeMealModel> getOfficeMealRecords() => List.unmodifiable(_mealRecords);

  @override
  Future<void> saveOfficeMealRecord(OfficeMealModel meal) async {
    final idx = _mealRecords.indexWhere((e) => e.monthKey == meal.monthKey);
    if (idx != -1) {
      _mealRecords[idx] = meal;
    } else {
      _mealRecords.add(meal);
    }
    await _persist();
  }

  @override
  List<TransactionModel> getTransactions({String? monthKey, TransactionType? type, String? forWhom}) {
    return _transactions.where((t) {
      if (monthKey != null) {
        if (t.effectiveMonthKey != monthKey) return false;
      }
      if (type != null && t.type != type) return false;
      if (forWhom != null && t.forWhom != forWhom) return false;
      return true;
    }).toList()
      ..sort((a, b) => b.date.compareTo(a.date));
  }

  @override
  Future<void> addTransaction(TransactionModel transaction) async {
    final idx = _transactions.indexWhere((t) => t.id == transaction.id);
    if (idx != -1) {
      _transactions[idx] = transaction;
    } else {
      _transactions.add(transaction);
      if (!transaction.isPending) {
        _applyLedgerEffect(transaction);
      }
    }
    await _persist();
    await CloudSyncService.instance.pushTransaction(transaction);
  }

  @override
  Future<void> confirmPendingTransaction(String transactionId) async {
    final idx = _transactions.indexWhere((e) => e.id == transactionId);
    if (idx != -1 && _transactions[idx].isPending) {
      final confirmed = _transactions[idx].copyWith(
        isPending: false,
        date: DateTime.now(),
      );
      _transactions[idx] = confirmed;
      _applyLedgerEffect(confirmed);
      await _persist();
      await CloudSyncService.instance.pushTransaction(confirmed);
    }
  }

  @override
  Future<void> deleteTransaction(String transactionId) async {
    final idx = _transactions.indexWhere((e) => e.id == transactionId);
    if (idx != -1) {
      final removed = _transactions.removeAt(idx);
      if (!removed.isPending) {
        _revertLedgerEffect(removed);
      }
      await _persist();
      await CloudSyncService.instance.deleteTransaction(transactionId);
    }
  }


  @override
  AppSettingsModel getSettings() => _settings;

  @override
  Future<void> updateSettings(AppSettingsModel settings) async {
    _settings = settings;
    await _persist();
  }

  @override
  Future<void> addCustomOtherValue(String fieldType, String value) async {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return;
    
    switch (fieldType) {
      case 'category':
        if (!_settings.customCategories.contains(trimmed)) {
          _settings = _settings.copyWith(customCategories: [..._settings.customCategories, trimmed]);
        }
        break;
      case 'item':
        if (!_settings.customItems.contains(trimmed)) {
          _settings = _settings.copyWith(customItems: [..._settings.customItems, trimmed]);
        }
        break;
      case 'unit':
        if (!_settings.customUnits.contains(trimmed)) {
          _settings = _settings.copyWith(customUnits: [..._settings.customUnits, trimmed]);
        }
        break;
      case 'paymentSource':
        if (!_settings.customPaymentSources.contains(trimmed)) {
          _settings = _settings.copyWith(customPaymentSources: [..._settings.customPaymentSources, trimmed]);
        }
        break;
      case 'paymentMethod':
        if (!_settings.customPaymentMethods.contains(trimmed)) {
          _settings = _settings.copyWith(customPaymentMethods: [..._settings.customPaymentMethods, trimmed]);
        }
        break;
      case 'incomeSource':
        if (!_settings.customIncomeSources.contains(trimmed)) {
          _settings = _settings.copyWith(customIncomeSources: [..._settings.customIncomeSources, trimmed]);
        }
        break;
    }
    await _persist();
  }

  @override
  List<AuditLogModel> getAuditLogs() => List.unmodifiable(_auditLogs);

  @override
  Future<void> addAuditLog(AuditLogModel log) async {
    _auditLogs.add(log);
    await _persist();
  }

  @override
  Future<String> exportBackupJson() async {
    final map = _toMap();
    final jsonStr = jsonEncode(map);
    _settings = _settings.copyWith(lastBackupDate: DateTime.now().toIso8601String());
    await _persist();
    return jsonStr;
  }

  @override
  Future<void> restoreFromJson(String jsonContent) async {
    final data = jsonDecode(jsonContent) as Map<String, dynamic>;
    _loadFromMap(data);
    await _persist();
  }

  @override
  Future<void> clearAllData() async {
    _loans = [];
    _receivables = [];
    _transactions = [];
    _mealRecords = [];
    _auditLogs = [];
    _accounts = _accounts.map((a) => a.copyWith(openingBalance: 0.0, currentBalance: 0.0)).toList();
    _creditCards = _creditCards.map((c) => c.copyWith(
      openingOutstanding: 0.0,
      purchasesOutstanding: 0.0,
      cashAdvanceOutstanding: 0.0,
      paymentsApplied: 0.0,
    )).toList();
    await _persist();
  }
}

