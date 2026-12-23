enum TransactionType {
  income,
  expense,
  transfer,
  withdrawal,
  loanTaken,
  loanRepayment,
  loanGiven,
  loanReceived,
  creditCardPurchase,
  creditCardCashAdvance,
  creditCardPayment,
  reimbursement,
  openingBalance;

  String get displayName {
    switch (this) {
      case TransactionType.income:
        return 'Income';
      case TransactionType.expense:
        return 'Expense';
      case TransactionType.transfer:
        return 'Transfer';
      case TransactionType.withdrawal:
        return 'Withdrawal';
      case TransactionType.loanTaken:
        return 'Loan Taken';
      case TransactionType.loanRepayment:
        return 'Loan Repayment';
      case TransactionType.loanGiven:
        return 'Loan Given';
      case TransactionType.loanReceived:
        return 'Loan Received';
      case TransactionType.creditCardPurchase:
        return 'Credit Card Purchase';
      case TransactionType.creditCardCashAdvance:
        return 'Credit Card Cash Advance';
      case TransactionType.creditCardPayment:
        return 'Credit Card Payment';
      case TransactionType.reimbursement:
        return 'Office Reimbursement';
      case TransactionType.openingBalance:
        return 'Opening Balance';
    }
  }
}

