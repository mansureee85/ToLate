part of 'finance_repository_impl.dart';

extension _FinanceRepositoryLedger on FinanceRepositoryImpl {
  void _applyLedgerEffect(TransactionModel t) {
    switch (t.type) {
      case TransactionType.income:
        _adjustAccountBalance(t.receivedTo ?? t.paidBy, t.amount);
        break;

      case TransactionType.expense:
        if (_isCreditCard(t.paidBy)) {
          _adjustCardPurchases(t.paidBy, t.amount);
        } else {
          _adjustAccountBalance(t.paidBy, -t.amount);
        }
        break;

      case TransactionType.transfer:
      case TransactionType.withdrawal:
        _adjustAccountBalance(t.paidBy, -t.amount);
        if (t.receivedTo != null) {
          _adjustAccountBalance(t.receivedTo!, t.amount);
        }
        break;

      case TransactionType.creditCardPurchase:
        _adjustCardPurchases(t.paidBy, t.amount);
        break;

      case TransactionType.creditCardCashAdvance:
        _adjustCardCashAdvance(t.paidBy, t.amount);
        if (t.receivedTo != null) {
          _adjustAccountBalance(t.receivedTo!, t.amount);
        }
        break;

      case TransactionType.creditCardPayment:
        _adjustAccountBalance(t.paidBy, -t.amount);
        final cardName = t.receivedTo ?? t.referenceId ?? '';
        _adjustCardPayment(cardName, t.amount);
        break;

      case TransactionType.loanTaken:
        if (t.receivedTo != null) {
          _adjustAccountBalance(t.receivedTo!, t.amount);
        }
        break;

      case TransactionType.loanRepayment:
        _adjustAccountBalance(t.paidBy, -t.amount);
        if (t.referenceId != null) {
          _adjustLoanRepayment(t.referenceId!, t.amount);
        }
        break;

      case TransactionType.loanGiven:
        _adjustAccountBalance(t.paidBy, -t.amount);
        if (t.referenceId != null) {
          _adjustReceivableGiven(t.referenceId!, t.amount);
        }
        break;

      case TransactionType.loanReceived:
        if (t.receivedTo != null) {
          _adjustAccountBalance(t.receivedTo!, t.amount);
        }
        if (t.referenceId != null) {
          _adjustReceivableRepaid(t.referenceId!, t.amount);
        }
        break;

      case TransactionType.reimbursement:
        if (t.receivedTo != null) {
          _adjustAccountBalance(t.receivedTo!, t.amount);
        }
        if (t.referenceId != null) {
          _adjustReimbursementSettled(t.referenceId!, t.amount);
        }
        break;

      case TransactionType.openingBalance:
        break;
    }
  }

  void _revertLedgerEffect(TransactionModel t) {
    switch (t.type) {
      case TransactionType.income:
        _adjustAccountBalance(t.receivedTo ?? t.paidBy, -t.amount);
        break;
      case TransactionType.expense:
        if (_isCreditCard(t.paidBy)) {
          _adjustCardPurchases(t.paidBy, -t.amount);
        } else {
          _adjustAccountBalance(t.paidBy, t.amount);
        }
        break;
      case TransactionType.transfer:
      case TransactionType.withdrawal:
        _adjustAccountBalance(t.paidBy, t.amount);
        if (t.receivedTo != null) {
          _adjustAccountBalance(t.receivedTo!, -t.amount);
        }
        break;
      case TransactionType.creditCardPurchase:
        _adjustCardPurchases(t.paidBy, -t.amount);
        break;
      case TransactionType.creditCardCashAdvance:
        _adjustCardCashAdvance(t.paidBy, -t.amount);
        if (t.receivedTo != null) {
          _adjustAccountBalance(t.receivedTo!, -t.amount);
        }
        break;
      case TransactionType.creditCardPayment:
        _adjustAccountBalance(t.paidBy, t.amount);
        final cardName = t.receivedTo ?? t.referenceId ?? '';
        _adjustCardPayment(cardName, -t.amount);
        break;
      case TransactionType.loanTaken:
        if (t.receivedTo != null) {
          _adjustAccountBalance(t.receivedTo!, -t.amount);
        }
        break;
      case TransactionType.loanRepayment:
        _adjustAccountBalance(t.paidBy, t.amount);
        if (t.referenceId != null) {
          _adjustLoanRepayment(t.referenceId!, -t.amount);
        }
        break;
      case TransactionType.loanGiven:
        _adjustAccountBalance(t.paidBy, t.amount);
        if (t.referenceId != null) {
          _adjustReceivableGiven(t.referenceId!, -t.amount);
        }
        break;
      case TransactionType.loanReceived:
        if (t.receivedTo != null) {
          _adjustAccountBalance(t.receivedTo!, -t.amount);
        }
        if (t.referenceId != null) {
          _adjustReceivableRepaid(t.referenceId!, -t.amount);
        }
        break;
      case TransactionType.reimbursement:
        if (t.receivedTo != null) {
          _adjustAccountBalance(t.receivedTo!, -t.amount);
        }
        if (t.referenceId != null) {
          _adjustReimbursementSettled(t.referenceId!, -t.amount);
        }
        break;
      case TransactionType.openingBalance:
        break;
    }
  }

  bool _isCreditCard(String sourceName) {
    return _creditCards.any((c) => c.name.toLowerCase() == sourceName.toLowerCase() || c.id == sourceName);
  }

  void _adjustAccountBalance(String nameOrId, double delta) {
    final lower = nameOrId.trim().toLowerCase();
    if (lower.isEmpty ||
        lower == 'prior payment' ||
        lower == 'reward points' ||
        lower.contains('বাসার স্টক') ||
        lower.contains('টাকা কাটবে না')) {
      return;
    }
    var idx = _accounts.indexWhere(
      (a) => a.id == nameOrId || a.name.toLowerCase() == lower || (a.customName?.toLowerCase() == lower),
    );
    if (idx == -1) {
      if (lower.contains('pubali') || lower.contains('পূবালী') || lower.contains('পুবালি')) {
        idx = _accounts.indexWhere((a) => a.id == 'pubali_bank' || a.name.toLowerCase().contains('pubali'));
      } else if (lower.contains('bkash') || lower.contains('বিকাশ')) {
        idx = _accounts.indexWhere((a) => a.id == 'bkash' || a.name.toLowerCase().contains('bkash'));
      } else if (lower.contains('nagad') || lower.contains('নগদ')) {
        idx = _accounts.indexWhere((a) => a.id == 'nagad' || a.name.toLowerCase().contains('nagad'));
      } else if (lower.contains('rocket') || lower.contains('রকেট')) {
        idx = _accounts.indexWhere((a) => a.id == 'rocket' || a.name.toLowerCase().contains('rocket'));
      } else if (lower.contains('pocket') || lower.contains('mansur') || lower.contains('পকেট') || lower.contains('ক্যাশ')) {
        idx = _accounts.indexWhere((a) => a.id == 'mansur_pocket' || a.name.toLowerCase().contains('pocket'));
      } else if (lower.contains('sarmin') || lower.contains('sharmin') || lower.contains('সারমিন') || lower.contains('শারমিন')) {
        idx = _accounts.indexWhere((a) => a.id == 'sarmin_money' || a.name.toLowerCase().contains('sarmin'));
      } else {
        idx = _accounts.indexWhere((a) => a.name.toLowerCase().contains(lower) || lower.contains(a.name.toLowerCase()));
      }
    }
    if (idx != -1) {
      final acc = _accounts[idx];
      _accounts[idx] = acc.copyWith(currentBalance: acc.currentBalance + delta);
    }
  }

  void _adjustCardPurchases(String cardNameOrId, double delta) {
    final idx = _creditCards.indexWhere(
      (c) => c.id == cardNameOrId || c.name.toLowerCase() == cardNameOrId.toLowerCase(),
    );
    if (idx != -1) {
      final c = _creditCards[idx];
      _creditCards[idx] = c.copyWith(purchasesOutstanding: c.purchasesOutstanding + delta);
    }
  }

  void _adjustCardCashAdvance(String cardNameOrId, double delta) {
    final idx = _creditCards.indexWhere(
      (c) => c.id == cardNameOrId || c.name.toLowerCase() == cardNameOrId.toLowerCase(),
    );
    if (idx != -1) {
      final c = _creditCards[idx];
      _creditCards[idx] = c.copyWith(cashAdvanceOutstanding: c.cashAdvanceOutstanding + delta);
    }
  }

  void _adjustCardPayment(String cardNameOrId, double amount) {
    final lower = cardNameOrId.trim().toLowerCase();
    var idx = _creditCards.indexWhere(
      (c) => c.id == cardNameOrId || c.name.toLowerCase() == lower,
    );
    if (idx == -1 && lower.isNotEmpty) {
      final firstWord = lower.split(' ').first;
      idx = _creditCards.indexWhere(
        (c) => c.name.toLowerCase().contains(firstWord) || lower.contains(c.name.toLowerCase()),
      );
    }
    if (idx != -1) {
      final c = _creditCards[idx];
      _creditCards[idx] = c.copyWith(paymentsApplied: c.paymentsApplied + amount);
    }
  }

  void _adjustLoanRepayment(String loanId, double amount) {
    final idx = _loans.indexWhere((l) => l.id == loanId || l.lender.toLowerCase() == loanId.toLowerCase());
    if (idx != -1) {
      final l = _loans[idx];
      final step = l.hasInstallmentSchedule ? (amount > 0 ? 1 : (amount < 0 ? -1 : 0)) : 0;
      final nextTracked = (l.trackedPaidInstallments + step).clamp(0, l.totalInstallments);
      _loans[idx] = l.copyWith(
        paidAmount: (l.paidAmount + amount).clamp(0.0, double.infinity),
        trackedPaidInstallments: nextTracked,
      );
    }
  }

  void _adjustReceivableGiven(String receivableId, double amount) {
    final idx = _receivables.indexWhere((r) => r.id == receivableId || r.personName.toLowerCase() == receivableId.toLowerCase());
    if (idx != -1) {
      final r = _receivables[idx];
      _receivables[idx] = r.copyWith(originalAmount: r.originalAmount + amount);
    }
  }

  void _adjustReceivableRepaid(String receivableId, double amount) {
    final idx = _receivables.indexWhere((r) => r.id == receivableId || r.personName.toLowerCase() == receivableId.toLowerCase());
    if (idx != -1) {
      final r = _receivables[idx];
      _receivables[idx] = r.copyWith(receivedAmount: r.receivedAmount + amount);
    }
  }

  void _adjustReimbursementSettled(String expenseId, double amount) {
    final idx = _transactions.indexWhere((t) => t.id == expenseId);
    if (idx != -1) {
      final exp = _transactions[idx];
      final newReimbursed = exp.reimbursedAmount + amount;
      final status = newReimbursed >= exp.amount ? ReimbursementStatus.settled : ReimbursementStatus.partial;
      _transactions[idx] = exp.copyWith(
        reimbursedAmount: newReimbursed,
        reimbursementStatus: status,
      );
    }
  }
}
