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

abstract class FinanceRepository {
  Future<void> init();
  Future<bool> restoreFromCloudIfFreshInstall();
  
  List<AccountModel> getAccounts();
  Future<void> updateAccount(AccountModel account);
  Future<void> setOpeningBalance(String targetId, String targetType, double amount, String performedBy);

  List<CreditCardModel> getCreditCards();
  Future<void> addCreditCard(CreditCardModel card);
  Future<void> updateCreditCard(CreditCardModel card);
  Future<void> deleteCreditCard(String id);

  List<LoanModel> getLoans();
  Future<void> addLoan(LoanModel loan);
  Future<void> updateLoan(LoanModel loan);
  Future<void> deleteLoan(String id);

  List<ReceivableModel> getReceivables();
  Future<void> addReceivable(ReceivableModel receivable);
  Future<void> updateReceivable(ReceivableModel receivable);
  Future<void> deleteReceivable(String id);

  List<FamilyMemberModel> getFamilyMembers();
  Future<void> addFamilyMember(FamilyMemberModel member);

  List<TransportRouteModel> getTransportRoutes();
  Future<void> addTransportRoute(TransportRouteModel route);
  Future<void> deleteTransportRoute(String id);

  List<OfficeMealModel> getOfficeMealRecords();
  Future<void> saveOfficeMealRecord(OfficeMealModel meal);

  List<TransactionModel> getTransactions({String? monthKey, TransactionType? type, String? forWhom});
  Future<void> addTransaction(TransactionModel transaction);
  Future<void> confirmPendingTransaction(String transactionId);
  Future<void> deleteTransaction(String transactionId);

  AppSettingsModel getSettings();
  Future<void> updateSettings(AppSettingsModel settings);
  Future<void> addCustomOtherValue(String fieldType, String value);

  List<AuditLogModel> getAuditLogs();
  Future<void> addAuditLog(AuditLogModel log);

  Future<String> exportBackupJson();
  Future<void> restoreFromJson(String jsonContent);
  Future<void> clearAllData();
}
