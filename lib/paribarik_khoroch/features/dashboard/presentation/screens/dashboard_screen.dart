import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../core/constants/brand_colors.dart';
import '../../../../core/constants/brand_constants.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../shared/controllers/finance_provider.dart';
import '../../../../app/routes/app_routes.dart';
import '../widgets/primary_financial_cards.dart';
import '../widgets/quick_summary_grid.dart';
import '../widgets/pending_approvals_banner.dart';
import '../widgets/credit_card_due_alert_banner.dart';
import '../widgets/internet_bill_alert_banner.dart';
import '../widgets/school_fee_alert_banner.dart';
import '../widgets/budget_alert_banner.dart';
import '../widgets/monthly_bills_checklist_card.dart';
import '../../../permissions/presentation/widgets/office_access_guard.dart';
import '../../../budget/presentation/widgets/budget_guard_card.dart';
import '../../../charity/presentation/widgets/charity_summary_card.dart';
import '../../../events/presentation/widgets/events_summary_card.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final finance = context.watch<FinanceProvider>();
    final pendingTx = finance.getPendingTransactions();
    final hasOfficeAccess = OfficeAccessGuard.hasOfficeAccess(context);

    final activeLoans = finance.loans.where((l) => l.isActive && l.remainingAmount > 0).toList();
    final bankLoanTotal = activeLoans
        .where((l) => l.loanType.toLowerCase().contains('bank'))
        .fold(0.0, (s, l) => s + l.remainingAmount);
    final personalDebtTotal = activeLoans
        .where((l) => !l.loanType.toLowerCase().contains('bank'))
        .fold(0.0, (s, l) => s + l.remainingAmount);
    final receivableTotal = hasOfficeAccess
        ? finance.totalMoneyOthersOweMe
        : finance.totalMoneyOthersOweMe - finance.pendingOfficeReimbursement;

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        centerTitle: false,
        title: const Text(
          BrandConstants.appName,
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        backgroundColor: BrandColors.primary,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.mic, color: Colors.white),
            onPressed: () => Navigator.pushNamed(context, AppRoutes.voiceEntry),
            tooltip: 'Voice Entry (ভয়েস ইনপুট)',
          ),
          IconButton(
            icon: const Icon(Icons.notifications_none, color: Colors.white),
            onPressed: () => Navigator.pushNamed(context, AppRoutes.notificationsSettings),
            tooltip: 'Notifications',
          ),
          IconButton(
            icon: const Icon(Icons.person_outline, color: Colors.white),
            onPressed: () => Navigator.pushNamed(context, AppRoutes.settings),
            tooltip: 'Profile & Settings',
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => finance.init(),
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Month Selector Bar
              Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: BrandColors.divider),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.chevron_left, color: BrandColors.primary),
                      onPressed: finance.previousMonth,
                      tooltip: 'Previous month',
                    ),
                    Row(
                      children: [
                        const Icon(Icons.calendar_month, size: 18, color: BrandColors.primary),
                        const SizedBox(width: 8),
                        Text(
                          DateFormatter.formatMonthYear(finance.selectedDate).toUpperCase(),
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: BrandColors.textPrimary),
                        ),
                      ],
                    ),
                    IconButton(
                      icon: const Icon(Icons.chevron_right, color: BrandColors.primary),
                      onPressed: finance.nextMonth,
                      tooltip: 'Next month',
                    ),
                  ],
                ),
              ),
              PendingApprovalsBanner(
                pendingTransactions: pendingTx,
                onConfirm: (id) => finance.confirmPendingTransaction(id),
                onReject: (id) => finance.deleteTransaction(id),
              ),
              CreditCardDueAlertBanner(finance: finance),
              SchoolFeeAlertBanner(finance: finance),
              InternetBillAlertBanner(finance: finance),
              BudgetAlertBanner(finance: finance),
              PrimaryFinancialCards(
                income: finance.thisMonthIncome,
                prevIncome: finance.previousMonthIncome,
                balance: finance.totalMoneyIHave,
                expense: hasOfficeAccess ? finance.thisMonthExpense : finance.thisMonthRegularExpense,
                prevExpense: hasOfficeAccess ? finance.previousMonthExpense : finance.previousMonthRegularExpense,
              ),
              const SizedBox(height: 12),
              QuickSummaryGrid(
                officeExpense: finance.thisMonthOfficeExpense,
                creditCardDue: finance.totalCreditCardDue,
                loanOutstanding: finance.totalLoanOutstanding,
                pendingReimbursement: hasOfficeAccess ? finance.pendingOfficeReimbursement : 0,
                bankLoan: bankLoanTotal,
                personalDebt: personalDebtTotal,
                receivableTotal: receivableTotal,
              ),
              MonthlyBillsChecklistCard(finance: finance),
              CharitySummaryCard(allTransactions: finance.getAllTransactions()),
              EventsSummaryCard(allTransactions: finance.getAllTransactions()),
              const SizedBox(height: 14),
              BudgetGuardCard(
                report: finance.budgetHealthReport,
                onSetupBudget: () => Navigator.pushNamed(context, AppRoutes.budgetSetup),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}

