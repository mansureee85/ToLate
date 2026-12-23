enum OfficeExpenseType {
  reimbursable,
  meal,
  personal;

  String get displayName {
    switch (this) {
      case OfficeExpenseType.reimbursable:
        return 'Reimbursable Office Expense';
      case OfficeExpenseType.meal:
        return 'Office Meal';
      case OfficeExpenseType.personal:
        return 'Office-related Personal';
    }
  }

  String get subtitle {
    switch (this) {
      case OfficeExpenseType.reimbursable:
        return 'Paid from pocket, office will reimburse later';
      case OfficeExpenseType.meal:
        return 'Office meal system & meal bazar tracking';
      case OfficeExpenseType.personal:
        return 'Biscuits, tea, snacks at office (no reimbursement)';
    }
  }
}

