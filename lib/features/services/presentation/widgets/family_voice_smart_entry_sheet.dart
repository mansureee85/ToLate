import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../app/app_colors.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/speech/speech_input_service.dart';
import '../../../../core/widgets/app_labeled_field.dart';
import '../../../../data/repositories/family_finance_repository.dart';
import '../../domain/family_voice_parser.dart';

/// Full Paribarik Khoroch Voice Smart Entry Sheet with dedicated review views for:
/// - Transport (From -> To Route + Transport Mode chips + Fare + Paid By incl. Credit Card)
/// - ATM Withdrawal / Wallet Transfer (From Wallet -> To Wallet)
/// - Loan / ধার-দেনা (Payable / Receivable + Person Name + Amount)
/// - Credit Card Reward / Service Charge
/// - Standard Expense / Income (with automatic Credit Card creation if user speaks Credit Card)
class FamilyVoiceSmartEntrySheet extends StatefulWidget {
  const FamilyVoiceSmartEntrySheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet(
      context: context,
      useRootNavigator: true,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => const FamilyVoiceSmartEntrySheet(),
    );
  }

  @override
  State<FamilyVoiceSmartEntrySheet> createState() => _FamilyVoiceSmartEntrySheetState();
}

class _FamilyVoiceSmartEntrySheetState extends State<FamilyVoiceSmartEntrySheet> {
  final _spokenCtrl = TextEditingController();
  final _amountCtrl = TextEditingController();
  final _itemCtrl = TextEditingController();
  final _fromLocCtrl = TextEditingController();
  final _toLocCtrl = TextEditingController();
  final _loanPersonCtrl = TextEditingController();

  bool _isParsed = false;
  FamilyVoiceIntent _intent = FamilyVoiceIntent.expense;
  bool _isIncome = false;
  bool _isCreditCardPayment = false;
  DateTime _selectedDate = DateTime.now();
  String _forWhom = 'পরিবার (Family)';
  String _paidBy = FamilyFinanceRepository.defaultWallets.first;
  String _category = FamilyFinanceRepository.expenseCategories.first;
  FamilyTransportMode _transportMode = FamilyTransportMode.other;
  String _transferFrom = FamilyFinanceRepository.defaultWallets[2];
  String _transferTo = FamilyFinanceRepository.defaultWallets[0];
  bool _isLoanPayable = true;
  bool _isCardReward = true;
  double? _quantity;
  String _unit = '';

  @override
  void dispose() {
    _spokenCtrl.dispose();
    _amountCtrl.dispose();
    _itemCtrl.dispose();
    _fromLocCtrl.dispose();
    _toLocCtrl.dispose();
    _loanPersonCtrl.dispose();
    super.dispose();
  }

  void _applyParse(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;
    final repo = context.read<FamilyFinanceRepository>();
    final parsed = FamilyVoiceParser.parse(
      rawText: trimmed,
      forWhomOptions: repo.forWhomOptions,
      paymentSourceOptions: repo.paymentSourceOptions,
    );
    setState(() {
      _isParsed = true;
      _intent = parsed.intent;
      _isIncome = parsed.isIncome;
      _isCreditCardPayment = parsed.isCreditCardPayment;
      _selectedDate = parsed.date;
      _forWhom = parsed.forWhom;
      _paidBy = parsed.paidBy;
      _category = parsed.category;
      _itemCtrl.text = parsed.item;
      _fromLocCtrl.text = parsed.fromLocation;
      _toLocCtrl.text = parsed.toLocation;
      _transportMode = parsed.transportMode;
      if (parsed.transferFrom.isNotEmpty) _transferFrom = parsed.transferFrom;
      if (parsed.transferTo.isNotEmpty) _transferTo = parsed.transferTo;
      _loanPersonCtrl.text = parsed.loanPersonName;
      _isLoanPayable = parsed.isLoanPayable;
      _isCardReward = parsed.isCardReward;
      _quantity = parsed.quantity;
      _unit = parsed.unit;
      _amountCtrl.text = parsed.amount > 0 ? parsed.amount.toStringAsFixed(0) : '';
    });
  }

  Future<void> _toggleListen() async {
    final speech = context.read<SpeechInputService>();
    if (speech.isProcessing) return;
    if (speech.isListening) {
      final text = await speech.finishAndTranscribe(
        fieldHint:
            'Bengali or English family expense, transport route (from X to Y), credit card, transfer, loan, or income',
      );
      if (!mounted) return;
      if (text != null && text.trim().isNotEmpty) {
        _spokenCtrl.text = text.trim();
        _applyParse(text.trim());
      } else if (speech.errorMessage != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(speech.errorMessage!)),
        );
      }
      return;
    }

    final ok = await speech.beginCapture();
    if (!ok && mounted && speech.errorMessage != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(speech.errorMessage!)),
      );
    }
  }

  /// Ensures a Credit Card exists in repository when user pays by Credit Card via voice.
  Future<FamilyCreditCard> _ensureCreditCard(FamilyFinanceRepository repo, String cardName) async {
    final existing = repo.creditCards.where((c) => c.name == cardName);
    if (existing.isNotEmpty) return existing.first;
    return repo.addCreditCard(name: cardName, creditLimit: 100000);
  }

  Future<void> _confirmAndSave() async {
    final amt = double.tryParse(_amountCtrl.text.trim()) ?? 0;
    if (amt <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.trRead('সঠিক টাকার পরিমাণ লিখুন', 'Enter a valid amount'))),
      );
      return;
    }

    final repo = context.read<FamilyFinanceRepository>();

    if (_intent == FamilyVoiceIntent.transfer) {
      await repo.transferBetweenWallets(
        fromWallet: _transferFrom,
        toWallet: _transferTo,
        amount: amt,
        note: _spokenCtrl.text.trim(),
      );
    } else if (_intent == FamilyVoiceIntent.loan) {
      await repo.addLoan(
        personName: _loanPersonCtrl.text.trim().isNotEmpty
            ? _loanPersonCtrl.text.trim()
            : context.trRead('অজানা ব্যক্তি', 'Unknown Person'),
        amount: amt,
        isPayable: _isLoanPayable,
        note: _spokenCtrl.text.trim(),
      );
    } else if (_intent == FamilyVoiceIntent.cardBenefit) {
      final card = await _ensureCreditCard(repo, _paidBy);
      await repo.recordCardTransaction(
        cardId: card.id,
        type: _isCardReward ? CreditCardTxType.reward : CreditCardTxType.charge,
        amount: amt,
        note: _spokenCtrl.text.trim(),
        date: _selectedDate,
      );
    } else {
      // Transport, Expense, or Income
      String finalPaidBy = _paidBy;
      if (!_isIncome && (_isCreditCardPayment || !FamilyFinanceRepository.defaultWallets.contains(_paidBy))) {
        final card = await _ensureCreditCard(repo, _paidBy);
        finalPaidBy = card.name;
      }

      String finalItem = _itemCtrl.text.trim();
      if (_intent == FamilyVoiceIntent.transport) {
        final from = _fromLocCtrl.text.trim();
        final to = _toLocCtrl.text.trim();
        final modeShort = _transportMode.labelBn.split(' ').first;
        if (from.isNotEmpty && to.isNotEmpty) {
          finalItem = '$modeShort ($from ➔ $to)';
        } else if (finalItem.isEmpty) {
          finalItem = _transportMode.labelBn;
        }
      }

      await repo.addTransaction(
        isIncome: _isIncome,
        category: _category,
        amount: amt,
        note: _spokenCtrl.text.trim(),
        date: _selectedDate,
        paidBy: finalPaidBy,
        forWhom: _isIncome ? 'পরিবার (Family)' : _forWhom,
        item: finalItem,
        quantity: _quantity,
        unit: _unit,
      );
    }

    if (mounted) {
      final savedMsg = context.trRead(
        '৳${amt.toStringAsFixed(0)} সফলভাবে সংরক্ষিত হয়েছে!',
        'Saved ৳${amt.toStringAsFixed(0)} successfully!',
      );
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(savedMsg), backgroundColor: AppColors.primary),
      );
    }
  }

  String _intentBadgeLabel(BuildContext context) {
    switch (_intent) {
      case FamilyVoiceIntent.income:
        return context.tr('আয় (Income)', 'Income');
      case FamilyVoiceIntent.transport:
        return context.tr('যাতায়াত ও রুট (Transport)', 'Transport Route');
      case FamilyVoiceIntent.transfer:
        return context.tr('ওয়ালেট ট্রান্সফার / ATM', 'Wallet Transfer / ATM');
      case FamilyVoiceIntent.loan:
        return context.tr('ঋণ / ধার-দেনা (Loan)', 'Loan / Debt');
      case FamilyVoiceIntent.cardBenefit:
        return context.tr('কার্ড রিওয়ার্ড / চার্জ', 'Card Reward / Charge');
      case FamilyVoiceIntent.expense:
        return context.tr('খরচ (Expense)', 'Expense');
    }
  }

  @override
  Widget build(BuildContext context) {
    final speech = context.watch<SpeechInputService>();
    final repo = context.watch<FamilyFinanceRepository>();
    final categories = _isIncome
        ? repo.incomeSourceOptions
        : FamilyFinanceRepository.expenseCategories;

    // Include Credit Card option in dropdown even if no card has been added yet!
    final baseSources = _isIncome
        ? FamilyFinanceRepository.defaultWallets
        : repo.paymentSourceOptions;
    final sources = <String>[
      ...baseSources,
      if (!_isIncome && !baseSources.contains(_paidBy)) _paidBy,
      if (!_isIncome &&
          !baseSources.any((s) => !FamilyFinanceRepository.defaultWallets.contains(s)) &&
          !baseSources.contains(FamilyVoiceParser.genericCreditCardLabel) &&
          _paidBy != FamilyVoiceParser.genericCreditCardLabel)
        FamilyVoiceParser.genericCreditCardLabel,
    ];

    final amt = double.tryParse(_amountCtrl.text.trim()) ?? 0.0;
    final isWallet = FamilyFinanceRepository.defaultWallets.contains(_paidBy);
    final nowBal = isWallet ? repo.walletBalance(_paidBy) : 0.0;
    final afterBal = _isIncome ? nowBal + amt : nowBal - amt;

    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.only(
          left: 16,
          right: 16,
          top: 12,
          bottom: MediaQuery.of(context).viewInsets.bottom + 18,
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.88),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Icon(Icons.mic_rounded, color: AppColors.accent),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        context.tr('ভয়েস স্মার্ট এন্ট্রি', 'Voice Smart Entry'),
                        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),

                // Mic button
                Center(
                  child: Column(
                    children: [
                      GestureDetector(
                        onTap: _toggleListen,
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 220),
                          width: 66,
                          height: 66,
                          decoration: BoxDecoration(
                            color: speech.isListening ? AppColors.error : AppColors.accent,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: (speech.isListening ? AppColors.error : AppColors.accent)
                                    .withValues(alpha: 0.35),
                                blurRadius: 14,
                              ),
                            ],
                          ),
                          child: speech.isProcessing
                              ? const Padding(
                                  padding: EdgeInsets.all(18),
                                  child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5),
                                )
                              : Icon(
                                  speech.isListening ? Icons.stop_rounded : Icons.mic_rounded,
                                  color: Colors.white,
                                  size: 32,
                                ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        speech.isProcessing
                            ? context.tr('বিশ্লেষণ করা হচ্ছে...', 'Transcribing & parsing...')
                            : speech.isListening
                                ? context.tr('শুনছি... বলা শেষ হলে ট্যাপ করুন', 'Listening... tap to stop')
                                : context.tr('মাইক ট্যাপ করে বলুন', 'Tap mic and speak'),
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: speech.isListening ? AppColors.error : AppColors.accent,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),

                // Spoken text field + Parse button
                TextField(
                  controller: _spokenCtrl,
                  maxLines: 2,
                  decoration: AppLabeledField.decoration(
                    hint: context.tr(
                      'যেমন: রাজশাহী কোর্ট স্টেশন থেকে রহনপুর গেলাম ট্রেনে ভাড়া ৬৫ টাকা ক্রেডিট কার্ড থেকে',
                      'e.g. Rajshahi to Dhaka train ticket 500 taka by credit card',
                    ),
                  ).copyWith(
                    suffixIcon: IconButton(
                      icon: const Icon(Icons.auto_fix_high_rounded, color: AppColors.primary),
                      tooltip: context.tr('বিশ্লেষণ করুন', 'Parse'),
                      onPressed: () => _applyParse(_spokenCtrl.text),
                    ),
                  ),
                  onSubmitted: _applyParse,
                ),

                if (!_isParsed) ...[
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: const [
                      'আজকে রাজশাহী কোর্ট স্টেশন থেকে রহনপুর গেলাম ট্রেনে ভাড়া ৬৫ টাকা ক্রেডিট কার্ড থেকে',
                      'আজ আমার মেয়ের জন্য ওষুধ কিনেছি ৫০০ টাকা বিকাশ থেকে',
                      'ব্যাংক থেকে ২০ হাজার টাকা এটিএম থেকে তুললাম',
                      'কামালকে ৩০০০ টাকা ধার দিলাম',
                    ].map((ex) => ActionChip(
                          visualDensity: VisualDensity.compact,
                          label: Text(ex, style: const TextStyle(fontSize: 11)),
                          onPressed: () {
                            _spokenCtrl.text = ex;
                            _applyParse(ex);
                          },
                        )).toList(),
                  ),
                ],

                // STRUCTURED PREVIEW & CONFIRM CARD
                if (_isParsed) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: (_isIncome ? AppColors.primary : const Color(0xFF3F51B5))
                            .withValues(alpha: 0.45),
                        width: 1.4,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: _isIncome ? AppColors.primary : const Color(0xFF3F51B5),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                _intentBadgeLabel(context),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            const Spacer(),
                            TextButton.icon(
                              onPressed: () async {
                                final picked = await showDatePicker(
                                  context: context,
                                  initialDate: _selectedDate,
                                  firstDate: DateTime(2020),
                                  lastDate: DateTime(2035),
                                );
                                if (picked != null) setState(() => _selectedDate = picked);
                              },
                              icon: const Icon(Icons.calendar_today_outlined, size: 14),
                              label: Text(
                                '${_selectedDate.day}/${_selectedDate.month}/${_selectedDate.year}',
                                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),

                        // Editable Amount
                        AppLabeledField(
                          label: context.tr('টাকার পরিমাণ (৳)', 'Amount (BDT)'),
                          child: TextField(
                            controller: _amountCtrl,
                            onChanged: (_) => setState(() {}),
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
                            decoration: AppLabeledField.decoration(hint: '500'),
                          ),
                        ),
                        const SizedBox(height: 10),

                        // DEDICATED VIEW 1: Transport Route (From -> To + Mode Chips)
                        if (_intent == FamilyVoiceIntent.transport) ...[
                          Row(
                            children: [
                              Expanded(
                                child: AppLabeledField(
                                  label: context.tr('কোথা থেকে (From)', 'From'),
                                  child: TextField(
                                    controller: _fromLocCtrl,
                                    decoration: AppLabeledField.decoration(hint: 'রাজশাহী কোর্ট স্টেশন'),
                                  ),
                                ),
                              ),
                              const Padding(
                                padding: EdgeInsets.only(top: 18, left: 6, right: 6),
                                child: Icon(Icons.arrow_forward_rounded, size: 18, color: AppColors.primary),
                              ),
                              Expanded(
                                child: AppLabeledField(
                                  label: context.tr('কোথায় (To)', 'To'),
                                  child: TextField(
                                    controller: _toLocCtrl,
                                    decoration: AppLabeledField.decoration(hint: 'রহনপুর'),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: FamilyTransportMode.values.map((m) {
                              return ChoiceChip(
                                visualDensity: VisualDensity.compact,
                                selected: _transportMode == m,
                                label: Text(m.labelBn, style: const TextStyle(fontSize: 11)),
                                onSelected: (_) => setState(() => _transportMode = m),
                              );
                            }).toList(),
                          ),
                          const SizedBox(height: 10),
                        ],

                        // DEDICATED VIEW 2: Transfer / ATM
                        if (_intent == FamilyVoiceIntent.transfer) ...[
                          AppLabeledField(
                            label: context.tr('কোন অ্যাকাউন্ট থেকে', 'From Account'),
                            child: DropdownButtonFormField<String>(
                              isExpanded: true,
                              value: FamilyFinanceRepository.defaultWallets.contains(_transferFrom)
                                  ? _transferFrom
                                  : FamilyFinanceRepository.defaultWallets[2],
                              decoration: AppLabeledField.decoration(),
                              items: FamilyFinanceRepository.defaultWallets
                                  .map((w) => DropdownMenuItem(value: w, child: Text(w)))
                                  .toList(),
                              onChanged: (v) => setState(() => _transferFrom = v ?? _transferFrom),
                            ),
                          ),
                          const SizedBox(height: 10),
                          AppLabeledField(
                            label: context.tr('কোন অ্যাকাউন্টে যাবে', 'To Account'),
                            child: DropdownButtonFormField<String>(
                              isExpanded: true,
                              value: FamilyFinanceRepository.defaultWallets.contains(_transferTo)
                                  ? _transferTo
                                  : FamilyFinanceRepository.defaultWallets[0],
                              decoration: AppLabeledField.decoration(),
                              items: FamilyFinanceRepository.defaultWallets
                                  .map((w) => DropdownMenuItem(value: w, child: Text(w)))
                                  .toList(),
                              onChanged: (v) => setState(() => _transferTo = v ?? _transferTo),
                            ),
                          ),
                        ],

                        // DEDICATED VIEW 3: Loan
                        if (_intent == FamilyVoiceIntent.loan) ...[
                          Wrap(
                            spacing: 8,
                            children: [
                              ChoiceChip(
                                selected: _isLoanPayable,
                                label: Text(context.tr('দেনা (আমি দেব)', 'Payable')),
                                onSelected: (_) => setState(() => _isLoanPayable = true),
                              ),
                              ChoiceChip(
                                selected: !_isLoanPayable,
                                label: Text(context.tr('পাওনা (আমি পাব)', 'Receivable')),
                                onSelected: (_) => setState(() => _isLoanPayable = false),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          AppLabeledField(
                            label: context.tr('ব্যক্তি / ব্যাংকের নাম', 'Person / Bank'),
                            child: TextField(
                              controller: _loanPersonCtrl,
                              decoration: AppLabeledField.decoration(hint: 'কামাল'),
                            ),
                          ),
                        ],

                        // DEDICATED VIEW 4: Card Reward / Charge
                        if (_intent == FamilyVoiceIntent.cardBenefit) ...[
                          Wrap(
                            spacing: 8,
                            children: [
                              ChoiceChip(
                                selected: _isCardReward,
                                label: Text(context.tr('রিওয়ার্ড পয়েন্ট', 'Reward Points')),
                                onSelected: (_) => setState(() => _isCardReward = true),
                              ),
                              ChoiceChip(
                                selected: !_isCardReward,
                                label: Text(context.tr('ব্যাংক চার্জ', 'Bank Charge')),
                                onSelected: (_) => setState(() => _isCardReward = false),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                        ],

                        // Common fields for Expense, Transport, Income, CardBenefit
                        if (_intent == FamilyVoiceIntent.expense ||
                            _intent == FamilyVoiceIntent.transport ||
                            _intent == FamilyVoiceIntent.income ||
                            _intent == FamilyVoiceIntent.cardBenefit) ...[
                          if (!_isIncome && _intent != FamilyVoiceIntent.cardBenefit) ...[
                            AppLabeledField(
                              label: context.tr('কার উদ্দেশ্যে?', 'For Whom?'),
                              child: DropdownButtonFormField<String>(
                                isExpanded: true,
                                value: repo.forWhomOptions.contains(_forWhom)
                                    ? _forWhom
                                    : repo.forWhomOptions.first,
                                decoration: AppLabeledField.decoration(),
                                items: repo.forWhomOptions
                                    .map((p) => DropdownMenuItem(value: p, child: Text(p)))
                                    .toList(),
                                onChanged: (v) => setState(() => _forWhom = v ?? _forWhom),
                              ),
                            ),
                            const SizedBox(height: 10),
                          ],
                          AppLabeledField(
                            label: _isIncome
                                ? context.tr('কোথায় জমা হবে?', 'Received Into')
                                : context.tr('কোথা থেকে টাকা কাটবে?', 'Paid From (Wallet / Credit Card)'),
                            child: DropdownButtonFormField<String>(
                              isExpanded: true,
                              value: sources.contains(_paidBy) ? _paidBy : sources.first,
                              decoration: AppLabeledField.decoration(),
                              items: sources
                                  .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                                  .toList(),
                              onChanged: (v) => setState(() {
                                _paidBy = v ?? _paidBy;
                                _isCreditCardPayment =
                                    !FamilyFinanceRepository.defaultWallets.contains(_paidBy);
                              }),
                            ),
                          ),
                          if (isWallet) ...[
                            const SizedBox(height: 6),
                            Text(
                              context.tr(
                                'ব্যালেন্স: ৳${nowBal.toStringAsFixed(0)} ➔ ৳${afterBal.toStringAsFixed(0)}',
                                'Balance: ৳${nowBal.toStringAsFixed(0)} ➔ ৳${afterBal.toStringAsFixed(0)}',
                              ),
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: afterBal < 0 ? AppColors.error : const Color(0xFF1D4ED8),
                              ),
                            ),
                          ] else if (!_isIncome) ...[
                            const SizedBox(height: 6),
                            Text(
                              context.tr(
                                'ক্রেডিট কার্ড বকেয়ায় যুক্ত হবে ($_paidBy)',
                                'Will be charged to Credit Card ($_paidBy)',
                              ),
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF6D28D9),
                              ),
                            ),
                          ],
                          if (_intent == FamilyVoiceIntent.expense ||
                              _intent == FamilyVoiceIntent.income) ...[
                            const SizedBox(height: 10),
                            AppLabeledField(
                              label: context.tr('কী কাজে / ক্যাটাগরি', 'Category'),
                              child: DropdownButtonFormField<String>(
                                isExpanded: true,
                                value: categories.contains(_category) ? _category : categories.first,
                                decoration: AppLabeledField.decoration(),
                                items: categories
                                    .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                                    .toList(),
                                onChanged: (v) => setState(() => _category = v ?? _category),
                              ),
                            ),
                            const SizedBox(height: 10),
                            AppLabeledField(
                              label: context.tr('পণ্য / বিবরণ (Item)', 'Item / Purpose'),
                              child: TextField(
                                controller: _itemCtrl,
                                decoration: AppLabeledField.decoration(hint: 'Medicine / Fish / Rent'),
                              ),
                            ),
                          ],
                        ],

                        const SizedBox(height: 14),
                        SizedBox(
                          height: 46,
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              foregroundColor: Colors.white,
                            ),
                            icon: const Icon(Icons.check_circle_rounded),
                            label: Text(
                              context.tr('নিশ্চিত ও সংরক্ষণ করুন', 'Confirm & Save'),
                              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5),
                            ),
                            onPressed: _confirmAndSave,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
