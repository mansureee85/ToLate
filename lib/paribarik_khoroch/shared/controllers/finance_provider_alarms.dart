part of 'finance_provider.dart';

extension FinanceProviderAlarms on FinanceProvider {
  Set<String> getPaidSchoolFeeMonthKeys() {
    final keys = <String>{};
    if (settings.lastSchoolFeePaidMonth != null && settings.lastSchoolFeePaidMonth!.isNotEmpty) {
      keys.add(settings.lastSchoolFeePaidMonth!);
    }
    for (final tx in getAllTransactions()) {
      if (SchoolFeeAlarmScheduler.isSchoolFeeTransaction(tx)) {
        keys.addAll(VoiceSchoolFeeParser.extractPaidMonthKeys(tx));
      }
    }
    return keys;
  }

  bool isSchoolFeePaidForMonth([DateTime? date]) {
    final target = date ?? DateTime.now();
    final monthKey = DateFormatter.getMonthKey(target);
    return getPaidSchoolFeeMonthKeys().contains(monthKey);
  }

  Future<void> markSchoolFeePaidForMonth([DateTime? date]) async {
    final target = date ?? DateTime.now();
    final monthKey = DateFormatter.getMonthKey(target);
    await _repository.updateSettings(
      settings.copyWith(lastSchoolFeePaidMonth: monthKey),
    );
    await syncSchoolFeeAlarms(now: target);
    _notify();
  }

  Future<void> syncSchoolFeeAlarms({DateTime? now}) async {
    final current = now ?? DateTime.now();
    final paidMonths = getPaidSchoolFeeMonthKeys();
    await NotificationService().syncSchoolFeeAlarms(
      enabled: settings.notificationsEnabled && settings.schoolFeeAlarmEnabled,
      isPaidThisMonth: paidMonths.contains(DateFormatter.getMonthKey(current)),
      paidMonthKeys: paidMonths,
      now: current,
    );
  }

  bool isInternetBillPaidForMonth([DateTime? date]) {
    final target = date ?? DateTime.now();
    final monthKey = DateFormatter.getMonthKey(target);
    if (settings.lastInternetBillPaidMonth == monthKey) return true;
    return getTransactions(monthKey: monthKey)
        .any(InternetBillAlarmScheduler.isInternetBillTransaction);
  }

  Future<void> markInternetBillPaidForMonth([DateTime? date]) async {
    final target = date ?? DateTime.now();
    final monthKey = DateFormatter.getMonthKey(target);
    await _repository.updateSettings(
      settings.copyWith(lastInternetBillPaidMonth: monthKey),
    );
    await syncInternetBillAlarms(now: target);
    _notify();
  }

  Future<void> syncInternetBillAlarms({DateTime? now}) async {
    final current = now ?? DateTime.now();
    await NotificationService().syncInternetBillAlarms(
      enabled: settings.notificationsEnabled && settings.internetBillAlarmEnabled,
      isPaidThisMonth: isInternetBillPaidForMonth(current),
      now: current,
    );
  }

  Future<void> addCustomOtherValue(String fieldType, String value) async {
    await _repository.addCustomOtherValue(fieldType, value);
    _notify();
  }

  Future<String> exportBackupJson() async {
    return await _repository.exportBackupJson();
  }

  Future<void> restoreFromJson(String json) async {
    await _repository.restoreFromJson(json);
    _notify();
  }

  Future<void> clearAllData() async {
    await _repository.clearAllData();
    _notify();
  }

  void _checkScheduledRecurringLoanDeductions({DateTime? referenceDate}) {
    final recurringLoans = loans.where((l) => l.isActive && l.isRecurring && l.remainingAmount > 0).toList();
    final now = referenceDate ?? DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    for (final loan in recurringLoans) {
      // Remove any stale premature pending prompt dated before the loan's next scheduled installment
      if (loan.nextInstallmentDate != null) {
        final nextDue = DateTime(loan.nextInstallmentDate!.year, loan.nextInstallmentDate!.month, loan.nextInstallmentDate!.day);
        final stale = getPendingTransactions()
            .where((t) => t.referenceId == loan.id && t.date.isBefore(nextDue))
            .toList();
        for (final s in stale) {
          _repository.deleteTransaction(s.id);
        }
        if (today.isBefore(nextDue)) continue;
      }

      final deductionDate = DateTime(now.year, now.month, loan.deductionDayOfMonth);
      if (today.day == loan.deductionDayOfMonth || today.isAfter(deductionDate)) {
        final monthKey = DateFormatter.getMonthKey(now);
        final alreadyRecorded = getTransactions(monthKey: monthKey, type: TransactionType.loanRepayment)
            .any((t) => t.referenceId == loan.id);

        if (!alreadyRecorded && loan.monthlyInstallment > 0) {
          final isPending = loan.recordingMode.name == 'confirmBeforePost';
          final deductionTx = TransactionModel(
            id: _uuid.v4(),
            type: TransactionType.loanRepayment,
            date: deductionDate,
            amount: loan.monthlyInstallment,
            paidBy: loan.deductionFrom,
            enteredBy: settings.activeUser,
            category: 'Loan Repayment',
            item: '${loan.lender} Monthly Installment',
            note: 'Scheduled loan installment for ${loan.lender}',
            referenceId: loan.id,
            isPending: isPending,
          );
          _repository.addTransaction(deductionTx);
        }
      }
    }
  }

  Future<void> syncLoanAlarms({DateTime? now}) async {
    await NotificationService().syncLoanInstallmentAlarms(
      enabled: settings.notificationsEnabled && settings.loanReminderEnabled,
      loans: loans,
      now: now,
      isPaidForDate: (loan, date) {
        final key = DateFormatter.getMonthKey(date);
        return getTransactions(monthKey: key, type: TransactionType.loanRepayment)
            .any((t) => t.referenceId == loan.id && !t.isPending);
      },
    );
  }

  Future<void> checkRecurringLoansForDate(DateTime date) async {
    _checkScheduledRecurringLoanDeductions(referenceDate: date);
    await syncLoanAlarms(now: date);
    _notify();
  }

  Future<void> syncCreditCardAlarms({DateTime? now}) async {
    await NotificationService().syncCreditCardDueAlarms(
      enabled: settings.notificationsEnabled && settings.cardReminderEnabled,
      cards: creditCards,
      now: now,
    );
  }
}
