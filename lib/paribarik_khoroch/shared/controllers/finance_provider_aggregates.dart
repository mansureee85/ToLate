part of 'finance_provider.dart';

extension FinanceProviderAggregates on FinanceProvider {
  double get thisMonthIncome {
    return getTransactions(type: TransactionType.income)
        .fold(0.0, (sum, t) => sum + t.amount);
  }

  double get previousMonthIncome {
    final prevMonth = DateTime(_selectedDate.year, _selectedDate.month - 1, 1);
    final key = DateFormatter.getMonthKey(prevMonth);
    return getTransactions(monthKey: key, type: TransactionType.income)
        .fold(0.0, (sum, t) => sum + t.amount);
  }

  double get thisMonthExpense {
    return getTransactions()
        .where((t) => t.type == TransactionType.expense || t.type == TransactionType.creditCardPurchase)
        .fold(0.0, (sum, t) => sum + t.amount);
  }

  double get previousMonthExpense {
    final prevMonth = DateTime(_selectedDate.year, _selectedDate.month - 1, 1);
    final key = DateFormatter.getMonthKey(prevMonth);
    return getTransactions(monthKey: key)
        .where((t) => t.type == TransactionType.expense || t.type == TransactionType.creditCardPurchase)
        .fold(0.0, (sum, t) => sum + t.amount);
  }

  double get previousMonthRegularExpense {
    final prevMonth = DateTime(_selectedDate.year, _selectedDate.month - 1, 1);
    final key = DateFormatter.getMonthKey(prevMonth);
    return getTransactions(monthKey: key)
        .where((t) => (t.type == TransactionType.expense || t.type == TransactionType.creditCardPurchase) && !t.isOffice)
        .fold(0.0, (sum, t) => sum + t.amount);
  }

  // Money I Have (Total Wallet/Account Balances)
  double get totalMoneyIHave {
    return accounts.fold(0.0, (sum, a) => sum + a.currentBalance);
  }

  // Money Others Owe Me
  double get totalMoneyOthersOweMe {
    final rec = receivables.where((r) => r.isActive).fold(0.0, (sum, r) => sum + r.remainingAmount);
    final reimb = pendingOfficeReimbursement;
    return rec + reimb;
  }

  // Money I Owe (Loans + Debts + Credit Card Due)
  double get totalMoneyIOwe {
    final loanTotal = loans.where((l) => l.isActive).fold(0.0, (sum, l) => sum + l.remainingAmount);
    final cardTotal = creditCards.fold(0.0, (sum, c) => sum + c.totalOutstanding);
    return loanTotal + cardTotal;
  }

  // Net Financial Position
  double get netFinancialPosition {
    return (totalMoneyIHave + totalMoneyOthersOweMe) - totalMoneyIOwe;
  }

  // This Month summary numbers (Section 34)
  double get thisMonthLoanPayment {
    return getTransactions(type: TransactionType.loanRepayment)
        .fold(0.0, (sum, t) => sum + t.amount);
  }

  double get thisMonthCardPayment {
    return getTransactions(type: TransactionType.creditCardPayment)
        .fold(0.0, (sum, t) => sum + t.amount);
  }

  double get thisMonthReimbursementReceived {
    return getTransactions(type: TransactionType.reimbursement)
        .fold(0.0, (sum, t) => sum + t.amount);
  }

  // Quick summaries & Office breakdown
  double get thisMonthRegularExpense {
    final key = DateFormatter.getMonthKey(_selectedDate);
    return getTransactions(monthKey: key)
        .where((t) => (t.type == TransactionType.expense || t.type == TransactionType.creditCardPurchase) && !t.isOffice)
        .fold(0.0, (sum, t) => sum + t.amount);
  }

  /// Big Bazar / Mega Bazar at start of month (exempt from regular daily budget alarms)
  double get thisMonthMegaBazarExpense {
    final key = DateFormatter.getMonthKey(_selectedDate);
    return getTransactions(monthKey: key)
        .where((t) =>
            (t.type == TransactionType.expense || t.type == TransactionType.creditCardPurchase) &&
            !t.isOffice &&
            t.isMonthlyMegaBazar)
        .fold(0.0, (sum, t) => sum + t.amount);
  }

  /// Pure Variable Daily Expense (excluding Mega Bazar and Office)
  double get thisMonthDailyVariableExpense {
    final key = DateFormatter.getMonthKey(_selectedDate);
    return getTransactions(monthKey: key)
        .where((t) =>
            (t.type == TransactionType.expense || t.type == TransactionType.creditCardPurchase) &&
            !t.isOffice &&
            !t.isMonthlyMegaBazar)
        .fold(0.0, (sum, t) => sum + t.amount);
  }

  MonthlyBudgetModel get currentBudget => _currentBudget;

  BudgetHealthReport get budgetHealthReport {
    return BudgetCalculator.calculate(
      budget: _currentBudget,
      regularSpent: thisMonthDailyVariableExpense,
      megaBazarSpent: thisMonthMegaBazarExpense,
      currentDate: _selectedDate,
    );
  }

  Future<void> loadBudget() async {
    _currentBudget = await BudgetRepository.instance.getBudgetForMonth(currentMonthKey);
    _notify();
  }

  Future<void> updateBudget(MonthlyBudgetModel budget) async {
    _currentBudget = budget;
    await BudgetRepository.instance.saveBudget(budget);
    _notify();
  }

  double get thisMonthOfficeExpense {
    final key = DateFormatter.getMonthKey(_selectedDate);
    return getTransactions(monthKey: key)
        .where((t) => (t.type == TransactionType.expense || t.type == TransactionType.creditCardPurchase) && t.isOffice)
        .fold(0.0, (sum, t) => sum + t.amount);
  }

  double get thisMonthOfficeReimbursableExpense {
    final key = DateFormatter.getMonthKey(_selectedDate);
    return getTransactions(monthKey: key)
        .where((t) => (t.type == TransactionType.expense || t.type == TransactionType.creditCardPurchase) && t.isOffice && t.isReimbursable)
        .fold(0.0, (sum, t) => sum + t.amount);
  }

  double get thisMonthOfficeMealExpense {
    final key = DateFormatter.getMonthKey(_selectedDate);
    return getTransactions(monthKey: key)
        .where((t) => (t.type == TransactionType.expense || t.type == TransactionType.creditCardPurchase) &&
                      t.isOffice &&
                      (t.subcategory == 'Office Meal Payment' ||
                       t.subcategory == 'Office Meal Bazar' ||
                       t.category == 'Office Meal' ||
                       t.subcategory == 'Meal Bazar' ||
                       (t.item?.toLowerCase().contains('meal') ?? false)))
        .fold(0.0, (sum, t) => sum + t.amount);
  }

  double get thisMonthOfficePersonalExpense {
    final key = DateFormatter.getMonthKey(_selectedDate);
    return getTransactions(monthKey: key)
        .where((t) => (t.type == TransactionType.expense || t.type == TransactionType.creditCardPurchase) &&
                      t.isOffice &&
                      !t.isReimbursable &&
                      t.subcategory != 'Office Meal Payment' &&
                      t.subcategory != 'Office Meal Bazar' &&
                      t.category != 'Office Meal' &&
                      t.subcategory != 'Meal Bazar' &&
                      !(t.item?.toLowerCase().contains('meal') ?? false))
        .fold(0.0, (sum, t) => sum + t.amount);
  }

  double get pendingOfficeReimbursement {
    return getAllTransactions()
        .where((t) => t.isReimbursable && t.reimbursementStatus != ReimbursementStatus.settled)
        .fold(0.0, (sum, t) => sum + t.pendingReimbursementAmount);
  }

  double get totalCreditCardDue {
    return creditCards.fold(0.0, (sum, c) => sum + c.totalOutstanding);
  }

  double get totalLoanOutstanding {
    return loans.where((l) => l.isActive).fold(0.0, (sum, l) => sum + l.remainingAmount);
  }

}
