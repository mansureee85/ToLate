part of 'voice_entry_sheet.dart';

extension _VoiceEntryTextParse on _VoiceEntrySheetState {
  void _parseText() async {
    final rawText = _inputController.text.trim();
    if (rawText.isEmpty) return;

    final finance = context.read<FinanceProvider>();
    if (VoiceCommandRouter.tryHandle(context, finance, rawText)) return;

    _update(() => _isProcessingAudio = true);
    final accounts = finance.accounts.map((a) => a.name).toList();
    final cards = finance.creditCards.map((c) => c.name).toList();
    final allPayMethods = finance.getActivePaymentOptions(includeCards: true);
    final memberNames = finance.familyMembers.map((m) => m.name).toList();

    VoiceParsedResult? result = VoiceCardBenefitParser.tryParse(
          rawText: rawText,
          date: DateTime.now(),
        ) ??
        VoiceLoanParser.tryParse(
          rawText: rawText,
          date: DateTime.now(),
        );
    List<VoiceSplitItem> detectedSplits = [];
    if (result == null) {
      try {
        final geminiData = await GeminiAiService.parseVoiceExpense(
          promptText: rawText,
          familyMembers: memberNames,
          availableAccounts: allPayMethods,
        );

        if (geminiData != null) {
          detectedSplits = VoiceSplitParser.parseFromGeminiJson(geminiData['splits'], rawText: rawText);
          final amt = (geminiData['amount'] is num) ? (geminiData['amount'] as num).toDouble() : 0.0;
          final forWhom = geminiData['forWhom']?.toString() ?? 'Family';
          final isOffice = geminiData['isOffice'] == true || forWhom == 'Office';
          final isIncome = geminiData['isIncome'] == true;
          final isReimbursable = geminiData['isReimbursable'] == true;
          final cat = geminiData['category']?.toString() ?? 'Grocery';
          final subcat = geminiData['subcategory']?.toString() ?? (isOffice ? 'Office Purchase' : 'General');
          final item = geminiData['item']?.toString() ?? rawText;
          final paidBy = geminiData['paidBy']?.toString() ?? AppConstants.accountMansurPocket;

          final isCard = paidBy.contains('Credit Card') || paidBy.contains('Card');

          result = VoiceParsedResult(
            transactionType: isIncome
                ? TransactionType.income
                : (isCard ? TransactionType.creditCardPurchase : TransactionType.expense),
            amount: amt,
            forWhom: isOffice ? 'Office' : forWhom,
            category: cat,
            subcategory: subcat,
            item: item,
            paidBy: paidBy,
            isOffice: isOffice,
            isReimbursable: isReimbursable,
            date: DateTime.now(),
            rawSpokenText: rawText,
            detectedReason: 'Google Gemini AI দ্বারা সরাসরি প্রসেসকৃত',
          );
        }
      } catch (_) {}
    }

    result ??= VoiceAiParser.parse(
      rawText: rawText,
      familyMembers: finance.familyMembers,
      availableAccounts: accounts,
      availableCards: cards,
    );

    if (mounted) {
      _update(() {
        _isProcessingAudio = false;
        _isParsed = true;
        _lastParsedResult = result;
        _selectedDate = VoiceTransportParser.extractDate(result!.rawSpokenText) ?? result.date;
        final qtyParsed = VoiceQuantityParser.extract(result.rawSpokenText);
        _qtyController.text = qtyParsed.quantity != null
            ? (qtyParsed.quantity == qtyParsed.quantity!.roundToDouble()
                ? qtyParsed.quantity!.toStringAsFixed(0)
                : qtyParsed.quantity.toString())
            : '';
        _parsedUnit = qtyParsed.unit ?? 'kg';
        _parsedForWhom = VoiceSchoolFeeParser.detectStudentName(result.rawSpokenText) ?? result.forWhom;
        _parsedCategory = result.category;
        _parsedPaidBy = (result.transactionType == TransactionType.expense &&
                !result.paidBy.toLowerCase().contains('card') &&
                VoiceTransportParser.isGenericCreditCardPhrase(result.rawSpokenText))
            ? (VoiceTransportParser.detectCreditCardAccount(result.rawSpokenText) ?? result.paidBy)
            : result.paidBy;
        _isOffice = result.isOffice;
        _isReimbursable = result.isReimbursable;
        if (VoiceOfficeMealParser.isOfficeSnackPhrase(result.rawSpokenText)) {
          _isOffice = true;
          _parsedForWhom = 'Office';
          _parsedCategory = 'Office Personal';
          _isReimbursable = false;
        }
        _selectedColleagues = OfficeColleagues.detectFromVoice(result.rawSpokenText);
        if (_selectedColleagues.isNotEmpty) {
          _isOffice = true;
          _parsedForWhom = 'Office';
        }
        _transactionType = result.transactionType;
        _amountController.text = result.amount > 0
            ? result.amount.toStringAsFixed(result.amount.truncateToDouble() == result.amount ? 0 : 2)
            : '';
        _lenderController.text = result.item;
        _installmentController.clear();
        final standaloneEv = EventExpenseCalculator.detectStandaloneEventCreation(
          result.rawSpokenText,
          parsedAmount: result.amount,
        );
        _isStandaloneEventCreation = standaloneEv != null;
        _eventController.text = standaloneEv ??
            (EventExpenseCalculator.detectEventFromVoice(result.rawSpokenText) ?? '');
        _noteController.text = _parsedCategory == 'Credit Card Reward'
            ? 'Reward Points Redeem'
            : ((_transactionType == TransactionType.loanTaken ||
                    _transactionType == TransactionType.loanGiven ||
                    _transactionType == TransactionType.loanReceived ||
                    _transactionType == TransactionType.loanRepayment)
                ? VoiceLoanReasonExtractor.extract(result.rawSpokenText)
                : result.item);
        final isLoan = _transactionType == TransactionType.loanTaken ||
            _transactionType == TransactionType.loanGiven ||
            _transactionType == TransactionType.loanReceived ||
            _transactionType == TransactionType.loanRepayment ||
            _transactionType == TransactionType.creditCardPayment;
        if (isLoan) {
          final loanPartial = VoiceLoanDateParser.parseLoanAndPartial(result.rawSpokenText);
          final bankEmi = VoiceBankLoanParser.parse(result.rawSpokenText);
          if (bankEmi.firstInstallmentDate != null) {
            _selectedDate = bankEmi.firstInstallmentDate!;
          } else if (loanPartial.loanDate != null) {
            _selectedDate = loanPartial.loanDate!;
          }
          _installmentController.text = bankEmi.monthlyInstallment > 0 ? bankEmi.monthlyInstallment.toStringAsFixed(0) : '';
          _totalInstController.text = bankEmi.totalInstallments > 0 ? bankEmi.totalInstallments.toString() : '';
          _paidInstController.text = bankEmi.paidInstallments > 0 ? bankEmi.paidInstallments.toString() : '';
          _partialPaidController.text = (!bankEmi.hasEmiData && loanPartial.partialAmount > 0)
              ? loanPartial.partialAmount.toStringAsFixed(0)
              : '';
          _partialPaymentDate = loanPartial.partialDate ?? DateTime.now();
        } else {
          _partialPaidController.clear();
          _totalInstController.clear();
          _paidInstController.clear();
        }
        final transfer = isLoan ? null : VoiceTransferParser.tryParse(result.rawSpokenText);
        final catLower = result.category.toLowerCase();
        _isTransfer = !isLoan &&
            (transfer != null || catLower.contains('withdrawal') || catLower.contains('transfer'));
        final rawSplits = (isLoan || _isTransfer)
            ? <VoiceSplitItem>[]
            : (detectedSplits.length >= 2
                ? detectedSplits
                : VoiceSplitParser.tryParseLocal(result.rawSpokenText));
        _schoolFeeDraft = (isLoan || _isTransfer)
            ? null
            : VoiceSchoolFeeParser.tryParse(
                result.rawSpokenText,
                result.amount,
                _selectedDate,
                splits: rawSplits,
                defaultStudentName: _parsedForWhom,
              );
        _officeMealDraft = (isLoan || _isTransfer || _schoolFeeDraft != null)
            ? null
            : VoiceOfficeMealParser.tryParse(result.rawSpokenText, result.amount);
        _farmingDraft = (isLoan || _isTransfer || _schoolFeeDraft != null || _officeMealDraft != null)
            ? null
            : VoiceFarmingParser.tryParse(result.rawSpokenText, result.amount);
        _splitItems = (_schoolFeeDraft != null || _officeMealDraft != null || _farmingDraft != null) ? [] : rawSplits;
        if (_farmingDraft != null) {
          _isOffice = true;
          _parsedForWhom = 'Office';
          _parsedCategory = _farmingDraft!.isHarvest
              ? OfficeFarmingCalculator.harvestCategory
              : OfficeFarmingCalculator.expenseCategory;
          _parsedPaidBy = _farmingDraft!.paidBy;
          _amountController.text = _farmingDraft!.amount.toStringAsFixed(0);
        }
        if (_officeMealDraft != null) {
          _isOffice = true;
          _parsedForWhom = 'Office';
          _parsedCategory = 'Office Meal';
          _parsedPaidBy = _officeMealDraft!.paidBy;
          _amountController.text = _officeMealDraft!.amountPaid.toStringAsFixed(0);
        }
        if (_schoolFeeDraft != null) {
          _parsedForWhom = _schoolFeeDraft!.studentName;
          _parsedCategory = 'Education';
          _amountController.text = _schoolFeeDraft!.grandTotal.toStringAsFixed(0);
        }
        _isFuel = !isLoan &&
            !_isTransfer &&
            _splitItems.isEmpty &&
            (VoiceTransportParser.isBikeFuelOrMaintenance(result.rawSpokenText) ||
                catLower.contains('fuel') ||
                result.subcategory.toLowerCase().contains('fuel') ||
                catLower.contains('bike'));
        final transport = (isLoan || _isTransfer || _isFuel || _splitItems.isNotEmpty)
            ? null
            : VoiceTransportParser.tryParse(result.rawSpokenText);
        _isTransport = !isLoan &&
            !_isTransfer &&
            !_isFuel &&
            _splitItems.isEmpty &&
            (transport != null || catLower == 'transport');
        if (_isTransfer) {
          _transactionType = transfer?.type ?? TransactionType.withdrawal;
          _parsedPaidBy = transfer?.fromAccount ?? AppConstants.accountPubaliBank;
          _transferToAccount = transfer?.toAccount ?? AppConstants.accountMansurPocket;
          if (transfer != null && transfer.amount > 0) {
            _amountController.text = transfer.amount.toStringAsFixed(0);
          }
          _noteController.text = result.rawSpokenText;
          _fromController.clear();
          _toController.clear();
          _saveRouteAsFavorite = false;
        } else if (_isFuel) {
          _parsedCategory = 'Fuel / Bike';
          _fuelPurpose = VoiceTransportParser.detectFuelPurpose(result.rawSpokenText);
          _isOffice = _fuelPurpose == 'Office';
          _isReimbursable = _fuelPurpose == 'Office';
          _noteController.text = result.rawSpokenText;
          _fromController.clear();
          _toController.clear();
          _saveRouteAsFavorite = false;
        } else if (_isTransport) {
          _fromController.text = transport?.fromLocation ?? '';
          _toController.text = transport?.toLocation ?? '';
          _transportMode = transport?.mode ?? TransportMode.auto;
          _transportPurpose = transport?.purpose ?? 'Personal';
          _saveRouteAsFavorite = _fromController.text.isNotEmpty && _toController.text.isNotEmpty;
          if (transport != null && result.amount <= 0 && transport.fare > 0) {
            _amountController.text = transport.fare.toStringAsFixed(0);
          }
          _parsedPaidBy = transport?.paidBy ?? result.paidBy;
          final parsedDate = VoiceTransportParser.extractDate(result.rawSpokenText);
          if (parsedDate != null) _selectedDate = parsedDate;
          _noteController.text = result.rawSpokenText;
        } else {
          _fromController.clear();
          _toController.clear();
          _saveRouteAsFavorite = false;
          if (!isLoan && _splitItems.isEmpty && _VoiceEntrySheetState._isOpeningBalancePhrase(result.rawSpokenText, category: result.category)) {
            _transactionType = TransactionType.openingBalance;
            _parsedCategory = 'Opening Balance (আগের জের)';
            _isOffice = false;
            _isReimbursable = false;
            final acc = _VoiceEntrySheetState._detectAccountName(result.rawSpokenText);
            if (acc != null) _parsedPaidBy = acc;
          } else if (!isLoan && _splitItems.isEmpty && CharityCalculator.isCharityPhrase(result.rawSpokenText)) {
            _parsedCategory = CharityCalculator.categoryName;
            _parsedForWhom = CharityCalculator.detectPurpose(result.rawSpokenText);
            _isOffice = false;
            _isReimbursable = false;
            if (result.amount <= 0 && _qtyController.text.trim().isNotEmpty) {
              _parsedPaidBy = CharityCalculator.inKindSource;
            }
            _noteController.text = CharityCalculator.buildCharityItemTitle(result.rawSpokenText);
          } else if (!isLoan && _schoolFeeDraft == null && VoiceOfficeRefundParser.isFutureReimbursablePhrase(result.rawSpokenText)) {
            _isOffice = true;
            _parsedForWhom = 'Office';
            _isReimbursable = true;
            _matchedReimbursementId = null;
            if (_transactionType == TransactionType.reimbursement || _transactionType == TransactionType.income) {
              _transactionType = _parsedPaidBy.toLowerCase().contains('card')
                  ? TransactionType.creditCardPurchase
                  : TransactionType.expense;
            }
          } else if (!isLoan && _schoolFeeDraft == null && VoiceOfficeRefundParser.isOfficeRefundPhrase(result.rawSpokenText)) {
            _splitItems = [];
            _transactionType = TransactionType.reimbursement;
            _isOffice = true;
            _isReimbursable = false;
            _parsedForWhom = finance.settings.activeUser;
            _parsedCategory = 'Office Reimbursement';
            final extractedAmt = VoiceOfficeRefundParser.extractReceivedAmount(result.rawSpokenText);
            final effectiveAmt = extractedAmt > 0 ? extractedAmt : result.amount;
            if (extractedAmt > 0) {
              _amountController.text = extractedAmt % 1 == 0 ? extractedAmt.toInt().toString() : extractedAmt.toString();
            }
            final allTxs = finance.getAllTransactions();
            final matched = VoiceOfficeRefundParser.findBestPendingClaim(
              result.rawSpokenText,
              effectiveAmt,
              allTxs,
            );
            final pendingList = allTxs.where((t) => t.isReimbursable && t.pendingReimbursementAmount > 0).toList();
            if (matched != null) {
              _matchedReimbursementId = matched.id;
              if (effectiveAmt <= 0) {
                _amountController.text = matched.pendingReimbursementAmount.toStringAsFixed(0);
              }
              _noteController.text = matched.item ?? 'Office Reimbursement';
            } else if (pendingList.length >= 2) {
              _matchedReimbursementId = VoiceOfficeRefundParser.settleAllSentinel;
            } else {
              _matchedReimbursementId = null;
            }
          } else {
            _matchedReimbursementId = null;
          }
        }

        // Apply any previously learned user voice corrections automatically!
        final learningDomain =
            _transactionType == TransactionType.income ? 'income' : 'expense';
        final aiSnap = <String, String?>{
          'category': _parsedCategory,
          'forWhom': _parsedForWhom,
          'paidBy': _parsedPaidBy,
          'transportFrom': _fromController.text.trim(),
          'transportTo': _toController.text.trim(),
        };
        final overrides = VoiceLearningService.instance.findLearnedOverrides(
          domain: learningDomain,
          spokenTranscript: result.rawSpokenText,
          aiPredicted: aiSnap,
        );
        if (overrides.containsKey('category') && overrides['category']!.isNotEmpty) {
          _parsedCategory = overrides['category']!;
        }
        if (overrides.containsKey('forWhom') && overrides['forWhom']!.isNotEmpty) {
          _parsedForWhom = overrides['forWhom']!;
          _isOffice = _parsedForWhom == 'Office';
        }
        if (overrides.containsKey('paidBy') && overrides['paidBy']!.isNotEmpty) {
          _parsedPaidBy = overrides['paidBy']!;
        }
        if (overrides.containsKey('transportFrom') && overrides['transportFrom']!.isNotEmpty) {
          _fromController.text = overrides['transportFrom']!;
        }
        if (overrides.containsKey('transportTo') && overrides['transportTo']!.isNotEmpty) {
          _toController.text = overrides['transportTo']!;
        }
        _voiceLearningTranscript = result.rawSpokenText;
        _voiceLearningAiSnapshot = {
          'category': _parsedCategory,
          'forWhom': _parsedForWhom,
          'paidBy': _parsedPaidBy,
          'transportFrom': _fromController.text.trim(),
          'transportTo': _toController.text.trim(),
        };
      });
    }
  }

}
