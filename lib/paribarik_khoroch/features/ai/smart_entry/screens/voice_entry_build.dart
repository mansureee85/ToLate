part of 'voice_entry_sheet.dart';

extension _VoiceEntryBuild on _VoiceEntrySheetState {
  Widget _buildVoiceSheet(BuildContext context) {
    final finance = context.watch<FinanceProvider>();
    final isSarminUser = AppConstants.isSarminLockedBuild ||
        finance.settings.activeUser.toLowerCase().contains('sarmin') ||
        finance.settings.activeUser.toLowerCase().contains('sharmin');
    if (isSarminUser && _parsedPaidBy != AppConstants.accountSarminMoney && _parsedPaidBy != CharityCalculator.inKindSource) {
      _parsedPaidBy = AppConstants.accountSarminMoney;
    }
    if (isSarminUser) {
      for (final s in _splitItems) {
        s.paidBy = AppConstants.accountSarminMoney;
      }
    }
    final allPayOptions = isSarminUser
        ? <String>[AppConstants.accountSarminMoney]
        : finance.getActivePaymentOptions(includeCards: true);

    final allMemberOptions = <String>{
      'Family',
      'Office',
      ...finance.familyMembers.map((m) => m.name),
    }.toList();

    return Material(
      color: Colors.transparent,
      child: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        padding: EdgeInsets.only(
          left: 16,
          right: 16,
          top: MediaQuery.of(context).padding.top + 14,
          bottom: MediaQuery.of(context).viewInsets.bottom + 20,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Icon(
                        widget.manualMode ? Icons.edit_note : Icons.mic,
                        color: widget.manualMode ? const Color(0xFF00796B) : Colors.deepOrange,
                        size: 24,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        widget.manualMode ? 'খরচ লিখুন (Manual Expense)' : 'AI Voice Entry (স্মার্ট ভয়েস এন্ট্রি)',
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                      ),
                    ],
                  ),
                  IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(context)),
                ],
              ),
              const SizedBox(height: 12),

              if (!widget.manualMode) ...[
              // Animated Mic Center
              Center(
                child: Column(
                  children: [
                    GestureDetector(
                      onTap: _toggleRecording,
                      child: ScaleTransition(
                        scale: _pulseAnimation,
                        child: Container(
                          width: 76,
                          height: 76,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: _isRecording ? Colors.red.shade600 : Colors.deepOrange,
                            boxShadow: [
                              BoxShadow(
                                color: (_isRecording ? Colors.red : Colors.deepOrange).withValues(alpha: 0.35),
                                blurRadius: 16,
                                spreadRadius: _isRecording ? 6 : 2,
                              ),
                            ],
                          ),
                          child: Icon(
                            _isRecording ? Icons.stop : Icons.mic,
                            color: Colors.white,
                            size: 38,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      _isRecording
                          ? 'Recording... Tap to Finish (কথা শেষ হলে চাপুন)'
                          : (_isProcessingAudio ? 'Gemini AI প্রসেস করছে...' : 'Tap to Speak (কথা বলতে চাপুন)'),
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                        color: _isRecording ? Colors.red.shade800 : Colors.deepOrange.shade900,
                      ),
                    ),
                    if (_isRecording) ...[
                      const SizedBox(height: 4),
                      Text(
                        'স্বাভাবিকভাবে কথা বলুন (যতক্ষণ ইচ্ছা)',
                        style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
                        textAlign: TextAlign.center,
                      ),
                    ],
                    if (_statusMessage.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(
                        _statusMessage,
                        style: TextStyle(
                          fontSize: 12,
                          color: _statusMessage.contains('error') || _statusMessage.contains('Error')
                              ? Colors.red.shade700
                              : Colors.blueGrey.shade800,
                          fontWeight: FontWeight.w500,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Input TextField (auto-expands to show full spoken text)
              TextField(
                controller: _inputController,
                minLines: 2,
                maxLines: 6,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) {
                  if (_inputController.text.trim().isNotEmpty && !_isProcessingAudio) {
                    _parseText();
                  }
                },
                decoration: InputDecoration(
                  labelText: 'Recognized or Typed Text',
                  suffixIcon: _inputController.text.isNotEmpty
                      ? Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              tooltip: 'Analyze',
                              icon: _isProcessingAudio
                                  ? const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(strokeWidth: 2),
                                    )
                                  : const Icon(Icons.arrow_forward_rounded, color: Colors.deepOrange),
                              onPressed: _isProcessingAudio ? null : _parseText,
                            ),
                            IconButton(
                              icon: const Icon(Icons.clear),
                              onPressed: () {
                                _update(() {
                                  _inputController.clear();
                                  _isParsed = false;
                                });
                              },
                            ),
                          ],
                        )
                      : null,
                ),
                onChanged: (_) => _update(() {}),
              ),
              ],

              if (_isParsed) ...[
                if (!widget.manualMode) ...[
                  const SizedBox(height: 14),
                  const Row(
                    children: [
                      Icon(Icons.tune, size: 20, color: AppColors.primary),
                      SizedBox(width: 8),
                      Text(
                        'Extracted Data (Review & Edit before saving):',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                ],

                if (_isStandaloneEventCreation)
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.indigo.shade50,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: Colors.indigo.shade200),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.event_available, color: Colors.indigo.shade700, size: 22),
                            const SizedBox(width: 8),
                            Text(
                              'নতুন ইভেন্ট তৈরি করুন',
                              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Colors.indigo.shade900),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _eventController,
                          decoration: const InputDecoration(
                            labelText: 'ইভেন্টের নাম',
                            prefixIcon: Icon(Icons.event_note, size: 18),
                            filled: true,
                            fillColor: Colors.white,
                            border: OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'সেভ করলে এই ইভেন্টটি ইভেন্ট লিস্টে এবং পরবর্তীতে সব খরচের ইভেন্ট ড্রপডাউনে চলে আসবে।',
                          style: TextStyle(fontSize: 11.5, color: Colors.indigo.shade700),
                        ),
                      ],
                    ),
                  )
                else if (_farmingDraft != null)
                  VoiceFarmingCard(
                    draft: _farmingDraft!,
                    cropOptions: OfficeFarmingCalculator.allCropNames(
                      finance.getAllTransactions(),
                      finance.settings.customItems,
                    ),
                    expenseTypeOptions: OfficeFarmingCalculator.allExpenseTypes(
                      finance.settings.customItems,
                    ),
                    payOptions: allPayOptions,
                    selectedDate: _selectedDate,
                    onDateChanged: (d) => _update(() => _selectedDate = d),
                    onChanged: (u) => _update(() {
                      _farmingDraft = u;
                      _parsedPaidBy = u.paidBy;
                      _amountController.text = u.amount.toStringAsFixed(0);
                    }),
                  )
                else if (_officeMealDraft != null)
                  VoiceOfficeMealCard(
                    draft: _officeMealDraft!,
                    payOptions: allPayOptions,
                    selectedDate: _selectedDate,
                    onDateChanged: (d) => _update(() => _selectedDate = d),
                    previousMonthPaid: () {
                      final mKey = DateFormatter.getMonthKey(_selectedDate);
                      final fromRecords = finance.mealRecords
                          .where((m) => m.monthKey == mKey)
                          .fold(0.0, (s, m) => s + m.amountPaid);
                      final fromTxs = finance
                          .getTransactions(monthKey: mKey)
                          .where((t) =>
                              (t.type == TransactionType.expense || t.type == TransactionType.creditCardPurchase) &&
                              (t.category == 'Office Meal' ||
                                  t.subcategory == 'Meal Bazar' ||
                                  t.subcategory == 'Office Meal Bazar' ||
                                  t.subcategory == 'Office Meal Payment'))
                          .fold(0.0, (s, t) => s + t.amount);
                      return fromTxs > fromRecords ? fromTxs : fromRecords;
                    }(),
                    onChanged: (updated) {
                      _update(() {
                        _officeMealDraft = updated;
                        _parsedPaidBy = updated.paidBy;
                        _amountController.text = updated.amountPaid.toStringAsFixed(0);
                      });
                    },
                  )
                else if (_splitItems.length >= 2 && VoiceSplitParser.isMemberSplit(_splitItems))
                  VoiceSplitReviewCard(
                    splits: _splitItems,
                    memberOptions: allMemberOptions,
                    payOptions: allPayOptions,
                    category: _parsedCategory,
                    paidBy: _parsedPaidBy,
                    onCategoryChanged: (val) => _parsedCategory = val,
                    onPaidByChanged: (val) => _update(() => _parsedPaidBy = val),
                    onChanged: () => _update(() {}),
                  )
                else if (_splitItems.length >= 2) ...[
                  if (_isOffice || _selectedColleagues.isNotEmpty) ...[
                    OfficeColleaguesSelector(
                      selected: _selectedColleagues,
                      onChanged: (list) => _update(() => _selectedColleagues = list),
                    ),
                    const SizedBox(height: 12),
                  ],
                  VoiceShoppingListCard(
                    items: _splitItems,
                    memberOptions: allMemberOptions,
                    payOptions: allPayOptions,
                    defaultCategory: _parsedCategory,
                    defaultPaidBy: _parsedPaidBy,
                    selectedDate: _selectedDate,
                    onDateChanged: (d) => _update(() => _selectedDate = d),
                    onChanged: () => _update(() {}),
                  ),
                ]
                else if (_transactionType == TransactionType.loanTaken ||
                    _transactionType == TransactionType.loanGiven ||
                    _transactionType == TransactionType.loanReceived ||
                    _transactionType == TransactionType.loanRepayment ||
                    _transactionType == TransactionType.creditCardPayment)
                  VoiceLoanReviewCard(
                    transactionType: _transactionType,
                    amountController: _amountController,
                    purchaseAmountController: _cardPurchaseController,
                    partialPaidController: _partialPaidController,
                    totalInstallmentsController: _totalInstController,
                    paidInstallmentsController: _paidInstController,
                    lenderController: _lenderController,
                    installmentController: _installmentController,
                    noteController: _noteController,
                    selectedDate: _selectedDate,
                    onDateChanged: (d) => _update(() => _selectedDate = d),
                    partialPaymentDate: _partialPaymentDate,
                    onPartialPaymentDateChanged: (d) => _update(() => _partialPaymentDate = d),
                    loanType: _parsedCategory,
                    accountOption: _parsedPaidBy,
                    accountOptions: finance.accounts.map((a) => a.name).toList(),
                    onLoanTypeChanged: (val) => _update(() => _parsedCategory = val),
                    onAccountChanged: (val) => _update(() => _parsedPaidBy = val),
                  )
                else if (_isTransfer)
                  VoiceTransferReviewCard(
                    type: _transactionType,
                    amountController: _amountController,
                    noteController: _noteController,
                    selectedDate: _selectedDate,
                    onDateChanged: (d) => _update(() => _selectedDate = d),
                    fromAccount: _parsedPaidBy,
                    toAccount: _transferToAccount,
                    accountOptions: finance.accounts.map((a) => a.name).toList(),
                    onFromChanged: (val) => _update(() => _parsedPaidBy = val),
                    onToChanged: (val) => _update(() => _transferToAccount = val),
                  )
                else if (_isFuel)
                  VoiceFuelReviewCard(
                    amountController: _amountController,
                    qtyController: _qtyController,
                    noteController: _noteController,
                    selectedDate: _selectedDate,
                    onDateChanged: (d) => _update(() => _selectedDate = d),
                    purpose: _fuelPurpose,
                    paidBy: _parsedPaidBy,
                    payOptions: allPayOptions,
                    isReimbursable: _isReimbursable,
                    onPurposeChanged: (val) {
                      _update(() {
                        _fuelPurpose = val;
                        _isOffice = (val == 'Office');
                        _isReimbursable = (val == 'Office');
                      });
                    },
                    onPaidByChanged: (val) => _update(() => _parsedPaidBy = val),
                    onReimbursableChanged: (val) => _update(() => _isReimbursable = val),
                  )
                else if (_isTransport)
                  VoiceTransportReviewCard(
                    fareController: _amountController,
                    fromController: _fromController,
                    toController: _toController,
                    noteController: _noteController,
                    customModeController: _customTransportModeController,
                    customPurposeController: _customTransportPurposeController,
                    selectedDate: _selectedDate,
                    onDateChanged: (d) => _update(() => _selectedDate = d),
                    mode: _transportMode,
                    customModeLabel: _customTransportModeLabel,
                    purpose: _transportPurpose,
                    forWhom: _parsedForWhom,
                    memberOptions: allMemberOptions,
                    paidBy: _parsedPaidBy,
                    accountOptions: allPayOptions,
                    saveAsFavorite: _saveRouteAsFavorite,
                    isReimbursable: _isReimbursable,
                    onModeChanged: (val) => _update(() => _transportMode = val),
                    onCustomModeSelected: (label) => _update(() {
                      _customTransportModeLabel = label;
                      if (label != null && label.isNotEmpty) _customTransportModeController.clear();
                    }),
                    onPurposeChanged: (val) {
                      _update(() {
                        _transportPurpose = val;
                        _isOffice = (val == 'Office');
                        if (val == 'Office') {
                          _parsedForWhom = 'Office';
                        } else if (val == 'Family') {
                          _parsedForWhom = 'Family';
                        } else if (_parsedForWhom == 'Office') {
                          _parsedForWhom = finance.settings.activeUser;
                        }
                      });
                    },
                    onForWhomChanged: (val) => _update(() => _parsedForWhom = val),
                    onPaidByChanged: (val) => _update(() => _parsedPaidBy = val),
                    onFavoriteChanged: (val) => _update(() => _saveRouteAsFavorite = val),
                    onReimbursableChanged: (val) => _update(() => _isReimbursable = val),
                  )
                else
                  Builder(
                    builder: (_) {
                      final isIncoming = _transactionType == TransactionType.income ||
                          _transactionType == TransactionType.reimbursement ||
                          _transactionType == TransactionType.openingBalance;
                      return Card(
                        elevation: 2,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (_schoolFeeDraft != null)
                                VoiceSchoolFeeCard(
                                  draft: _schoolFeeDraft!,
                                  referenceDate: _selectedDate,
                                  onChanged: (updated) {
                                    _update(() {
                                      _schoolFeeDraft = updated;
                                      _parsedForWhom = updated.studentName;
                                      _amountController.text = updated.grandTotal.toStringAsFixed(0);
                                    });
                                  },
                                ),
                              // Amount Field
                              TextField(
                                controller: _amountController,
                                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                decoration: const InputDecoration(
                                  labelText: 'Amount (টাকার পরিমাণ ৳)',
                                  prefixText: '৳ ',
                                  border: OutlineInputBorder(),
                                ),
                              ),
                              const SizedBox(height: 14),

                              // Date Picker Field
                              InkWell(
                                onTap: () async {
                                  final picked = await showDatePicker(
                                    context: context,
                                    initialDate: _selectedDate,
                                    firstDate: DateTime(2020),
                                    lastDate: DateTime.now().add(const Duration(days: 365)),
                                  );
                                  if (picked != null) _update(() => _selectedDate = picked);
                                },
                                child: InputDecorator(
                                  decoration: const InputDecoration(
                                    labelText: 'তারিখ (Date)',
                                    prefixIcon: Icon(Icons.calendar_today, size: 18),
                                    border: OutlineInputBorder(),
                                  ),
                                  child: Text(
                                    DateFormatter.formatShortDate(_selectedDate),
                                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 14),

                              // Opening Balance info banner
                              if (_transactionType == TransactionType.openingBalance) ...[
                                Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: Colors.indigo.shade50,
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(color: Colors.indigo.shade200),
                                  ),
                                  child: const Row(
                                    children: [
                                      Icon(Icons.account_balance, size: 18, color: Colors.indigo),
                                      SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          'আগের জের (Opening Balance): এটি শুধু অ্যাকাউন্ট ব্যালেন্সে যোগ হবে, এই মাসের Income-এ যোগ হবে না।',
                                          style: TextStyle(fontSize: 11.5, color: Colors.indigo, fontWeight: FontWeight.w500),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 14),
                              ],

                              // Income vs Office Reimbursement Toggle (for incoming Office money like TA/DA)
                              if (isIncoming && _isOffice) ...[
                                const Text('জমার ধরন বেছে নিন:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                                const SizedBox(height: 6),
                                Wrap(
                                  spacing: 8,
                                  children: [
                                    ChoiceChip(
                                      label: const Text('সাধারণ আয় (Income / TA-DA)', style: TextStyle(fontSize: 12)),
                                      selected: _transactionType == TransactionType.income,
                                      onSelected: (_) => _update(() => _transactionType = TransactionType.income),
                                    ),
                                    ChoiceChip(
                                      label: const Text('অফিস রিফান্ড (Reimbursement)', style: TextStyle(fontSize: 12)),
                                      selected: _transactionType == TransactionType.reimbursement,
                                      onSelected: (_) => _update(() => _transactionType = TransactionType.reimbursement),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 14),
                              ],

                              // Pending Office Reimbursement Claim Selector
                              if (_transactionType == TransactionType.reimbursement) ...[
                                Builder(builder: (_) {
                                  final pendingClaims = finance
                                      .getAllTransactions()
                                      .where((t) => t.isReimbursable && t.pendingReimbursementAmount > 0)
                                      .toList();
                                  if (pendingClaims.isEmpty) return const SizedBox.shrink();
                                  final totalPending = pendingClaims.fold(0.0, (s, c) => s + c.pendingReimbursementAmount);
                                  final validIds = {
                                    ...pendingClaims.map((c) => c.id),
                                    if (pendingClaims.length >= 2) VoiceOfficeRefundParser.settleAllSentinel,
                                  };
                                  final safeId = (_matchedReimbursementId != null && validIds.contains(_matchedReimbursementId))
                                      ? _matchedReimbursementId
                                      : null;
                                  return Padding(
                                    padding: const EdgeInsets.only(bottom: 14),
                                    child: DropdownButtonFormField<String?>(
                                      value: safeId,
                                      isExpanded: true,
                                      decoration: const InputDecoration(
                                        labelText: 'কোন অফিস ক্লেইম সেটেল হবে? (Pending Claim)',
                                        prefixIcon: Icon(Icons.assignment_turned_in_outlined, size: 18, color: Color(0xFF00897B)),
                                        border: OutlineInputBorder(),
                                      ),
                                      items: [
                                        if (pendingClaims.length >= 2)
                                          DropdownMenuItem<String?>(
                                            value: VoiceOfficeRefundParser.settleAllSentinel,
                                            child: Text(
                                              'সব পেন্ডিং ক্লেইম থেকে সমন্বয় (মোট বকেয়া ৳${totalPending.toStringAsFixed(0)})',
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                        const DropdownMenuItem<String?>(
                                          value: null,
                                          child: Text('কোনো নির্দিষ্ট ক্লেইম নয় (সাধারণ রিফান্ড)', overflow: TextOverflow.ellipsis),
                                        ),
                                        ...pendingClaims.map((c) => DropdownMenuItem<String?>(
                                              value: c.id,
                                              child: Text(
                                                '${c.item ?? c.category ?? 'Office'} (বকেয়া ৳${c.pendingReimbursementAmount.toStringAsFixed(0)})',
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            )),
                                      ],
                                      onChanged: (v) {
                                        _update(() {
                                          _matchedReimbursementId = v;
                                          if (v != null && v != VoiceOfficeRefundParser.settleAllSentinel) {
                                            final c = pendingClaims.firstWhere((x) => x.id == v);
                                            if ((double.tryParse(_amountController.text.trim()) ?? 0) <= 0) {
                                              _amountController.text = c.pendingReimbursementAmount.toStringAsFixed(0);
                                            }
                                            _noteController.text = c.item ?? 'Office Reimbursement';
                                          }
                                        });
                                      },
                                    ),
                                  );
                                }),
                              ],

                              // For Whom / Sector Dropdown (with custom Other/Add New persistence)
                              Builder(builder: (_) {
                                final isCharity = _parsedCategory == CharityCalculator.categoryName;
                                final prefix = isCharity ? 'charity_purpose:' : 'member:';
                                final baseList = isCharity ? CharityCalculator.purposes : allMemberOptions;
                                final savedList = CustomDropdownHelper.options(finance, prefix, baseList, otherLabel: '__none__');
                                final sectorOptions = <String>[
                                  ...savedList,
                                  if (_parsedForWhom.trim().isNotEmpty && !savedList.contains(_parsedForWhom))
                                    _parsedForWhom,
                                  CustomDropdownHelper.addNewOption,
                                ];
                                final safeSector = sectorOptions.contains(_parsedForWhom) ? _parsedForWhom : sectorOptions.first;
                                return DropdownButtonFormField<String>(
                                  value: safeSector,
                                  isExpanded: true,
                                  decoration: InputDecoration(
                                    labelText: isCharity ? 'দানের খাত (Charity Purpose)' : 'For Whom / খাত',
                                    border: const OutlineInputBorder(),
                                  ),
                                  items: sectorOptions.map((m) {
                                    final isAdd = m == CustomDropdownHelper.addNewOption;
                                    return DropdownMenuItem(
                                      value: m,
                                      child: Row(
                                        children: [
                                          if (m == 'Office') ...[
                                            const Icon(Icons.business, size: 18, color: Color(0xFF00897B)),
                                            const SizedBox(width: 6),
                                          ] else if (isAdd) ...[
                                            const Icon(Icons.add_circle_outline, size: 17, color: Colors.indigo),
                                            const SizedBox(width: 6),
                                          ],
                                          Expanded(
                                            child: Text(
                                              m,
                                              overflow: TextOverflow.ellipsis,
                                              style: isAdd ? const TextStyle(color: Colors.indigo, fontWeight: FontWeight.w600) : null,
                                            ),
                                          ),
                                        ],
                                      ),
                                    );
                                  }).toList(),
                                  onChanged: (val) async {
                                    if (val == null) return;
                                    if (val == CustomDropdownHelper.addNewOption) {
                                      final added = await CustomDropdownHelper.promptAndSave(
                                        context,
                                        finance,
                                        prefix: prefix,
                                        title: isCharity ? 'নতুন দানের খাত লিখুন' : 'নতুন নাম / খাত লিখুন',
                                        hint: isCharity ? 'যেমন: এতিমখানা' : 'যেমন: বড় আপা, মামা',
                                      );
                                      if (added != null && mounted) {
                                        _update(() {
                                          _parsedForWhom = added;
                                          _isOffice = false;
                                        });
                                      }
                                      return;
                                    }
                                    _update(() {
                                      _parsedForWhom = val;
                                      _isOffice = (val == 'Office');
                                    });
                                  },
                                );
                              }),
                              const SizedBox(height: 14),

                              // Category Dropdown (with custom Other persistence)
                              Builder(builder: (_) {
                                final baseCats = CustomDropdownHelper.options(finance, 'cat:', OfficeColleagues.voiceCategories);
                                final cats = <String>[
                                  ...baseCats,
                                  if (_parsedCategory.trim().isNotEmpty && !baseCats.contains(_parsedCategory))
                                    _parsedCategory,
                                ];
                                final safeCat = cats.contains(_parsedCategory) ? _parsedCategory : cats.first;
                                return Column(
                                  children: [
                                    DropdownButtonFormField<String>(
                                      value: safeCat,
                                      isExpanded: true,
                                      decoration: const InputDecoration(
                                        labelText: 'Category / ক্যাটাগরি',
                                        border: OutlineInputBorder(),
                                      ),
                                      items: cats
                                          .map((c) => DropdownMenuItem(value: c, child: Text(c, overflow: TextOverflow.ellipsis)))
                                          .toList(),
                                      onChanged: (val) {
                                        if (val != null) {
                                          _update(() {
                                            _parsedCategory = val;
                                            if (val.startsWith('Office')) {
                                              _isOffice = true;
                                              _parsedForWhom = 'Office';
                                            }
                                          });
                                        }
                                      },
                                    ),
                                    if (safeCat == 'Other') ...[
                                      const SizedBox(height: 10),
                                      TextField(
                                        controller: _customCategoryController,
                                        decoration: const InputDecoration(
                                          labelText: 'নতুন ক্যাটাগরির নাম লিখুন (পরবর্তীতে ড্রপডাউনে আসবে)',
                                          prefixIcon: Icon(Icons.add_circle_outline, size: 19),
                                          border: OutlineInputBorder(),
                                          isDense: true,
                                        ),
                                      ),
                                    ],
                                  ],
                                );
                              }),
                              const SizedBox(height: 14),
                              if (_isOffice && !isIncoming) ...[
                                OfficeColleaguesSelector(
                                  selected: _selectedColleagues,
                                  onChanged: (list) => _update(() => _selectedColleagues = list),
                                ),
                                const SizedBox(height: 14),
                              ],

                              // Account Dropdown (with custom Other/Add New persistence for non-locked builds)
                              Builder(builder: (_) {
                                final isCharity = _parsedCategory == CharityCalculator.categoryName;
                                final basePay = isCharity ? [CharityCalculator.inKindSource, ...allPayOptions] : allPayOptions;
                                final savedPay = isSarminUser
                                    ? basePay
                                    : CustomDropdownHelper.options(finance, 'pay:', basePay, otherLabel: '__none__');
                                final payList = <String>[
                                  ...savedPay,
                                  if (_parsedPaidBy.trim().isNotEmpty && !savedPay.contains(_parsedPaidBy))
                                    _parsedPaidBy,
                                  if (!isSarminUser) CustomDropdownHelper.addNewOption,
                                ];
                                final safePay = payList.contains(_parsedPaidBy) ? _parsedPaidBy : payList.first;
                                return DropdownButtonFormField<String>(
                                  value: safePay,
                                  isExpanded: true,
                                  decoration: InputDecoration(
                                    labelText: isIncoming
                                        ? 'Received To / কোন অ্যাকাউন্টে জমা হলো'
                                        : (isCharity ? 'কোথা থেকে দেওয়া হলো (Source)' : 'Paid By / পেমেন্ট মাধ্যম'),
                                    border: const OutlineInputBorder(),
                                  ),
                                  items: payList.map((p) {
                                    final isAdd = p == CustomDropdownHelper.addNewOption;
                                    return DropdownMenuItem(
                                      value: p,
                                      child: Text(
                                        p,
                                        overflow: TextOverflow.ellipsis,
                                        style: isAdd ? const TextStyle(color: Colors.indigo, fontWeight: FontWeight.w600) : null,
                                      ),
                                    );
                                  }).toList(),
                                  onChanged: (val) async {
                                    if (val == null) return;
                                    if (val == CustomDropdownHelper.addNewOption) {
                                      final added = await CustomDropdownHelper.promptAndSave(
                                        context,
                                        finance,
                                        prefix: 'pay:',
                                        title: 'নতুন পেমেন্ট মাধ্যম লিখুন',
                                        hint: 'যেমন: উপায়, ডচ-বাংলা, ক্যাশ',
                                      );
                                      if (added != null && mounted) {
                                        _update(() => _parsedPaidBy = added);
                                      }
                                      return;
                                    }
                                    _update(() => _parsedPaidBy = val);
                                  },
                                );
                              }),
                              const SizedBox(height: 14),

                              // Quantity & Unit Row (with custom Other/Add New unit persistence)
                              if (!isIncoming && (widget.manualMode || _qtyController.text.trim().isNotEmpty)) ...[
                                Row(
                                  children: [
                                    Expanded(
                                      flex: 3,
                                      child: TextField(
                                        controller: _qtyController,
                                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                        decoration: const InputDecoration(
                                          labelText: 'পরিমাণ (ঐচ্ছিক)',
                                          hintText: 'যেমন: 1.5',
                                          border: OutlineInputBorder(),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      flex: 2,
                                      child: Builder(builder: (_) {
                                        final savedUnits = CustomDropdownHelper.options(
                                          finance,
                                          'unit:',
                                          VoiceQuantityParser.units,
                                          otherLabel: '__none__',
                                        );
                                        final unitList = <String>[
                                          ...savedUnits,
                                          if (_parsedUnit.trim().isNotEmpty && !savedUnits.contains(_parsedUnit))
                                            _parsedUnit,
                                          CustomDropdownHelper.addNewOption,
                                        ];
                                        final safeUnit = unitList.contains(_parsedUnit) ? _parsedUnit : unitList.first;
                                        return DropdownButtonFormField<String>(
                                          value: safeUnit,
                                          isExpanded: true,
                                          decoration: const InputDecoration(
                                            labelText: 'একক',
                                            border: OutlineInputBorder(),
                                          ),
                                          items: unitList.map((u) {
                                            final isAdd = u == CustomDropdownHelper.addNewOption;
                                            return DropdownMenuItem(
                                              value: u,
                                              child: Text(
                                                u,
                                                overflow: TextOverflow.ellipsis,
                                                style: isAdd ? const TextStyle(color: Colors.indigo, fontWeight: FontWeight.w600, fontSize: 12) : null,
                                              ),
                                            );
                                          }).toList(),
                                          onChanged: (v) async {
                                            if (v == null) return;
                                            if (v == CustomDropdownHelper.addNewOption) {
                                              final added = await CustomDropdownHelper.promptAndSave(
                                                context,
                                                finance,
                                                prefix: 'unit:',
                                                title: 'নতুন একক লিখুন',
                                                hint: 'যেমন: বস্তা, হালি, প্যাকেট',
                                              );
                                              if (added != null && mounted) {
                                                _update(() => _parsedUnit = added);
                                              }
                                              return;
                                            }
                                            _update(() => _parsedUnit = v);
                                          },
                                        );
                                      }),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 14),
                              ],

                              // Note Field
                              TextField(
                                controller: _noteController,
                                decoration: const InputDecoration(
                                  labelText: 'Item / Note (বিবরণ)',
                                  border: OutlineInputBorder(),
                                ),
                              ),

                              if (_isOffice && !isIncoming)
                                OfficeReimbursableQuestionBox(
                                  isReimbursable: _isReimbursable,
                                  onChanged: (val) => _update(() => _isReimbursable = val),
                                ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                if (!_isStandaloneEventCreation &&
                    !_isTransfer &&
                    _transactionType != TransactionType.income &&
                    _transactionType != TransactionType.reimbursement &&
                    _transactionType != TransactionType.loanTaken &&
                    _transactionType != TransactionType.loanGiven &&
                    _transactionType != TransactionType.loanReceived &&
                    _transactionType != TransactionType.loanRepayment &&
                    _transactionType != TransactionType.creditCardPayment &&
                    _transactionType != TransactionType.openingBalance) ...[
                  const SizedBox(height: 10),
                  EventNameField(controller: _eventController),
                ],
                if (!_isStandaloneEventCreation)
                ValueListenableBuilder<TextEditingValue>(
                  valueListenable: _amountController,
                  builder: (_, val, _) {
                    if (_splitItems.length >= 2) {
                      final perAccount = <String, double>{};
                      for (final s in _splitItems) {
                        final acc = isSarminUser
                            ? AppConstants.accountSarminMoney
                            : ((s.paidBy != null && s.paidBy!.isNotEmpty) ? s.paidBy! : _parsedPaidBy);
                        perAccount[acc] = (perAccount[acc] ?? 0) + s.amount;
                      }
                      return Column(
                        children: perAccount.entries
                            .map((e) => BalanceImpactPreviewBox(
                                  finance: finance,
                                  sourceName: e.key,
                                  amount: e.value,
                                  isIncoming: false,
                                ))
                            .toList(),
                      );
                    }
                    final parsedAmt = double.tryParse(val.text.trim()) ?? 0.0;
                    final isInc = _transactionType == TransactionType.income ||
                        _transactionType == TransactionType.reimbursement ||
                        _transactionType == TransactionType.openingBalance ||
                        _transactionType == TransactionType.loanReceived ||
                        _transactionType == TransactionType.loanTaken;
                    return Column(
                      children: [
                        if (_transactionType == TransactionType.loanRepayment)
                          LoanRemainingPreviewBox.fromVoice(
                            finance: finance,
                            lenderText: _noteController.text,
                            payAmount: parsedAmt,
                            rawSpokenText: _inputController.text,
                          ),
                        BalanceImpactPreviewBox(
                          finance: finance,
                          sourceName: _parsedPaidBy,
                          amount: parsedAmt,
                          isIncoming: isInc,
                          transferToName: _isTransfer ? _transferToAccount : null,
                        ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 16),

                FilledButton.icon(
                  onPressed: _confirmAndSave,
                  icon: const Icon(Icons.check_circle_outline),
                  label: Text(
                    _isStandaloneEventCreation
                        ? 'ইভেন্ট সেভ করুন (Save Event)'
                        : (_splitItems.length >= 2
                        ? (VoiceSplitParser.isMemberSplit(_splitItems)
                            ? 'Save Split Expenses (${_splitItems.length} জনের নামে সেভ করুন)'
                            : 'সব আইটেম সেভ করুন (${_splitItems.length}টি • ৳${_splitItems.fold(0.0, (s, e) => s + e.amount).toStringAsFixed(0)})')
                        : (_transactionType == TransactionType.loanReceived
                            ? 'Save Repayment Received (পাওনা আদায় সেভ করুন)'
                            : (_transactionType == TransactionType.loanGiven
                            ? 'Save to Receivables (পাওনার ঘরে সেভ করুন)'
                            : (_transactionType == TransactionType.loanTaken
                            ? (_parsedCategory == 'Credit Card Loan'
                                ? 'Save to Credit Card Due (কার্ড লোনে সেভ করুন)'
                                : 'Save to Loans (লোনের ঘরে সেভ করুন)')
                            : (_transactionType == TransactionType.creditCardPayment
                                ? ((_parsedCategory == 'Credit Card Reward' || _parsedPaidBy == 'Reward Points')
                                    ? 'Save Reward Points (রিওয়ার্ড পয়েন্ট সেভ করুন)'
                                    : 'Save Card Payment (কার্ড বিল পরিশোধ সেভ করুন)')
                                : (_transactionType == TransactionType.loanRepayment
                                    ? 'Save Loan Repayment (কিস্তি পরিশোধ সেভ করুন)'
                                    : (_isTransfer
                                        ? 'Save Withdrawal / Transfer (সেভ করুন)'
                                        : (_isFuel
                                            ? 'Save Fuel / Bike Expense (সেভ করুন)'
                                            : (_isTransport
                                                ? 'Save Transport Fare (ভাড়া সেভ করুন)'
                                                : (_transactionType == TransactionType.openingBalance
                                                    ? 'Save Opening Balance (আগের জের যোগ করুন)'
                                                    : 'Confirm & Save to Ledger')))))))))),
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: (_transactionType == TransactionType.loanTaken ||
                            _transactionType == TransactionType.loanRepayment ||
                            _transactionType == TransactionType.creditCardPayment)
                        ? AppColors.liabilityPurple
                        : (_isTransport
                            ? Colors.teal
                            : (_isOffice ? const Color(0xFF00897B) : AppColors.incomeGreen)),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
