import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import '../../app/constants/app_constants.dart';
import '../../data/repositories/finance_repository.dart';
import '../../core/utils/date_formatter.dart';
import '../../features/budget/data/budget_repository.dart';
import '../../features/budget/domain/budget_calculator.dart';
import '../../features/budget/domain/models/budget_health_report.dart';
import '../../features/budget/domain/models/monthly_budget_model.dart';
import '../models/account_model.dart';
import '../models/credit_card_model.dart';
import '../models/loan_model.dart';
import '../models/receivable_model.dart';
import '../models/family_member_model.dart';
import '../models/transport_route_model.dart';
import '../models/office_meal_model.dart';
import '../models/transaction_model.dart';
import '../models/app_settings_model.dart';
import '../models/audit_log_model.dart';
import '../enums/transaction_type.dart';
import '../enums/reimbursement_status.dart';

import '../../core/services/cloud_sync_service.dart';
import '../../features/ai/voice/voice_school_fee_parser.dart';
import '../../core/notifications/notification_service.dart';
import '../../core/notifications/internet_bill_alarm_scheduler.dart';
import '../../core/notifications/school_fee_alarm_scheduler.dart';

part 'finance_provider_aggregates.dart';
part 'finance_provider_alarms.dart';
class FinanceProvider extends ChangeNotifier {
  final FinanceRepository _repository;
  final _uuid = const Uuid();

  DateTime _selectedDate = DateTime.now();
  bool _isLoading = false;
  MonthlyBudgetModel _currentBudget = MonthlyBudgetModel(monthKey: '');

  FinanceProvider(this._repository);

  bool get isLoading => _isLoading;
  DateTime get selectedDate => _selectedDate;
  String get currentMonthKey => DateFormatter.getMonthKey(_selectedDate);

  void setSelectedDate(DateTime date) {
    _selectedDate = date;
    loadBudget();
    notifyListeners();
  }

  void previousMonth() {
    _selectedDate = DateTime(_selectedDate.year, _selectedDate.month - 1, 1);
    loadBudget();
    notifyListeners();
  }

  void nextMonth() {
    _selectedDate = DateTime(_selectedDate.year, _selectedDate.month + 1, 1);
    loadBudget();
    notifyListeners();
  }

  Future<void> init() async {
    _isLoading = true;
    notifyListeners();
    await _repository.init();
    await CloudSyncService.instance.init();
    if (AppConstants.isSarminLockedBuild) {
      if (_repository.getSettings().activeUser != AppConstants.userSarmin) {
        await _repository.updateSettings(
          _repository.getSettings().copyWith(activeUser: AppConstants.userSarmin),
        );
      }
    } else {
      await _repository.restoreFromCloudIfFreshInstall();
    }
    await CloudSyncService.instance.syncLocalTransactionsToCloud(_repository.getTransactions());
    CloudSyncService.instance.listenToCloudChanges(
      onTransactionsUpdated: (cloudTransactions) async {
        bool addedSchoolFee = false;
        for (final t in cloudTransactions) {
          final existing = _repository.getTransactions();
          if (!existing.any((e) => e.id == t.id)) {
            await _repository.addTransaction(t);
            if (SchoolFeeAlarmScheduler.isSchoolFeeTransaction(t)) {
              addedSchoolFee = true;
            }
          }
        }
        if (addedSchoolFee) {
          await syncSchoolFeeAlarms();
        }
        notifyListeners();
      },
    );
    _checkScheduledRecurringLoanDeductions();
    await syncCreditCardAlarms();
    await syncLoanAlarms();
    await syncSchoolFeeAlarms();
    await syncInternetBillAlarms();
    await loadBudget();
    _isLoading = false;
    notifyListeners();
  }

  // Lists
  List<AccountModel> get accounts => _repository.getAccounts();
  List<CreditCardModel> get creditCards => _repository.getCreditCards();

  static const Set<String> _optionalWalletIds = {'bkash', 'nagad', 'rocket'};

  /// Payment options for expense/payment dropdowns:
  /// - Always includes My Pocket and core bank/cash/custom accounts.
  /// - Includes bKash, Nagad, Rocket ONLY when the user has entered an amount
  ///   (openingBalance != 0 or currentBalance != 0) or recorded a transaction with them.
  /// - Includes Credit Cards ONLY when the user has actually added them in [creditCards].
  List<String> getActivePaymentOptions({
    bool includeCards = true,
    bool includeOther = false,
  }) {
    final allTx = _repository.getTransactions();
    final usedNames = <String>{};
    for (final tx in allTx) {
      if (tx.paidBy.trim().isNotEmpty) {
        usedNames.add(tx.paidBy.trim().toLowerCase());
      }
      if ((tx.receivedTo ?? '').trim().isNotEmpty) {
        usedNames.add(tx.receivedTo!.trim().toLowerCase());
      }
    }

    final result = <String>{AppConstants.accountMansurPocket};
    for (final a in accounts) {
      final isOptionalWallet = _optionalWalletIds.contains(a.id.toLowerCase());
      if (isOptionalWallet) {
        final hasBalance = a.openingBalance != 0 || a.currentBalance != 0;
        final hasTx = usedNames.contains(a.name.toLowerCase());
        if (!hasBalance && !hasTx) continue;
      }
      result.add(a.name);
    }

    if (includeCards) {
      for (final c in creditCards) {
        result.add(c.name);
      }
    }

    if (includeOther) {
      result.add('Other');
    }

    return result.toList();
  }
  List<LoanModel> get loans => _repository.getLoans();
  List<ReceivableModel> get receivables => _repository.getReceivables();
  List<FamilyMemberModel> get familyMembers => _repository.getFamilyMembers();
  List<TransportRouteModel> get transportRoutes => _repository.getTransportRoutes();
  List<OfficeMealModel> get mealRecords => _repository.getOfficeMealRecords();
  List<AuditLogModel> get auditLogs => _repository.getAuditLogs();
  AppSettingsModel get settings => _repository.getSettings();

  List<TransactionModel> getTransactions({String? monthKey, TransactionType? type, String? forWhom}) {
    return _repository.getTransactions(
      monthKey: monthKey ?? currentMonthKey,
      type: type,
      forWhom: forWhom,
    );
  }

  List<TransactionModel> getAllTransactions() {
    return _repository.getTransactions();
  }

  List<TransactionModel> getPendingTransactions() {
    return getAllTransactions().where((t) => t.isPending).toList();
  }

  // Dashboard Aggregates for current month
  void _notify() => notifyListeners();

  // Actions
  Future<void> _ensureFamilyMemberExists(String? rawForWhom) async {
    final name = (rawForWhom ?? '').trim();
    if (name.isEmpty) return;
    const reserved = {'family', 'office', 'other', 'personal', 'পরিবার', 'অফিস', 'অন্যান্য'};
    if (reserved.contains(name.toLowerCase())) return;
    final exists = _repository
        .getFamilyMembers()
        .any((m) => m.name.trim().toLowerCase() == name.toLowerCase());
    if (!exists) {
      final id = 'member_${DateTime.now().millisecondsSinceEpoch}_${name.hashCode.abs()}';
      await _repository.addFamilyMember(
        FamilyMemberModel(id: id, name: name, isDefault: false, isActive: true),
      );
    }
  }

  Future<void> addTransaction(TransactionModel transaction) async {
    await _ensureFamilyMemberExists(transaction.forWhom);
    await _repository.addTransaction(transaction);
    if (SchoolFeeAlarmScheduler.isSchoolFeeTransaction(transaction)) {
      await syncSchoolFeeAlarms();
    }
    if (InternetBillAlarmScheduler.isInternetBillTransaction(transaction)) {
      await syncInternetBillAlarms();
    }
    if (transaction.type == TransactionType.creditCardPurchase ||
        transaction.type == TransactionType.creditCardCashAdvance ||
        transaction.type == TransactionType.creditCardPayment) {
      await syncCreditCardAlarms();
    }
    if (transaction.type == TransactionType.loanRepayment) {
      await syncLoanAlarms();
    }
    notifyListeners();
  }

  Future<void> confirmPendingTransaction(String id) async {
    await _repository.confirmPendingTransaction(id);
    await syncLoanAlarms();
    notifyListeners();
  }

  Future<void> deleteTransaction(String id) async {
    await _repository.deleteTransaction(id);
    notifyListeners();
  }

  Future<void> updateTransaction(TransactionModel updated) async {
    await _repository.deleteTransaction(updated.id);
    await _repository.addTransaction(updated);
    notifyListeners();
  }

  Future<void> setOpeningBalance({
    required String targetId,
    required String targetType,
    required double amount,
    required String performedBy,
  }) async {
    await _repository.setOpeningBalance(targetId, targetType, amount, performedBy);
    notifyListeners();
  }

  Future<void> addCreditCard(CreditCardModel card) async {
    await _repository.addCreditCard(card);
    await syncCreditCardAlarms();
    notifyListeners();
  }

  Future<void> updateCreditCard(CreditCardModel card) async {
    await _repository.updateCreditCard(card);
    await syncCreditCardAlarms();
    notifyListeners();
  }

  Future<void> deleteCreditCard(String id) async {
    await _repository.deleteCreditCard(id);
    await syncCreditCardAlarms();
    notifyListeners();
  }

  /// Ensures at least one credit card exists with the given name (used by Voice/Loan/Quick flows).
  Future<CreditCardModel> ensureCreditCardByName(String rawName) async {
    final name = rawName.trim().isEmpty ? 'My Credit Card' : rawName.trim();
    final existing = creditCards.where(
      (c) => c.name.toLowerCase() == name.toLowerCase() || c.name.toLowerCase().contains(name.toLowerCase()),
    );
    if (existing.isNotEmpty) return existing.first;
    final newCard = CreditCardModel(
      id: 'card_${DateTime.now().millisecondsSinceEpoch}_${name.hashCode.abs()}',
      name: name,
      creditLimit: 100000.0,
      statementDay: 15,
      dueDay: 30,
    );
    await addCreditCard(newCard);
    return newCard;
  }

  Future<void> addLoan(LoanModel loan) async {
    await _repository.addLoan(loan);
    await syncLoanAlarms();
    notifyListeners();
  }

  Future<void> updateLoan(LoanModel loan) async {
    await _repository.updateLoan(loan);
    await syncLoanAlarms();
    notifyListeners();
  }

  Future<void> deleteLoan(String id) async {
    await _repository.deleteLoan(id);
    await syncLoanAlarms();
    notifyListeners();
  }

  Future<void> addReceivable(ReceivableModel receivable) async {
    await _repository.addReceivable(receivable);
    notifyListeners();
  }

  Future<void> updateReceivable(ReceivableModel receivable) async {
    await _repository.updateReceivable(receivable);
    notifyListeners();
  }

  Future<void> deleteReceivable(String id) async {
    await _repository.deleteReceivable(id);
    notifyListeners();
  }

  Future<void> addFamilyMember(FamilyMemberModel member) async {
    await _repository.addFamilyMember(member);
    notifyListeners();
  }

  Future<void> addTransportRoute(TransportRouteModel route) async {
    await _repository.addTransportRoute(route);
    notifyListeners();
  }

  Future<void> deleteTransportRoute(String id) async {
    await _repository.deleteTransportRoute(id);
    notifyListeners();
  }

  Future<void> saveOfficeMealRecord(OfficeMealModel meal) async {
    await _repository.saveOfficeMealRecord(meal);
    notifyListeners();
  }

  Future<void> updateSettings(AppSettingsModel newSettings) async {
    await _repository.updateSettings(newSettings);
    await syncCreditCardAlarms();
    await syncLoanAlarms();
    await syncSchoolFeeAlarms();
    await syncInternetBillAlarms();
    notifyListeners();
  }

}
