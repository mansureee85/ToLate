import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../app/app_colors.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/widgets/app_labeled_field.dart';
import '../../../../core/widgets/voice_input_sheet.dart';
import '../../../../data/repositories/family_finance_repository.dart';
import '../../domain/family_voice_parser.dart';
import 'family_voice_smart_entry_sheet.dart';

enum _ExpenseKind { bazar, transport, recharge, general }

/// Full-screen Paribarik Khoroch Expense & Income Entry Screen (1-to-1 with
/// D:\Paribarik Khoroch app's ExpenseEntryScreen / ExpenseFormBody & AddIncomeScreen):
/// - Full-screen Scaffold + fixed bottom Save bar + AppBar Voice Smart Entry button
/// - Hero Amount Card (Indigo for Expense, Green for Income)
/// - Exact 3-card Expense order:
///   1. মূল তথ্য (Basic Info): Row(Date + For Whom dropdown) + Category dropdown
///   2. খরচের বিবরণ (Details): Dynamic by category (Bazar / Transport Route / Recharge / General)
///   3. পেমেন্ট ও নোট (Payment & Note): Paid By dropdown (always incl. Credit Card) + Live Balance Impact + Note
class FamilyTransactionEntrySheet extends StatefulWidget {
  final bool isIncome;
  final FamilyVoiceParsedResult? prefill;

  const FamilyTransactionEntrySheet({
    super.key,
    required this.isIncome,
    this.prefill,
  });

  static Future<void> show(
    BuildContext context, {
    required bool isIncome,
    FamilyVoiceParsedResult? prefill,
  }) {
    return Navigator.of(context, rootNavigator: true).push(
      MaterialPageRoute(
        builder: (_) => FamilyTransactionEntrySheet(
          isIncome: isIncome,
          prefill: prefill,
        ),
      ),
    );
  }

  @override
  State<FamilyTransactionEntrySheet> createState() => _FamilyTransactionEntrySheetState();
}

class _FamilyTransactionEntrySheetState extends State<FamilyTransactionEntrySheet> {
  final _amountCtrl = TextEditingController();
  final _itemCtrl = TextEditingController();
  final _qtyCtrl = TextEditingController();
  final _unitPriceCtrl = TextEditingController();
  final _fromRouteCtrl = TextEditingController();
  final _toRouteCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();
  final _eventCtrl = TextEditingController();

  late DateTime _selectedDate;
  late String _category;
  String _paidBy = FamilyFinanceRepository.defaultWallets.first;
  String _forWhom = 'পরিবার (Family)';
  String _unit = '';
  String _accountingMonthKey = '';
  bool _isMegaBazar = false;

  @override
  void initState() {
    super.initState();
    final p = widget.prefill;
    _selectedDate = p?.date ?? DateTime.now();
    _accountingMonthKey = _monthKey(_selectedDate);
    _category = p?.category ??
        (widget.isIncome
            ? FamilyFinanceRepository.incomeCategories.first
            : FamilyFinanceRepository.expenseCategories.first);
    if (p != null) {
      if (p.amount > 0) _amountCtrl.text = p.amount.toStringAsFixed(0);
      _forWhom = p.forWhom;
      _paidBy = p.paidBy;
      _itemCtrl.text = p.item;
      _fromRouteCtrl.text = p.fromLocation;
      _toRouteCtrl.text = p.toLocation;
      if (p.quantity != null) _qtyCtrl.text = p.quantity!.toString();
      _unit = p.unit;
      _noteCtrl.text = p.rawText;
    }
  }

  String _monthKey(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}';

  @override
  void dispose() {
    _amountCtrl.dispose();
    _itemCtrl.dispose();
    _qtyCtrl.dispose();
    _unitPriceCtrl.dispose();
    _fromRouteCtrl.dispose();
    _toRouteCtrl.dispose();
    _noteCtrl.dispose();
    _eventCtrl.dispose();
    super.dispose();
  }

  _ExpenseKind _resolveKind(String cat) {
    final c = cat.toLowerCase();
    if (c.contains('রিচার্জ') || c.contains('recharge')) return _ExpenseKind.recharge;
    if (c.contains('যাতায়াত') || c.contains('transport')) return _ExpenseKind.transport;
    if (c.contains('বাজার') || c.contains('সবজি') || c.contains('মাছ') || c.contains('চাল')) {
      return _ExpenseKind.bazar;
    }
    return _ExpenseKind.general;
  }

  List<String> _quickChipsFor(String cat) {
    final c = cat.toLowerCase();
    if (c.contains('রিচার্জ') || c.contains('recharge')) {
      return const ['GP Recharge', 'Robi Recharge', 'Banglalink Recharge', 'Airtel Recharge', 'Teletalk', 'Internet Pack'];
    }
    if (c.contains('যাতায়াত') || c.contains('transport')) {
      return const ['Train Ticket', 'Bus Ticket', 'Auto / Rickshaw', 'CNG / Ride', 'Air Ticket'];
    }
    if (c.contains('বাইক') || c.contains('bike')) {
      return const ['Octane / Petrol', 'Engine Oil (Mobil)', 'Bike Servicing', 'Parts / Tire', 'Bike Wash'];
    }
    if (c.contains('চিকিৎসা') || c.contains('medicine')) {
      return const ['Medicine', 'Doctor Visit', 'Lab Test', 'Syrup / Vitamin', 'Pharmacy'];
    }
    if (c.contains('স্কুল') || c.contains('education')) {
      return const ['School Fee', 'Tuition / Coaching', 'Books & Khata', 'Exam Fee', 'School Van'];
    }
    if (c.contains('শিশু') || c.contains('baby')) {
      return const ['Pampers Diaper', 'Baby Wipes', 'Baby Milk / Formula', 'Baby Lotion', 'Baby Food'];
    }
    if (c.contains('বিদ্যুৎ') || c.contains('wifi')) {
      return const ['Electricity Bill', 'Gas Bill', 'Water Bill', 'Internet / WiFi Bill'];
    }
    if (c.contains('কাপড়') || c.contains('clothing')) {
      return const ['Shirt / Pant', 'Kids Dress', 'Panjabi / Saree', 'Shoes / Sandal', 'Tailoring'];
    }
    if (c.contains('খাবার') || c.contains('food')) {
      return const ['Breakfast', 'Lunch', 'Dinner', 'Tea & Snacks', 'Restaurant'];
    }
    if (c.contains('দান')) {
      return const ['সাদাকাহ', 'মসজিদ দান', 'যাকাত', 'অসহায় সাহায্য'];
    }
    return const [];
  }

  void _recalculateFromQtyAndUnitPrice() {
    final q = double.tryParse(_qtyCtrl.text.trim()) ?? 0;
    final up = double.tryParse(_unitPriceCtrl.text.trim()) ?? 0;
    if (q > 0 && up > 0) {
      _amountCtrl.text = (q * up).toStringAsFixed(0);
      setState(() {});
    }
  }

  void _syncRouteToItem() {
    final from = _fromRouteCtrl.text.trim();
    final to = _toRouteCtrl.text.trim();
    if (from.isEmpty && to.isEmpty) return;
    final base = _itemCtrl.text.split('(').first.trim();
    final route = '$from ➔ $to';
    _itemCtrl.text = base.isNotEmpty ? '$base ($route)' : route;
  }

  void _openAddMemberDialog() {
    final ctrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(ctx.tr('পরিবারের নতুন সদস্য যুক্ত করুন', 'Add Family Member')),
        content: TextField(
          controller: ctrl,
          decoration: AppLabeledField.decoration(
            hint: ctx.tr('যেমন: আব্বু / আম্মু / বড় ছেলে', 'e.g. Father / Mother / Son'),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(ctx.tr('বাতিল', 'Cancel'))),
          ElevatedButton(
            onPressed: () async {
              final name = ctrl.text.trim();
              if (name.isEmpty) return;
              await context.read<FamilyFinanceRepository>().addFamilyMember(name);
              if (mounted) setState(() => _forWhom = name);
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: Text(ctx.tr('যুক্ত করুন', 'Add')),
          ),
        ],
      ),
    );
  }

  Future<void> _save() async {
    final amt = double.tryParse(_amountCtrl.text.trim()) ?? 0;
    if (amt <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.trRead('সঠিক টাকার পরিমাণ লিখুন', 'Enter a valid amount'))),
      );
      return;
    }

    final repo = context.read<FamilyFinanceRepository>();
    String finalPaidBy = _paidBy;
    if (!widget.isIncome && !FamilyFinanceRepository.defaultWallets.contains(_paidBy)) {
      final exists = repo.creditCards.any((c) => c.name == _paidBy);
      if (!exists) {
        final created = await repo.addCreditCard(name: _paidBy, creditLimit: 100000);
        finalPaidBy = created.name;
      }
    }

    await repo.addTransaction(
      isIncome: widget.isIncome,
      category: _category,
      amount: amt,
      note: _noteCtrl.text,
      date: _selectedDate,
      paidBy: finalPaidBy,
      forWhom: widget.isIncome ? 'পরিবার (Family)' : _forWhom,
      item: _itemCtrl.text,
      quantity: double.tryParse(_qtyCtrl.text.trim()),
      unit: _unit,
      unitPrice: double.tryParse(_unitPriceCtrl.text.trim()),
      eventName: _eventCtrl.text,
      accountingMonth: widget.isIncome ? _accountingMonthKey : '',
      isMegaBazar: !widget.isIncome && _isMegaBazar,
    );

    if (mounted) {
      final msg = widget.isIncome
          ? context.trRead('আয় সফলভাবে সংরক্ষিত হয়েছে!', 'Income saved successfully!')
          : context.trRead('খরচ সফলভাবে সংরক্ষিত হয়েছে!', 'Expense saved successfully!');
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(msg), backgroundColor: AppColors.primary),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final repo = context.watch<FamilyFinanceRepository>();
    final categories = widget.isIncome
        ? repo.incomeSourceOptions
        : FamilyFinanceRepository.expenseCategories;

    // Always include Credit Card option in Paid By dropdown even if user hasn't added a card yet
    final baseSources = widget.isIncome
        ? FamilyFinanceRepository.defaultWallets
        : repo.paymentSourceOptions;
    final sources = <String>[
      ...baseSources,
      if (!widget.isIncome &&
          !baseSources.any((s) => !FamilyFinanceRepository.defaultWallets.contains(s)) &&
          !baseSources.contains(FamilyVoiceParser.genericCreditCardLabel))
        FamilyVoiceParser.genericCreditCardLabel,
      if (!baseSources.contains(_paidBy) && _paidBy != FamilyVoiceParser.genericCreditCardLabel) _paidBy,
    ];

    final forWhomOptions = repo.forWhomOptions;
    final kind = _resolveKind(_category);
    final chips = _quickChipsFor(_category);

    final currKey = _monthKey(_selectedDate);
    final nextKey = _monthKey(DateTime(_selectedDate.year, _selectedDate.month + 1, 1));
    final prevKey = _monthKey(DateTime(_selectedDate.year, _selectedDate.month - 1, 1));
    if (!{currKey, nextKey, prevKey}.contains(_accountingMonthKey)) {
      _accountingMonthKey = currKey;
    }

    final currentAmt = double.tryParse(_amountCtrl.text.trim()) ?? 0.0;
    final isWalletSource = FamilyFinanceRepository.defaultWallets.contains(_paidBy);
    final currentWalletBal = isWalletSource ? repo.walletBalance(_paidBy) : 0.0;
    final afterWalletBal = widget.isIncome
        ? currentWalletBal + currentAmt
        : currentWalletBal - currentAmt;

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FA),
      appBar: AppBar(
        title: Text(
          widget.isIncome
              ? context.tr('আয় যুক্ত করুন (Add Income)', 'Add Income')
              : context.tr('খরচ যুক্ত করুন (Add Expense)', 'Add Expense'),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.mic_rounded, color: AppColors.accent),
            tooltip: context.tr('ভয়েস স্মার্ট এন্ট্রি', 'Voice Smart Entry'),
            onPressed: () {
              Navigator.pop(context);
              FamilyVoiceSmartEntrySheet.show(context);
            },
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
          decoration: BoxDecoration(
            color: Colors.white,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.06),
                blurRadius: 8,
                offset: const Offset(0, -2),
              ),
            ],
          ),
          child: SizedBox(
            height: 48,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: widget.isIncome ? AppColors.primary : const Color(0xFF3F51B5),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              icon: const Icon(Icons.check_circle_outline),
              label: Text(
                widget.isIncome
                    ? context.tr('আয় সংরক্ষণ করুন / Save Income', 'Save Income')
                    : context.tr('খরচ সংরক্ষণ করুন / Save Expense', 'Save Expense'),
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
              ),
              onPressed: _save,
            ),
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 24),
        children: [
          // HERO AMOUNT CARD (exact Paribarik Khoroch ExpenseAmountHeroCard)
          Container(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 14),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: widget.isIncome
                    ? const [Color(0xFF065F46), Color(0xFF059669)]
                    : const [Color(0xFF283593), Color(0xFF3F51B5), Color(0xFF5C6BC0)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF3F51B5).withValues(alpha: 0.25),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.isIncome
                      ? context.tr('মোট আয়ের পরিমাণ (Total Income *)', 'Total Income Amount *')
                      : context.tr('মোট খরচের পরিমাণ (Total Amount *)', 'Total Expense Amount *'),
                  style: const TextStyle(color: Colors.white70, fontSize: 12.5, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    const Text('৳', style: TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.bold)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: _amountCtrl,
                        onChanged: (_) => setState(() {}),
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        style: const TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.bold),
                        cursorColor: Colors.white,
                        decoration: const InputDecoration(
                          hintText: '0',
                          hintStyle: TextStyle(color: Colors.white54, fontSize: 30, fontWeight: FontWeight.bold),
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          disabledBorder: InputBorder.none,
                          isDense: true,
                          contentPadding: EdgeInsets.symmetric(vertical: 2),
                          filled: false,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // CARD 1: মূল তথ্য (Basic Info) — exact ExpenseFormBody order!
          _SectionCard(
            title: context.tr('মূল তথ্য (Basic Info)', 'Basic Info'),
            icon: Icons.info_outline,
            color: const Color(0xFF3F51B5),
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    flex: 5,
                    child: AppLabeledField(
                      label: context.tr('তারিখ (Date)', 'Date'),
                      child: InkWell(
                        onTap: () async {
                          final picked = await showDatePicker(
                            context: context,
                            initialDate: _selectedDate,
                            firstDate: DateTime(2020),
                            lastDate: DateTime(2035),
                          );
                          if (picked != null) {
                            setState(() {
                              _selectedDate = picked;
                              _accountingMonthKey = _monthKey(picked);
                            });
                          }
                        },
                        child: InputDecorator(
                          decoration: AppLabeledField.decoration(),
                          child: Row(
                            children: [
                              const Icon(Icons.calendar_today_outlined, size: 15, color: Color(0xFF3F51B5)),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  '${_selectedDate.day}/${_selectedDate.month}/${_selectedDate.year}',
                                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (!widget.isIncome) ...[
                    const SizedBox(width: 8),
                    Expanded(
                      flex: 6,
                      child: AppLabeledField(
                        label: context.tr('কার উদ্দেশ্যে (For Whom)', 'For Whom'),
                        child: DropdownButtonFormField<String>(
                          isExpanded: true,
                          value: forWhomOptions.contains(_forWhom) ? _forWhom : forWhomOptions.first,
                          decoration: AppLabeledField.decoration(),
                          items: forWhomOptions
                              .map((p) => DropdownMenuItem(
                                    value: p,
                                    child: Text(p, overflow: TextOverflow.ellipsis),
                                  ))
                              .toList(),
                          onChanged: (v) => setState(() => _forWhom = v ?? _forWhom),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              if (!widget.isIncome)
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: _openAddMemberDialog,
                    icon: const Icon(Icons.person_add_alt_1, size: 15),
                    label: Text(context.tr('নতুন সদস্য যোগ করুন', 'Add Member'), style: const TextStyle(fontSize: 11.5)),
                  ),
                ),
              if (widget.isIncome) ...[
                const SizedBox(height: 10),
                AppLabeledField(
                  label: context.tr('আয়ের প্রযোজ্য মাস (ঐচ্ছিক)', 'Accounting Month (Optional)'),
                  child: DropdownButtonFormField<String>(
                    isExpanded: true,
                    value: _accountingMonthKey,
                    decoration: AppLabeledField.decoration(),
                    items: [
                      DropdownMenuItem(value: currKey, child: Text('$currKey (${context.tr("চলতি মাস — ১ তারিখ থেকে", "Current Month")})')),
                      DropdownMenuItem(value: nextKey, child: Text('$nextKey (${context.tr("পরবর্তী মাসের বেতন", "Next Month Salary")})')),
                      DropdownMenuItem(value: prevKey, child: Text('$prevKey (${context.tr("পূর্বের বকেয়া", "Previous Month Due")})')),
                    ],
                    onChanged: (v) => setState(() => _accountingMonthKey = v ?? currKey),
                  ),
                ),
              ],
              const SizedBox(height: 8),
              AppLabeledField(
                label: widget.isIncome
                    ? context.tr('আয়ের উৎস (Income Source)', 'Income Source')
                    : context.tr('ক্যাটাগরি (Category)', 'Category'),
                child: DropdownButtonFormField<String>(
                  isExpanded: true,
                  value: categories.contains(_category) ? _category : categories.first,
                  decoration: AppLabeledField.decoration(),
                  items: categories.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                  onChanged: (v) => setState(() => _category = v ?? _category),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // CARD 2: খরচের বিবরণ (Details — Expense only, exact ExpenseFormBody Card 2!)
          if (!widget.isIncome) ...[
            _SectionCard(
              title: context.tr('খরচের বিবরণ (Details)', 'Details'),
              icon: Icons.receipt_long_outlined,
              color: Colors.teal.shade700,
              children: [
                if (chips.isNotEmpty) ...[
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: chips.map((chip) {
                      final selected = _itemCtrl.text.startsWith(chip);
                      return ChoiceChip(
                        visualDensity: VisualDensity.compact,
                        selected: selected,
                        label: Text(chip, style: const TextStyle(fontSize: 11.5)),
                        onSelected: (_) => setState(() {
                          _itemCtrl.text = chip;
                          if (kind == _ExpenseKind.transport) _syncRouteToItem();
                        }),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 10),
                ],
                if (kind == _ExpenseKind.transport) ...[
                  Row(
                    children: [
                      Expanded(
                        child: AppLabeledField(
                          label: context.tr('কোথা থেকে (From)', 'From'),
                          child: TextField(
                            controller: _fromRouteCtrl,
                            onChanged: (_) => _syncRouteToItem(),
                            decoration: AppLabeledField.decoration(hint: context.tr('যেমন: রাজশাহী', 'e.g. Rajshahi')),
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
                            controller: _toRouteCtrl,
                            onChanged: (_) => _syncRouteToItem(),
                            decoration: AppLabeledField.decoration(hint: context.tr('যেমন: রহনপুর', 'e.g. Dhaka')),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                ],
                if (kind == _ExpenseKind.bazar) ...[
                  SwitchListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    activeColor: AppColors.primary,
                    value: _isMegaBazar,
                    onChanged: (v) => setState(() => _isMegaBazar = v),
                    title: Text(
                      context.tr('মাসিক বড় বাজার (Monthly Mega Bazar)', 'Monthly Mega Bazar'),
                      style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                    ),
                  ),
                  const SizedBox(height: 6),
                ],
                AppLabeledField(
                  label: context.tr('পণ্য / বিবরণ (Item)', 'Item'),
                  child: TextField(
                    controller: _itemCtrl,
                    decoration: AppLabeledField.decoration(
                      hint: context.tr('যেমন: মিনিকেট চাল / রুই মাছ / ওষুধ', 'e.g. Rice / Fish / Medicine'),
                    ).copyWith(
                      suffixIcon: IconButton(
                        icon: const Icon(Icons.mic_rounded, color: AppColors.accent, size: 19),
                        onPressed: () async {
                          final spoken = await VoiceInputSheet.dictateText(
                            context,
                            title: context.trRead('পণ্যের নাম বলুন', 'Speak Item Name'),
                            exampleHint: context.trRead('কী কিনেছেন বলুন', 'Say what you bought'),
                            fieldHint: 'Purchased item name',
                            samplePhrases: const ['মিনিকেট চাল', 'রুই মাছ ও সবজি', 'বাচ্চার স্কুল বই'],
                          );
                          if (spoken != null && spoken.isNotEmpty) {
                            _itemCtrl.text = spoken;
                          }
                        },
                      ),
                    ),
                  ),
                ),
                if (kind == _ExpenseKind.bazar) ...[
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: AppLabeledField(
                          label: context.tr('পরিমাণ', 'Qty'),
                          child: TextField(
                            controller: _qtyCtrl,
                            onChanged: (_) => _recalculateFromQtyAndUnitPrice(),
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            decoration: AppLabeledField.decoration(hint: '2'),
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        flex: 4,
                        child: AppLabeledField(
                          label: context.tr('একক', 'Unit'),
                          child: DropdownButtonFormField<String>(
                            isExpanded: true,
                            value: _unit,
                            decoration: AppLabeledField.decoration(),
                            items: FamilyFinanceRepository.commonUnits
                                .map((u) => DropdownMenuItem(
                                      value: u,
                                      child: Text(u.isEmpty ? '-' : u, style: const TextStyle(fontSize: 12)),
                                    ))
                                .toList(),
                            onChanged: (v) => setState(() => _unit = v ?? ''),
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        flex: 4,
                        child: AppLabeledField(
                          label: context.tr('একক দর (৳)', 'Rate'),
                          child: TextField(
                            controller: _unitPriceCtrl,
                            onChanged: (_) => _recalculateFromQtyAndUnitPrice(),
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            decoration: AppLabeledField.decoration(hint: '75'),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
            const SizedBox(height: 14),
          ],

          // CARD 3: পেমেন্ট ও নোট (Payment & Note — exact ExpenseFormBody Card 3!)
          _SectionCard(
            title: context.tr('পেমেন্ট ও নোট (Payment & Note)', 'Payment & Note'),
            icon: Icons.account_balance_wallet_outlined,
            color: Colors.deepPurple,
            children: [
              AppLabeledField(
                label: widget.isIncome
                    ? context.tr('কোন অ্যাকাউন্টে জমা হলো (Received To)', 'Received Into')
                    : context.tr('কিভাবে পরিশোধ করলেন (Paid By)', 'Paid By (Pocket / Wallet / Credit Card)'),
                child: DropdownButtonFormField<String>(
                  isExpanded: true,
                  value: sources.contains(_paidBy) ? _paidBy : sources.first,
                  decoration: AppLabeledField.decoration(),
                  items: sources
                      .map((s) => DropdownMenuItem(value: s, child: Text(s, overflow: TextOverflow.ellipsis)))
                      .toList(),
                  onChanged: (v) => setState(() => _paidBy = v ?? _paidBy),
                ),
              ),
              const SizedBox(height: 8),
              if (isWalletSource)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  decoration: BoxDecoration(
                    color: afterWalletBal < 0
                        ? AppColors.error.withValues(alpha: 0.08)
                        : const Color(0xFFEFF6FF),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Wrap(
                    spacing: 12,
                    runSpacing: 2,
                    children: [
                      Text(
                        context.tr(
                          'বর্তমান ব্যালেন্স: ৳${currentWalletBal.toStringAsFixed(0)}',
                          'Current: ৳${currentWalletBal.toStringAsFixed(0)}',
                        ),
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                      ),
                      Text(
                        context.tr(
                          'পরবর্তী ব্যালেন্স: ৳${afterWalletBal.toStringAsFixed(0)}',
                          'After: ৳${afterWalletBal.toStringAsFixed(0)}',
                        ),
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: afterWalletBal < 0 ? AppColors.error : const Color(0xFF1D4ED8),
                        ),
                      ),
                    ],
                  ),
                )
              else if (!widget.isIncome)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.deepPurple.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    context.tr(
                      'ক্রেডিট কার্ড বকেয়ায় যুক্ত হবে ($_paidBy)',
                      'Will be charged to Credit Card ($_paidBy)',
                    ),
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Colors.deepPurple),
                  ),
                ),
              const SizedBox(height: 12),
              AppLabeledField(
                label: context.tr('বিবরণ / নোট (Note)', 'Note'),
                child: TextField(
                  controller: _noteCtrl,
                  maxLines: 2,
                  decoration: AppLabeledField.decoration(
                    hint: context.tr('অতিরিক্ত কোনো তথ্য থাকলে লিখুন', 'Optional note'),
                  ).copyWith(
                    suffixIcon: IconButton(
                      icon: const Icon(Icons.mic_rounded, color: AppColors.accent, size: 19),
                      onPressed: () async {
                        final spoken = await VoiceInputSheet.dictateText(
                          context,
                          title: context.trRead('খরচ বা আয়ের বিবরণ বলুন', 'Speak Note'),
                          exampleHint: context.trRead('বিস্তারিত বলুন', 'Speak details'),
                          fieldHint: 'Family finance note',
                          samplePhrases: const [
                            'মাসিক কাঁচাবাজার ও মুরগি কেনা',
                            'বাচ্চার স্কুলের মাসিক বেতন',
                            'রবি নাম্বারে ২০০ টাকা রিচার্জ',
                          ],
                        );
                        if (spoken != null && spoken.isNotEmpty) {
                          _noteCtrl.text = spoken;
                        }
                      },
                    ),
                  ),
                ),
              ),
              if (!widget.isIncome) ...[
                const SizedBox(height: 10),
                AppLabeledField(
                  label: context.tr('বিশেষ অনুষ্ঠান / সফর ট্যাগ (ঐচ্ছিক)', 'Event / Trip Tag (Optional)'),
                  child: TextField(
                    controller: _eventCtrl,
                    decoration: AppLabeledField.decoration(
                      hint: context.tr('যেমন: ঈদ শপিং / ঢাকা সফর / বিয়ে', 'e.g. Eid Shopping / Dhaka Trip'),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color color;
  final List<Widget> children;

  const _SectionCard({
    required this.title,
    required this.icon,
    required this.color,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.45), width: 1.4),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.08),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(12.5)),
            ),
            child: Row(
              children: [
                CircleAvatar(radius: 13, backgroundColor: color, child: Icon(icon, size: 15, color: Colors.white)),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: color),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
          ),
        ],
      ),
    );
  }
}
