part of 'voice_entry_sheet.dart';

extension _VoiceEntrySave on _VoiceEntrySheetState {
  void _confirmAndSave() async {
    final finance = context.read<FinanceProvider>();
    if (_isStandaloneEventCreation) {
      final ev = _eventController.text.trim();
      if (ev.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('ইভেন্টের নাম লিখুন।')),
        );
        return;
      }
      await EventNameHelper.remember(finance, ev);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('ইভেন্ট সেভ হয়েছে: $ev'), backgroundColor: Colors.indigo),
        );
        _didSave = true;
        Navigator.pop(context);
      }
      return;
    }
    if (_eventController.text.trim().isNotEmpty) {
      EventNameHelper.remember(finance, _eventController.text);
    }
    if (!widget.manualMode && _initialAiSnapshot != null && _inputController.text.trim().isNotEmpty) {
      VoiceLearningService.instance.recordCorrection(
        transcript: _inputController.text,
        item: _noteController.text,
        initialAi: _initialAiSnapshot!,
        finalSaved: _buildParsedSnapshot(),
      );
    }

    if (_farmingDraft != null) {
      final d = _farmingDraft!;
      if (d.isHarvest) {
        final qty = d.quantity ?? 0;
        if (qty <= 0) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('ফসলের পরিমাণ লিখুন।')),
          );
          return;
        }
        await finance.addTransaction(TransactionModel(
          id: const Uuid().v4(),
          type: TransactionType.expense,
          date: _selectedDate,
          amount: 0.0,
          quantity: qty,
          unit: d.unit,
          paidBy: 'Office Land',
          enteredBy: finance.settings.activeUser,
          forWhom: 'Office',
          category: OfficeFarmingCalculator.harvestCategory,
          subcategory: d.cropName,
          item: '${d.cropName} ফসল প্রাপ্তি (${qty % 1 == 0 ? qty.toInt() : qty} ${d.unit})',
          note: d.note,
        ));
      } else {
        if (d.amount <= 0) return;
        final isCard = d.paidBy.toLowerCase().contains('card');
        final hasQty = d.quantity != null && d.quantity! > 0;
        final qtyStr = hasQty ? ' (${d.quantity! % 1 == 0 ? d.quantity!.toInt() : d.quantity} ${d.unit})' : '';
        final customLabel = d.customExpenseType.trim();
        final resolvedType = (d.expenseType == 'অন্যান্য' && customLabel.isNotEmpty)
            ? customLabel
            : d.expenseType;
        if (d.expenseType == 'অন্যান্য' && customLabel.isNotEmpty) {
          final key = '${OfficeFarmingCalculator.expenseTypePrefix}$customLabel';
          if (!finance.settings.customItems.contains(key)) {
            await finance.updateSettings(
              finance.settings.copyWith(customItems: [...finance.settings.customItems, key]),
            );
          }
        }
        await finance.addTransaction(TransactionModel(
          id: const Uuid().v4(),
          type: isCard ? TransactionType.creditCardPurchase : TransactionType.expense,
          date: _selectedDate,
          amount: d.amount,
          quantity: hasQty ? d.quantity : null,
          unit: hasQty ? d.unit : null,
          unitPrice: hasQty ? d.amount / d.quantity! : null,
          paidBy: d.paidBy,
          enteredBy: finance.settings.activeUser,
          forWhom: 'Office',
          category: OfficeFarmingCalculator.expenseCategory,
          subcategory: d.cropName,
          item: '${d.cropName} — $resolvedType$qtyStr',
          note: d.note,
        ));
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(d.isHarvest
                ? '🌱 ${d.cropName} ফসল প্রাপ্তি সেভ হয়েছে!'
                : '🌱 ${d.cropName} কৃষি খরচ (৳${d.amount.toStringAsFixed(0)}) সেভ হয়েছে!'),
            backgroundColor: Colors.green.shade700,
          ),
        );
        _didSave = true;
      Navigator.pop(context);
      }
      return;
    }

    if (_officeMealDraft != null) {
      final d = _officeMealDraft!;
      final monthKey = DateFormatter.getMonthKey(_selectedDate);
      final existing = finance.mealRecords.where((m) => m.monthKey == monthKey).toList();
      final prev = existing.isNotEmpty ? existing.first : null;
      await finance.saveOfficeMealRecord(OfficeMealModel(
        id: prev?.id ?? 'meal_${DateTime.now().millisecondsSinceEpoch}',
        monthKey: monthKey,
        totalMeals: d.totalMeals > 0 ? d.totalMeals : (prev?.totalMeals ?? 0),
        mealRate: d.mealRate > 0 ? d.mealRate : (prev?.mealRate ?? 0.0),
        khalaBill: d.isBazar ? (prev?.khalaBill ?? 500.0) : d.khalaBill,
        amountPaid: (prev?.amountPaid ?? 0.0) + d.amountPaid,
        notes: _inputController.text.trim(),
      ));
      if (d.amountPaid > 0) {
        final isCard = d.paidBy.toLowerCase().contains('card');
        await finance.addTransaction(TransactionModel(
          id: const Uuid().v4(),
          type: isCard ? TransactionType.creditCardPurchase : TransactionType.expense,
          date: _selectedDate,
          amount: d.amountPaid,
          paidBy: d.paidBy,
          enteredBy: finance.settings.activeUser,
          forWhom: 'Office',
          category: 'Office Meal',
          subcategory: d.isBazar ? 'Office Meal Bazar' : 'Office Meal Payment',
          item: d.isBazar
              ? (d.note.trim().isNotEmpty ? 'অফিস মিল বাজার — ${d.note.trim()}' : 'অফিস মিল বাজার')
              : (d.totalMeals > 0
                  ? 'অফিস মিল (${d.totalMeals}টি) ও খালার বিল'
                  : 'অফিস মিল / খালার বিল'),
          note: d.note.trim().isNotEmpty ? d.note.trim() : _inputController.text.trim(),
          isReimbursable: false,
        ));
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(d.isBazar
                ? '🛒 অফিস মিল বাজার (৳${d.amountPaid.toStringAsFixed(0)}) সেভ হয়েছে!'
                : '✅ অফিস মিল ও খালার বিল সেভ হয়েছে! (পরিশোধ: ৳${d.amountPaid.toStringAsFixed(0)})'),
            backgroundColor: Colors.orange.shade800,
          ),
        );
        _didSave = true;
      Navigator.pop(context);
      }
      return;
    }

    if (_schoolFeeDraft != null) {
      final draft = _schoolFeeDraft!;
      final isCard = _parsedPaidBy.contains('Credit Card') || _parsedPaidBy.contains('Card');
      final shortName = draft.studentName.contains('Saria') ? 'সারিয়া' : 'সামিয়া';
      for (final m in draft.selectedMonths) {
        if (draft.monthlyFeeRate <= 0) continue;
        final mKey = DateFormatter.getMonthKey(m);
        final mLabel = DateFormatter.formatMonthYear(m);
        await finance.addTransaction(TransactionModel(
          id: const Uuid().v4(),
          type: isCard ? TransactionType.creditCardPurchase : TransactionType.expense,
          date: _selectedDate,
          amount: draft.monthlyFeeRate,
          paidBy: _parsedPaidBy,
          enteredBy: finance.settings.activeUser,
          forWhom: draft.studentName,
          category: 'Education',
          subcategory: 'Monthly School Fee',
          item: '$shortNameর স্কুল ফি ($mLabel)',
          note: 'মাসিক স্কুল ফি ($mLabel) [FeeMonth:$mKey]',
        ));
      }
      if (draft.examAnnualFee > 0) {
        await finance.addTransaction(TransactionModel(
          id: const Uuid().v4(),
          type: isCard ? TransactionType.creditCardPurchase : TransactionType.expense,
          date: _selectedDate,
          amount: draft.examAnnualFee,
          paidBy: _parsedPaidBy,
          enteredBy: finance.settings.activeUser,
          forWhom: draft.studentName,
          category: 'Education',
          subcategory: 'Exam Fee',
          item: '$shortNameর ${draft.examFeeLabel}',
          note: _inputController.text.trim(),
        ));
      }
      await finance.syncSchoolFeeAlarms();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '✅ $shortNameর ${draft.selectedMonths.length} মাসের স্কুল ফি'
              '${draft.examAnnualFee > 0 ? ' + ${draft.examFeeLabel}' : ''} সেভ ও অ্যালার্ম আপডেট হয়েছে!',
            ),
            backgroundColor: BrandColors.primary,
          ),
        );
        _didSave = true;
      Navigator.pop(context);
      }
      return;
    }

    if (_splitItems.length >= 2) {
      final validSplits = _splitItems.where((s) => s.amount > 0).toList();
      if (validSplits.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please enter valid amounts.')),
        );
        return;
      }
      final isMemberSplit = VoiceSplitParser.isMemberSplit(validSplits);
      final isSarminUser = AppConstants.isSarminLockedBuild ||
          finance.settings.activeUser.toLowerCase().contains('sarmin') ||
          finance.settings.activeUser.toLowerCase().contains('sharmin');
      for (final split in validSplits) {
        final rowPaidBy = isSarminUser
            ? AppConstants.accountSarminMoney
            : ((split.paidBy != null && split.paidBy!.isNotEmpty) ? split.paidBy! : _parsedPaidBy);
        final isCard = rowPaidBy.contains('Credit Card') || rowPaidBy.contains('Card');
        final hasQty = split.quantity != null && split.quantity! > 0;
        final rawItem = split.item.isNotEmpty ? split.item : _parsedCategory;
        final finalItem = _selectedColleagues.isNotEmpty
            ? OfficeColleagues.appendToItem(rawItem, _selectedColleagues)
            : rawItem;
        await finance.addTransaction(TransactionModel(
          id: const Uuid().v4(),
          type: isCard ? TransactionType.creditCardPurchase : TransactionType.expense,
          date: _selectedDate,
          amount: split.amount,
          quantity: hasQty ? split.quantity : null,
          unit: hasQty ? (split.unit ?? 'pcs') : null,
          unitPrice: hasQty ? split.amount / split.quantity! : null,
          paidBy: rowPaidBy,
          enteredBy: finance.settings.activeUser,
          forWhom: _isOffice ? 'Office' : split.forWhom,
          category: (split.category != null && split.category!.trim().isNotEmpty) ? split.category!.trim() : _parsedCategory,
          subcategory: isMemberSplit ? 'Split Expense' : 'General',
          item: finalItem,
          note: isMemberSplit ? 'Voice split: ${_inputController.text.trim()}' : 'Voice entry: $finalItem',
          eventName: _eventController.text.trim().isNotEmpty ? _eventController.text.trim() : null,
        ));
      }
      if (mounted) {
        final totalSaved = validSplits.fold(0.0, (s, e) => s + e.amount);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(isMemberSplit
                ? '✅ ${validSplits.length} জনের নামে আলাদা আলাদা খরচ সেভ হয়েছে!'
                : '✅ ${validSplits.length}টি আইটেম আলাদাভাবে সেভ হয়েছে! (মোট ৳${totalSaved.toStringAsFixed(0)})'),
            backgroundColor: BrandColors.primary,
          ),
        );
        _didSave = true;
      Navigator.pop(context);
      }
      return;
    }

    final amount = double.tryParse(_amountController.text.trim()) ?? 0.0;
    final isInKindCharity = _parsedCategory == CharityCalculator.categoryName &&
        (double.tryParse(_qtyController.text.trim()) ?? 0.0) > 0;
    if (amount <= 0 && !isInKindCharity) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a valid amount.')),
      );
      return;
    }

    if (_transactionType == TransactionType.loanReceived) {
      final personHint = _lenderController.text.trim().toLowerCase();
      final activeRecs = finance.receivables.where((r) => r.isActive && r.remainingAmount > 0).toList();
      final matchedRec = activeRecs.cast<ReceivableModel?>().firstWhere(
        (r) => r != null && personHint.isNotEmpty && r.personName.toLowerCase().contains(personHint),
        orElse: () => activeRecs.isNotEmpty ? activeRecs.first : null,
      );
      final receivedTo = _parsedPaidBy == VoiceLoanParser.noBalanceImpactOption
          ? AppConstants.accountMansurPocket
          : _parsedPaidBy;
      await finance.addTransaction(TransactionModel(
        id: const Uuid().v4(),
        type: TransactionType.loanReceived,
        date: _selectedDate,
        amount: amount,
        paidBy: matchedRec?.personName ?? _lenderController.text.trim(),
        receivedTo: receivedTo,
        enteredBy: finance.settings.activeUser,
        category: 'Loan Received',
        item: 'Loan Repayment from ${matchedRec?.personName ?? _lenderController.text.trim()}',
        note: _noteController.text.trim(),
        referenceId: matchedRec?.id,
      ));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('🤝 পাওনা টাকা ফেরত পাওয়া সেভ হয়েছে ($receivedTo)!'),
            backgroundColor: AppColors.secondary,
          ),
        );
        _didSave = true;
      Navigator.pop(context);
      }
      return;
    }

    if (_transactionType == TransactionType.loanGiven) {
      final person = _lenderController.text.trim().isNotEmpty
          ? _lenderController.text.trim()
          : 'Person';
      final recId = const Uuid().v4();
      final partialReceived = double.tryParse(_partialPaidController.text.trim()) ?? 0.0;
      await finance.addReceivable(ReceivableModel(
        id: recId,
        personName: person,
        originalAmount: amount,
        openingBalance: amount,
        receivedAmount: 0.0,
        date: _selectedDate,
        purpose: 'Personal Lent',
        notes: _noteController.text.trim(),
      ));
      if (_parsedPaidBy != VoiceLoanParser.noBalanceImpactOption) {
        await finance.addTransaction(TransactionModel(
          id: const Uuid().v4(),
          type: TransactionType.loanGiven,
          date: _selectedDate,
          amount: amount,
          paidBy: _parsedPaidBy,
          enteredBy: finance.settings.activeUser,
          category: 'Receivable',
          item: 'Lent to $person',
          note: _noteController.text.trim(),
          referenceId: recId,
        ));
      }
      if (partialReceived > 0 && partialReceived <= amount) {
        await finance.addTransaction(TransactionModel(
          id: const Uuid().v4(),
          type: TransactionType.loanReceived,
          date: _partialPaymentDate,
          amount: partialReceived,
          paidBy: person,
          receivedTo: null,
          enteredBy: finance.settings.activeUser,
          category: 'Loan Received',
          item: 'Prior Repayment from $person',
          note: 'পূর্বের আংশিক প্রাপ্তি',
          referenceId: recId,
        ));
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('🤝 পাওনা ($person) সফলভাবে Receivables ঘরে যুক্ত হয়েছে!'),
            backgroundColor: AppColors.secondary,
          ),
        );
        _didSave = true;
      Navigator.pop(context);
      }
      return;
    }

    if (_transactionType == TransactionType.loanTaken) {
      final lender = _lenderController.text.trim().isNotEmpty
          ? _lenderController.text.trim()
          : VoiceLoanParser.detectLender(_inputController.text.trim());
      final isCardLoan = _parsedCategory == 'Credit Card Loan' ||
          (_parsedCategory != 'Credit Card EMI' && lender.toLowerCase().contains('card'));

      if (isCardLoan) {
        final purchaseAmt = double.tryParse(_cardPurchaseController.text.trim()) ?? 0.0;
        final lenderLower = lender.toLowerCase();
        final matchedCard = finance.creditCards.firstWhere(
          (c) => c.name.toLowerCase().contains(lenderLower.split(' ').first),
          orElse: () => finance.creditCards.first,
        );
        final receivedTo = _parsedPaidBy != VoiceLoanParser.noBalanceImpactOption
            ? _parsedPaidBy
            : null;
        if (amount > 0) {
          await finance.addTransaction(TransactionModel(
            id: const Uuid().v4(),
            type: TransactionType.creditCardCashAdvance,
            date: _selectedDate,
            amount: amount,
            paidBy: matchedCard.name,
            receivedTo: receivedTo,
            enteredBy: finance.settings.activeUser,
            category: 'Credit Card Loan',
            item: '${matchedCard.name} Cash Loan',
            note: _noteController.text.trim().isNotEmpty
                ? _noteController.text.trim()
                : 'Voice entry: ${_inputController.text.trim()}',
          ));
        }
        if (purchaseAmt > 0) {
          await finance.addTransaction(TransactionModel(
            id: const Uuid().v4(),
            type: TransactionType.creditCardPurchase,
            date: _selectedDate,
            amount: purchaseAmt,
            paidBy: matchedCard.name,
            enteredBy: finance.settings.activeUser,
            forWhom: 'Family',
            category: 'Credit Card Purchase',
            item: '${matchedCard.name} Purchases',
            note: _noteController.text.trim().isNotEmpty
                ? _noteController.text.trim()
                : 'Voice entry: ${_inputController.text.trim()}',
          ));
        }
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('💳 ${matchedCard.name}-এ ক্যাশ ৳${amount.toStringAsFixed(0)} ও কেনাকাটা ৳${purchaseAmt.toStringAsFixed(0)} যুক্ত হয়েছে!'),
              backgroundColor: AppColors.cardIndigo,
            ),
          );
          _didSave = true;
      Navigator.pop(context);
        }
        return;
      }

      final installment = double.tryParse(_installmentController.text.trim()) ?? 0.0;
      final totalInst = int.tryParse(_totalInstController.text.trim()) ?? 0;
      final paidInst = (int.tryParse(_paidInstController.text.trim()) ?? 0).clamp(0, totalInst);
      final hasSchedule = totalInst > 0 && installment > 0;
      final partialPaid = hasSchedule ? 0.0 : (double.tryParse(_partialPaidController.text.trim()) ?? 0.0);
      final computedOpening = hasSchedule ? ((totalInst - paidInst) * installment) : amount;

      final existingIdx = hasSchedule
          ? finance.loans.indexWhere((l) => l.isActive && l.lender.toLowerCase() == lender.toLowerCase())
          : -1;
      if (existingIdx != -1) {
        final existing = finance.loans[existingIdx];
        await finance.updateLoan(existing.copyWith(
          loanType: _parsedCategory,
          originalAmount: amount,
          openingBalance: computedOpening + existing.paidAmount,
          monthlyInstallment: installment,
          deductionDayOfMonth: _selectedDate.day,
          startDate: _selectedDate,
          totalInstallments: totalInst,
          initialPaidInstallments: (paidInst - existing.trackedPaidInstallments).clamp(0, totalInst),
          isRecurring: installment > 0,
          notes: _noteController.text.trim().isNotEmpty ? _noteController.text.trim() : existing.notes,
        ));
      } else {
        final loanId = const Uuid().v4();
        final loan = LoanModel(
          id: loanId,
          lender: lender,
          loanType: _parsedCategory,
          originalAmount: amount,
          openingBalance: computedOpening,
          paidAmount: 0.0,
          monthlyInstallment: installment,
          deductionFrom: AppConstants.accountPubaliBank,
          deductionDayOfMonth: _selectedDate.day,
          startDate: _selectedDate,
          totalInstallments: totalInst,
          initialPaidInstallments: paidInst,
          isRecurring: installment > 0,
          recordingMode: LoanRecordingMode.confirmBeforePost,
          notes: _noteController.text.trim().isNotEmpty
              ? _noteController.text.trim()
              : null,
        );
        await finance.addLoan(loan);
        if (_parsedPaidBy != VoiceLoanParser.noBalanceImpactOption) {
          await finance.addTransaction(TransactionModel(
            id: const Uuid().v4(),
            type: TransactionType.loanTaken,
            date: _selectedDate,
            amount: amount,
            paidBy: lender,
            receivedTo: _parsedPaidBy,
            enteredBy: finance.settings.activeUser,
            category: _parsedCategory,
            item: 'Loan from $lender',
            note: _noteController.text.trim(),
            referenceId: loanId,
          ));
        }
        if (partialPaid > 0 && partialPaid <= amount) {
          await finance.addTransaction(TransactionModel(
            id: const Uuid().v4(),
            type: TransactionType.loanRepayment,
            date: _partialPaymentDate,
            amount: partialPaid,
            paidBy: 'Prior Payment',
            enteredBy: finance.settings.activeUser,
            category: 'Loan Repayment',
            item: '$lender Prior Payment',
            note: 'পূর্বের আংশিক পরিশোধ',
            referenceId: loanId,
          ));
        }
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('🏦 নতুন লোন সফলভাবে লোনের ঘরে যুক্ত হয়েছে!'),
            backgroundColor: AppColors.liabilityPurple,
          ),
        );
        _didSave = true;
      Navigator.pop(context);
      }
      return;
    }

    if (_transactionType == TransactionType.creditCardPayment ||
        (_transactionType == TransactionType.loanRepayment &&
            _lenderController.text.trim().toLowerCase().contains('card'))) {
      final lenderLower = _lenderController.text.trim().toLowerCase();
      final matchedCard = finance.creditCards.firstWhere(
        (c) => lenderLower.isNotEmpty && c.name.toLowerCase().contains(lenderLower.split(' ').first),
        orElse: () => finance.creditCards.first,
      );
      final isReward = _parsedCategory == 'Credit Card Reward' || _parsedPaidBy == 'Reward Points';
      final payAccount = isReward
          ? 'Reward Points'
          : (_parsedPaidBy == VoiceLoanParser.noBalanceImpactOption
              ? AppConstants.accountPubaliBank
              : _parsedPaidBy);
      await finance.addTransaction(TransactionModel(
        id: const Uuid().v4(),
        type: TransactionType.creditCardPayment,
        date: _selectedDate,
        amount: amount,
        paidBy: payAccount,
        receivedTo: matchedCard.name,
        enteredBy: finance.settings.activeUser,
        category: isReward ? 'Credit Card Reward' : 'Credit Card Payment',
        item: isReward ? 'Reward Points Bill Payment' : '${matchedCard.name} Bill Payment',
        note: _noteController.text.trim(),
        referenceId: matchedCard.id,
      ));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(isReward
                ? '🎁 ${matchedCard.name}-এ রিওয়ার্ড পয়েন্ট (৳${amount.toStringAsFixed(0)}) সেভ হয়েছে!'
                : '💳 ${matchedCard.name}-এর বিল $payAccount থেকে পরিশোধ হয়েছে!'),
            backgroundColor: isReward ? AppColors.incomeGreen : AppColors.cardIndigo,
          ),
        );
        _didSave = true;
      Navigator.pop(context);
      }
      return;
    }

    if (_transactionType == TransactionType.loanRepayment) {
      final lenderHint = _lenderController.text.trim().toLowerCase();
      final activeLoans = finance.loans.where((l) => l.isActive).toList();
      final matchedLoan = activeLoans.cast<LoanModel?>().firstWhere(
        (l) => l != null && l.lender.toLowerCase().contains(lenderHint),
        orElse: () => activeLoans.isNotEmpty ? activeLoans.first : null,
      );
      final tx = TransactionModel(
        id: const Uuid().v4(),
        type: TransactionType.loanRepayment,
        date: _selectedDate,
        amount: amount,
        paidBy: _parsedPaidBy,
        enteredBy: finance.settings.activeUser,
        category: 'Loan Repayment',
        item: matchedLoan != null ? '${matchedLoan.lender} Installment' : _lenderController.text.trim(),
        note: _noteController.text.trim(),
        referenceId: matchedLoan?.id,
      );
      await finance.addTransaction(tx);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('💜 লোনের কিস্তি সফলভাবে পরিশোধ হয়েছে!'),
            backgroundColor: AppColors.liabilityPurple,
          ),
        );
        _didSave = true;
      Navigator.pop(context);
      }
      return;
    }

    if (_isTransfer) {
      if (_parsedPaidBy == _transferToAccount) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('From ও To অ্যাকাউন্ট আলাদা হতে হবে।')),
        );
        return;
      }
      final tx = TransactionModel(
        id: const Uuid().v4(),
        type: _transactionType == TransactionType.transfer
            ? TransactionType.transfer
            : TransactionType.withdrawal,
        date: _selectedDate,
        amount: amount,
        paidBy: _parsedPaidBy,
        receivedTo: _transferToAccount,
        enteredBy: finance.settings.activeUser,
        category: _transactionType == TransactionType.transfer ? 'Account Transfer' : 'ATM Withdrawal',
        item: '$_parsedPaidBy → $_transferToAccount',
        note: _noteController.text.trim(),
      );
      final impactFrom = BalanceImpactPreviewBox.formatImpactLine(finance, _parsedPaidBy, -amount);
      final impactTo = BalanceImpactPreviewBox.formatImpactLine(finance, _transferToAccount, amount);
      await finance.addTransaction(tx);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('🏧 ট্রান্সফার সেভ হয়েছে!\n$impactFrom\n$impactTo'),
            backgroundColor: Colors.teal,
          ),
        );
        _didSave = true;
      Navigator.pop(context);
      }
      return;
    }

    if (_isFuel) {
      final isCard = _parsedPaidBy.contains('Credit Card') || _parsedPaidBy.contains('Card');
      final fuelQty = double.tryParse(_qtyController.text.trim());
      final tx = TransactionModel(
        id: const Uuid().v4(),
        type: isCard ? TransactionType.creditCardPurchase : TransactionType.expense,
        date: _selectedDate,
        amount: amount,
        quantity: fuelQty != null && fuelQty > 0 ? fuelQty : null,
        unit: fuelQty != null && fuelQty > 0 ? 'ltr' : null,
        unitPrice: fuelQty != null && fuelQty > 0 ? amount / fuelQty : null,
        paidBy: _parsedPaidBy,
        enteredBy: finance.settings.activeUser,
        forWhom: _fuelPurpose == 'Office'
            ? 'Office'
            : (_fuelPurpose == 'Family' ? 'Family' : finance.settings.activeUser),
        category: 'Bike (Fuel & Servicing)',
        subcategory: _fuelPurpose,
        item: _noteController.text.trim().isNotEmpty
            ? _noteController.text.trim()
            : 'মোটরসাইকেলের তেল ($_fuelPurpose)',
        note: 'Voice entry: ${_inputController.text.trim()}',
        eventName: _eventController.text.trim().isNotEmpty ? _eventController.text.trim() : null,
        isReimbursable: _fuelPurpose == 'Office' && _isReimbursable,
      );
      final impactLine = BalanceImpactPreviewBox.formatImpactLine(finance, _parsedPaidBy, -amount);
      await finance.addTransaction(tx);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('⛽ বাইকের তেল/খরচ সেভ হয়েছে!${impactLine.isNotEmpty ? '\n$impactLine' : ''}'),
            backgroundColor: Colors.amber.shade800,
          ),
        );
        _didSave = true;
      Navigator.pop(context);
      }
      return;
    }

    if (_isTransport) {
      final from = _fromController.text.trim();
      final to = _toController.text.trim();
      final typedCustomMode = _customTransportModeController.text.trim();
      final effectiveCustomMode = (_transportMode == TransportMode.other)
          ? (typedCustomMode.isNotEmpty ? typedCustomMode : (_customTransportModeLabel ?? '').trim())
          : '';
      final modeDisplay = effectiveCustomMode.isNotEmpty ? effectiveCustomMode : _transportMode.displayName;
      final routeDesc = (from.isNotEmpty && to.isNotEmpty)
          ? '$from → $to ($modeDisplay)'
          : '$modeDisplay Fare';
      final resolvedPurpose = (_transportPurpose == 'Other' && _customTransportPurposeController.text.trim().isNotEmpty)
          ? _customTransportPurposeController.text.trim()
          : _transportPurpose;
      final tx = TransactionModel(
        id: const Uuid().v4(),
        type: _parsedPaidBy.toLowerCase().contains('card')
            ? TransactionType.creditCardPurchase
            : TransactionType.expense,
        date: _selectedDate,
        amount: amount,
        paidBy: _parsedPaidBy,
        enteredBy: finance.settings.activeUser,
        forWhom: _parsedForWhom.trim().isNotEmpty
            ? _parsedForWhom.trim()
            : (resolvedPurpose == 'Office' ? 'Office' : finance.settings.activeUser),
        category: 'Transport',
        subcategory: resolvedPurpose,
        item: routeDesc,
        note: _noteController.text.trim(),
        eventName: _eventController.text.trim().isNotEmpty ? _eventController.text.trim() : null,
        isReimbursable: resolvedPurpose == 'Office' && _isReimbursable,
      );
      final impactLine = BalanceImpactPreviewBox.formatImpactLine(finance, _parsedPaidBy, -amount);
      await finance.addTransaction(tx);
      if (_transportPurpose == 'Other' && resolvedPurpose != 'Other') {
        await CustomDropdownHelper.save(finance, 'tr_purpose:', resolvedPurpose);
      }
      await TransportLocationHelper.remember(
        finance,
        from: from,
        to: to,
        customMode: effectiveCustomMode.isNotEmpty ? effectiveCustomMode : null,
      );

      bool savedRoute = false;
      if (_saveRouteAsFavorite && from.isNotEmpty && to.isNotEmpty) {
        final exists = finance.transportRoutes.any((r) =>
            r.fromLocation.toLowerCase() == from.toLowerCase() &&
            r.toLocation.toLowerCase() == to.toLowerCase() &&
            r.transportMode == _transportMode);
        if (!exists) {
          await finance.addTransportRoute(TransportRouteModel(
            id: const Uuid().v4(),
            fromLocation: from,
            toLocation: to,
            transportMode: _transportMode,
            typicalFare: amount,
            purpose: _transportPurpose,
            isFavorite: true,
          ));
          savedRoute = true;
        }
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${savedRoute ? '🚌 ট্রান্সপোর্ট ভাড়া ও ফেভারিট রুট সেভ হয়েছে!' : '🚌 ট্রান্সপোর্ট ভাড়া সেভ হয়েছে!'}${impactLine.isNotEmpty ? '\n$impactLine' : ''}'),
            backgroundColor: Colors.teal,
          ),
        );
        _didSave = true;
      Navigator.pop(context);
      }
      return;
    }

    if (_transactionType == TransactionType.openingBalance) {
      final accIndex = finance.accounts.indexWhere(
        (a) => a.name.toLowerCase() == _parsedPaidBy.toLowerCase(),
      );
      if (accIndex != -1) {
        final acc = finance.accounts[accIndex];
        await finance.setOpeningBalance(
          targetId: acc.id,
          targetType: 'account',
          amount: acc.openingBalance + amount,
          performedBy: finance.settings.activeUser,
        );
      }
      await finance.addTransaction(TransactionModel(
        id: const Uuid().v4(),
        type: TransactionType.openingBalance,
        date: _selectedDate,
        amount: amount,
        paidBy: _parsedPaidBy,
        receivedTo: _parsedPaidBy,
        enteredBy: finance.settings.activeUser,
        forWhom: 'Family',
        category: 'Opening Balance',
        item: _noteController.text.trim().isNotEmpty ? _noteController.text.trim() : '$_parsedPaidBy Opening Balance',
        note: 'Voice entry: ${_inputController.text.trim()}',
      ));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('🏦 $_parsedPaidBy-এ আগের জের ৳${amount.toStringAsFixed(0)} যোগ হয়েছে (Income-এ যোগ হয়নি)!'),
            backgroundColor: BrandColors.primary,
          ),
        );
        _didSave = true;
      Navigator.pop(context);
      }
      return;
    }

    final isCard = _parsedPaidBy.contains('Credit Card') || _parsedPaidBy.contains('Card');
    final isIncoming = _transactionType == TransactionType.income ||
        _transactionType == TransactionType.reimbursement;
    final parsedQty = !isIncoming ? double.tryParse(_qtyController.text.trim()) : null;
    final resolvedCategory = (_parsedCategory == 'Other' && _customCategoryController.text.trim().isNotEmpty)
        ? _customCategoryController.text.trim()
        : _parsedCategory;
    if (_parsedCategory == 'Other' && resolvedCategory != 'Other') {
      await CustomDropdownHelper.save(finance, 'cat:', resolvedCategory);
    }

    final tx = TransactionModel(
      id: const Uuid().v4(),
      type: isIncoming
          ? _transactionType
          : (isCard ? TransactionType.creditCardPurchase : TransactionType.expense),
      date: _selectedDate,
      amount: amount,
      quantity: parsedQty != null && parsedQty > 0 ? parsedQty : null,
      unit: parsedQty != null && parsedQty > 0 ? _parsedUnit : null,
      unitPrice: parsedQty != null && parsedQty > 0 ? amount / parsedQty : null,
      paidBy: isIncoming ? (_isOffice ? 'Office' : _parsedForWhom) : _parsedPaidBy,
      enteredBy: finance.settings.activeUser,
      receivedTo: isIncoming ? _parsedPaidBy : null,
      forWhom: resolvedCategory == CharityCalculator.categoryName
          ? 'Family'
          : (_transactionType == TransactionType.reimbursement
              ? _parsedForWhom
              : (_isOffice ? 'Office' : _parsedForWhom)),
      category: resolvedCategory,
      subcategory: resolvedCategory == CharityCalculator.categoryName
          ? _parsedForWhom
          : (_lastParsedResult?.subcategory ?? (_isOffice ? 'Office Purchase' : 'General')),
      item: OfficeColleagues.appendToItem(
        _noteController.text.trim().isNotEmpty
            ? _noteController.text.trim()
            : '$_parsedCategory (${_inputController.text.trim()})',
        _selectedColleagues,
      ),
      note: 'Voice entry: ${_inputController.text.trim()}',
      eventName: _eventController.text.trim().isNotEmpty ? _eventController.text.trim() : null,
      isReimbursable: isIncoming ? false : _isReimbursable,
      referenceId: _transactionType == TransactionType.reimbursement ? _matchedReimbursementId : null,
    );

    final impactLine = BalanceImpactPreviewBox.formatImpactLine(
      finance,
      _parsedPaidBy,
      isIncoming ? amount : -amount,
    );

    if (_transactionType == TransactionType.reimbursement &&
        _matchedReimbursementId == VoiceOfficeRefundParser.settleAllSentinel) {
      final pending = finance
          .getAllTransactions()
          .where((t) => t.isReimbursable && t.pendingReimbursementAmount > 0)
          .toList()
        ..sort((a, b) => a.date.compareTo(b.date));
      double left = amount;
      for (final claim in pending) {
        if (left <= 0.01) break;
        final alloc = left >= claim.pendingReimbursementAmount ? claim.pendingReimbursementAmount : left;
        left -= alloc;
        await finance.addTransaction(TransactionModel(
          id: const Uuid().v4(),
          type: TransactionType.reimbursement,
          date: _selectedDate,
          amount: alloc,
          paidBy: 'Office',
          enteredBy: finance.settings.activeUser,
          receivedTo: _parsedPaidBy,
          forWhom: _parsedForWhom,
          category: 'Office Reimbursement',
          subcategory: 'Reimbursement',
          item: claim.item ?? 'Office Reimbursement',
          note: 'Voice entry: ${_inputController.text.trim()}',
          isReimbursable: false,
          referenceId: claim.id,
        ));
      }
      if (left > 0.01) {
        await finance.addTransaction(tx.copyWith(amount: left, referenceId: null));
      }
    } else {
      await finance.addTransaction(tx);
    }
    if (mounted) {
      final baseMsg = _transactionType == TransactionType.reimbursement
          ? '🏢 অফিস রিফান্ড সফলভাবে জমা হয়েছে!'
          : (_transactionType == TransactionType.income
              ? '🟢 আয় (Income) সফলভাবে যোগ হয়েছে!'
              : (_isOffice
                  ? '🏢 Office expense posted successfully!'
                  : '✅ Expense posted successfully to ledger!'));
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$baseMsg${impactLine.isNotEmpty ? '\n$impactLine' : ''}'),
          backgroundColor: isIncoming
              ? AppColors.incomeGreen
              : (_isOffice ? const Color(0xFF00897B) : BrandColors.primary),
        ),
      );
      _didSave = true;
      Navigator.pop(context);
    }
  }
}
