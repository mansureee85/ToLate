import 'package:flutter/material.dart';
import '../../core/guards/office_guard.dart';
import '../../core/guards/admin_guard.dart';
import '../../features/splash/presentation/screens/splash_screen.dart';
import '../../features/onboarding/presentation/screens/onboarding_screen.dart';
import '../../features/admin/presentation/screens/admin_panel_home_screen.dart';
import '../../features/navigation/presentation/main_navigation_shell.dart';
import '../../features/income/presentation/screens/income_screen.dart';
import '../../features/income/presentation/screens/add_income_screen.dart';
import '../../features/expense/presentation/screens/expense_entry_screen.dart';
import '../../features/expense/presentation/screens/expense_overview_screen.dart';
import '../../features/settings/presentation/screens/about_screen.dart';
import '../../features/balance/presentation/screens/balance_screen.dart';
import '../../features/balance/presentation/screens/transfer_screen.dart';
import '../../features/balance/presentation/screens/withdrawal_screen.dart';
import '../../features/office/presentation/screens/office_expense_screen.dart';
import '../../features/office/presentation/screens/office_home_screen.dart';
import '../../features/office/presentation/screens/add_office_expense_screen.dart';
import '../../features/office/presentation/screens/office_reimbursement_screen.dart';
import '../../features/transport/presentation/screens/transport_screen.dart';
import '../../features/transport/presentation/screens/add_transport_screen.dart';
import '../../features/meal/presentation/screens/meal_screen.dart';
import '../../features/meal/presentation/screens/add_meal_record_screen.dart';
import '../../features/credit_card/presentation/screens/credit_cards_screen.dart';
import '../../features/loans/presentation/screens/loans_and_debts_screen.dart';
import '../../features/loans/presentation/screens/add_loan_screen.dart';
import '../../features/reports/presentation/screens/reports_screen.dart';
import '../../features/reports/presentation/screens/expense_comparison_screen.dart';
import '../../features/reports/presentation/screens/person_comparison_screen.dart';
import '../../features/reports/presentation/screens/source_analysis_screen.dart';
import '../../features/charts/presentation/screens/charts_screen.dart';
import '../../features/ai/receipt/screens/receipt_scan_screen.dart';
import '../../features/ai/statements/screens/statement_upload_screen.dart';
import '../../features/ai/smart_entry/screens/voice_entry_sheet.dart';
import '../../features/settings/presentation/screens/settings_screen.dart';
import '../../features/settings/presentation/screens/manage_family_screen.dart';
import '../../features/settings/presentation/screens/opening_balance_screen.dart';
import '../../features/settings/presentation/screens/backup_restore_screen.dart';
import '../../features/settings/presentation/screens/notifications_settings_screen.dart';
import '../../features/settings/presentation/screens/manage_custom_others_screen.dart';
import '../../features/search/presentation/screens/search_filter_screen.dart';
import '../../features/budget/presentation/screens/monthly_budget_setup_screen.dart';
import '../../features/profile/presentation/screens/family_profiles_screen.dart';

class AppRoutes {
  static const String home = '/';
  static const String income = '/income';
  static const String addIncome = '/income/add';
  static const String expense = '/expense';
  static const String addExpense = '/expense/add';
  static const String balance = '/balance';
  static const String transfer = '/balance/transfer';
  static const String withdrawal = '/balance/withdrawal';
  static const String officeExpense = '/office';
  static const String officeHome = '/office/home';
  static const String addOfficeExpense = '/office/add';
  static const String officeReimbursement = '/office/reimbursement';
  static const String transport = '/transport';
  static const String addTransport = '/transport/add';
  static const String meal = '/meal';
  static const String addMeal = '/meal/add';
  static const String creditCards = '/credit_cards';
  static const String loansAndDebts = '/loans';
  static const String addLoan = '/loans/add';
  static const String reports = '/reports';
  static const String expenseComparison = '/reports/comparison';
  static const String personComparison = '/reports/person_comparison';
  static const String sourceAnalysis = '/reports/source_analysis';
  static const String charts = '/charts';
  static const String scanReceipt = '/ai/scan_receipt';
  static const String statementUpload = '/ai/statement_upload';
  static const String voiceEntry = '/ai/voice_entry';
  static const String settings = '/settings';
  static const String manageFamily = '/settings/family';
  static const String openingBalance = '/settings/opening_balance';
  static const String backupRestore = '/settings/backup_restore';
  static const String notificationsSettings = '/settings/notifications';
  static const String customOthers = '/settings/custom_others';
  static const String search = '/search';
  static const String budgetSetup = '/budget/setup';
  static const String familyProfiles = '/profiles';

  static const String splash = '/splash';
  static const String onboarding = '/onboarding';
  static const String about = '/settings/about';
  static const String admin = '/admin';

  static Map<String, WidgetBuilder> get routes => {
    splash: (_) => const SplashScreen(),
    onboarding: (_) => const OnboardingScreen(),
    home: (_) => const MainNavigationShell(),
    about: (_) => const AboutScreen(),
    admin: (_) => const AdminGuard(child: AdminPanelHomeScreen()),
    income: (_) => const IncomeScreen(),
    addIncome: (_) => const AddIncomeScreen(),
    expense: (_) => const ExpenseOverviewScreen(),
    addExpense: (_) => const ExpenseEntryScreen(),
    balance: (_) => const BalanceScreen(),
    transfer: (_) => const TransferScreen(),
    withdrawal: (_) => const WithdrawalScreen(),
    officeExpense: (_) => const OfficeGuard(child: OfficeExpenseScreen()),
    officeHome: (_) => const OfficeGuard(child: OfficeHomeScreen()),
    addOfficeExpense: (_) => const OfficeGuard(child: AddOfficeExpenseScreen()),
    officeReimbursement: (_) => const OfficeGuard(child: OfficeReimbursementScreen()),
    transport: (_) => const TransportScreen(),
    addTransport: (_) => const AddTransportScreen(),
    meal: (_) => const MealScreen(),
    addMeal: (_) => const AddMealRecordScreen(),
    creditCards: (_) => const CreditCardsScreen(),
    loansAndDebts: (_) => const LoansAndDebtsScreen(),
    addLoan: (_) => const AddLoanScreen(),
    reports: (_) => const ReportsScreen(),
    expenseComparison: (_) => const ExpenseComparisonScreen(),
    personComparison: (_) => const PersonComparisonScreen(),
    sourceAnalysis: (_) => const SourceAnalysisScreen(),
    charts: (_) => const ChartsScreen(),
    scanReceipt: (_) => const ReceiptScanScreen(),
    statementUpload: (_) => const StatementUploadScreen(),
    voiceEntry: (_) => const VoiceEntrySheet(),
    settings: (_) => const SettingsScreen(),
    manageFamily: (_) => const ManageFamilyScreen(),
    openingBalance: (_) => const OpeningBalanceScreen(),
    backupRestore: (_) => const BackupRestoreScreen(),
    notificationsSettings: (_) => const NotificationsSettingsScreen(),
    customOthers: (_) => const ManageCustomOthersScreen(),
    search: (_) => const SearchFilterScreen(),
    budgetSetup: (_) => const MonthlyBudgetSetupScreen(),
    familyProfiles: (_) => const AdminGuard(child: FamilyProfilesScreen()),
  };
}

