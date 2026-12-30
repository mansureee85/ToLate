part of 'voice_entry_sheet.dart';

extension _VoiceEntryAudioParse on _VoiceEntrySheetState {
  Future<void> _toggleRecording() async {
    if (_isProcessingAudio) return;

    if (_isRecording) {
      // STOP RECORDING
      try {
        _animController.stop();
        _animController.reset();

        final path = await _audioRecorder.stop();
        _update(() {
          _isRecording = false;
        });

        if (path != null && path.isNotEmpty) {
          await _processRecordedAudio(File(path));
        }
      } catch (e) {
        _update(() {
          _isRecording = false;
          _statusMessage = 'Recording stop error: $e';
        });
      }
    } else {
      // START RECORDING
      try {
        final hasPermission = await _audioRecorder.hasPermission();
        if (!hasPermission) {
          _update(() {
            _statusMessage = 'Microphone permission not granted. Please allow microphone permission in settings.';
          });
          return;
        }

        final tempDir = await getTemporaryDirectory();
        final filePath = '${tempDir.path}/voice_entry_${DateTime.now().millisecondsSinceEpoch}.m4a';

        await _audioRecorder.start(
          const RecordConfig(
            encoder: AudioEncoder.aacLc,
            bitRate: 128000,
            sampleRate: 44100,
          ),
          path: filePath,
        );

        _animController.repeat(reverse: true);
        _update(() {
          _isRecording = true;
          _statusMessage = 'কথা শুনছি... কথা শেষ হলে আবার মাইকে ট্যাপ করুন।';
        });
      } catch (e) {
        _update(() {
          _isRecording = false;
          _statusMessage = 'Failed to start recording: $e';
        });
      }
    }
  }

  /// Process recorded audio file through Gemini Cloud AI Multimodal Engine
  Future<void> _processRecordedAudio(File audioFile) async {
    _update(() {
      _isProcessingAudio = true;
      _statusMessage = 'Gemini AI আপনার কথা শুনছে ও বিশ্লেষণ করছে...';
    });

    final finance = context.read<FinanceProvider>();
    final accounts = finance.accounts.map((a) => a.name).toList();
    final cards = finance.creditCards.map((c) => c.name).toList();
    final allPayMethods = [...accounts, ...cards];
    final memberNames = finance.familyMembers.map((m) => m.name).toList();

    VoiceParsedResult? result;
    List<VoiceSplitItem> detectedSplits = [];

    try {
      final geminiResult = await GeminiAiService.parseAudioDirectly(
        audioFile: audioFile,
        familyMembers: memberNames,
        availableAccounts: allPayMethods,
      );

      if (geminiResult != null) {
        final transcription = geminiResult['transcription']?.toString() ?? '';
        if (mounted && VoiceCommandRouter.tryHandle(context, finance, transcription)) {
          return;
        }
        detectedSplits = VoiceSplitParser.parseFromGeminiJson(geminiResult['splits'], rawText: transcription);
        final amt = (geminiResult['amount'] is num) ? (geminiResult['amount'] as num).toDouble() : 0.0;
        final forWhom = geminiResult['forWhom']?.toString() ?? 'Family';
        final isOffice = geminiResult['isOffice'] == true || forWhom == 'Office';
        final isIncome = geminiResult['isIncome'] == true;
        final isReimbursable = geminiResult['isReimbursable'] == true;
        final cat = geminiResult['category']?.toString() ?? 'Grocery';
        final subcat = geminiResult['subcategory']?.toString() ?? (isOffice ? 'Office Purchase' : 'General');
        final item = geminiResult['item']?.toString() ?? transcription;
        final paidBy = geminiResult['paidBy']?.toString() ?? AppConstants.accountMansurPocket;

        final isCard = paidBy.contains('Credit Card') || paidBy.contains('Card');

        _inputController.text = transcription;

        final benefitOverride = VoiceCardBenefitParser.tryParse(
          rawText: transcription,
          date: DateTime.now(),
        );
        final loanOverride = benefitOverride ??
            VoiceLoanParser.tryParse(
              rawText: transcription,
              date: DateTime.now(),
            );
        if (loanOverride != null) {
          result = loanOverride.amount > 0 ? loanOverride : loanOverride.copyWith(amount: amt);
        } else {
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
            rawSpokenText: transcription,
            detectedReason: 'Google Gemini Multimodal Audio দ্বারা সরাসরি নির্ভুল শনাক্তকৃত',
          );
        }
      }
    } catch (_) {}

    if (mounted) {
      _update(() {
        _isProcessingAudio = false;
        if (result != null) {
          _isParsed = true;
          _lastParsedResult = result;
          final spokenDate = VoiceTransportParser.extractDate(result.rawSpokenText);
          _selectedDate = spokenDate ?? result.date;
          final qtyParsed = VoiceQuantityParser.extract(result.rawSpokenText);
          _qtyController.text = qtyParsed.quantity != null
              ? (qtyParsed.quantity == qtyParsed.quantity!.roundToDouble()
                  ? qtyParsed.quantity!.toStringAsFixed(0)
                  : qtyParsed.quantity.toString())
              : '';
          _parsedUnit = qtyParsed.unit ?? 'kg';
          if (result.transactionType == TransactionType.loanTaken && result.category == 'Credit Card Loan') {
            final cardSplit = VoiceLoanParser.extractCardDueSplit(result.rawSpokenText);
            if (cardSplit.cashAdvance > 0) _amountController.text = cardSplit.cashAdvance.toStringAsFixed(0);
            _cardPurchaseController.text = cardSplit.purchase > 0 ? cardSplit.purchase.toStringAsFixed(0) : '';
          } else {
            _cardPurchaseController.clear();
          }
          _parsedForWhom = VoiceSchoolFeeParser.detectStudentName(result.rawSpokenText) ?? result.forWhom;
          _parsedCategory = result.category;
          _parsedPaidBy = (result.transactionType == TransactionType.creditCardPayment && result.paidBy == 'Reward Points')
              ? 'Reward Points'
              : (result.receivedTo ??
                  (result.transactionType == TransactionType.expense &&
                          !result.paidBy.toLowerCase().contains('card') &&
                          VoiceTransportParser.isGenericCreditCardPhrase(result.rawSpokenText)
                      ? (VoiceTransportParser.detectCreditCardAccount(result.rawSpokenText) ?? result.paidBy)
                      : result.paidBy));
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
          _eventController.text = standaloneEv ?? (EventExpenseCalculator.detectEventFromVoice(result.rawSpokenText) ?? '');
          _noteController.text = _parsedCategory == 'Credit Card Reward'
              ? 'Reward Points Redeem'
              : ((_transactionType == TransactionType.loanTaken ||
                      _transactionType == TransactionType.loanGiven ||
                      _transactionType == TransactionType.loanReceived ||
                      _transactionType == TransactionType.loanRepayment)
                  ? VoiceLoanReasonExtractor.extract(result.rawSpokenText)
                  : result.item);
          _applyLearnedMemoryIfMatched(result.rawSpokenText, result.item);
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
        final localSplits = detectedSplits.length >= 2
            ? detectedSplits
            : VoiceSplitParser.tryParseLocal(result.rawSpokenText);
        final rawSplits = (isLoan || _isTransfer)
            ? <VoiceSplitItem>[]
            : (localSplits.length >= 2
                ? localSplits
                : VoiceSplitParser.detectEqualMemberSplit(
                    result.rawSpokenText,
                    totalAmount: result.amount,
                    item: result.item,
                    category: result.category,
                    paidBy: _parsedPaidBy,
                  ));
        _schoolFeeDraft = (isLoan || _isTransfer)
            ? null
            : VoiceSchoolFeeParser.tryParse(
                result.rawSpokenText,
                result.amount,
                _selectedDate,
                splits: rawSplits,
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
          final fallbackRoute = (transport == null ||
                  (transport.fromLocation.isEmpty && transport.toLocation.isEmpty))
              ? VoiceTransportParser.extractRoute(result.rawSpokenText)
              : null;
          _fromController.text = (transport?.fromLocation.isNotEmpty ?? false)
              ? transport!.fromLocation
              : (fallbackRoute?.from ?? '');
          _toController.text = (transport?.toLocation.isNotEmpty ?? false)
              ? transport!.toLocation
              : (fallbackRoute?.to ?? '');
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
        _statusMessage = 'সফলভাবে শনাক্ত হয়েছে!';
        _tryRedirectToPremiumTrackerSheet(result.rawSpokenText);
        } else {
          final err = GeminiAiService.lastAudioError;
          _statusMessage = (err != null && err.isNotEmpty)
              ? 'ভয়েস প্রসেস হয়নি: $err'
              : 'অডিও স্পষ্ট বোঝা যায়নি। অনুগ্রহ করে আবার বলুন বা নিচে লিখে চেক করুন।';
        }
      });
      try {
        if (await audioFile.exists()) await audioFile.delete();
      } catch (_) {}
    }
  }

  /// Text-based AI Parsing fallback or manual parsing
}
