import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../app/app_colors.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/services/ai_config_service.dart';
import '../../../../core/widgets/app_labeled_field.dart';
import '../../../../core/widgets/voice_input_sheet.dart';
import '../../../../data/repositories/family_finance_repository.dart';
import '../../domain/family_voice_parser.dart';

enum _ExpenseKind { bazar, transport, recharge, general }

/// Full Paribarik Khoroch Income/Expense entry sheet with:
/// - Borderless Hero Amount Card + Date Picker + Voice Smart Entry prefill
/// - Income: flexible Accounting Month (defaults to Current Month, optional Next/Prev Month)
/// - Expense: 4 dynamic category forms (Bazar with Mega Bazar + Qty*UnitPrice auto-calc,
///   Transport From->To Route, Mobile Recharge operators, General quick chips)
/// - Live Balance Impact Preview Box for selected Wallet/Card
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
    return showModalBottomSheet(
      context: context,
      useRootNavigator: true,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => FamilyTransactionEntrySheet(
        isIncome: isIncome,
        prefill: prefill,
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
    _accountingMonthKey = _monthKey(_selectedDate); // Defaults cleanly to Current Month (1st of month works naturally)
    _category = p?.category ??
        (widget.isIncome
            ? FamilyFinanceRepository.incomeCategories.first
            : FamilyFinanceRepository.expenseCategories.first);
    if (p != null) {
      if (p.amount > 0) _amountCtrl.text = p.amount.toStringAsFixed(0);
      _forWhom = p.forWhom;
      _paidBy = p.paidBy;
      _itemCtrl.text = p.item;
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

    await context.read<FamilyFinanceRepository>().addTransaction(
          isIncome: widget.isIncome,
          category: _category,
          amount: amt,
          note: _noteCtrl.text,
          date: _selectedDate,
          paidBy: _paidBy,
          forWhom: widget.isIncome ? 'পরিবার (Family)' : _forWhom,
          item: _itemCtrl.text,
          quantity: double.tryParse(_qtyCtrl.text.trim()),
          unit: _unit,
          unitPrice: double.tryParse(_unitPriceCtrl.text.trim()),
          eventName: _eventCtrl.text,
          accountingMonth: widget.isIncome ? _accountingMonthKey : '',
          isMegaBazar: !widget.isIncome && _isMegaBazar,
        );

    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final repo = context.watch<FamilyFinanceRepository>();
    final categories = widget.isIncome
        ? repo.incomeSourceOptions
        : FamilyFinanceRepository.expenseCategories;
    final sources = widget.isIncome
        ? FamilyFinanceRepository.defaultWallets
        : repo.paymentSourceOptions;
    final forWhomOptions = repo.forWhomOptions;
    final voiceEnabled = context.read<AiConfigService>().isVoiceEnabled;
    final kind = _resolveKind(_category);
    final chips = _quickChipsFor(_category);

    // Accounting month options for Income (default = Current Month)
    final currKey = _monthKey(_selectedDate);
    final nextMonth = DateTime(_selectedDate.year, _selectedDate.month + 1, 1);
    final nextKey = _monthKey(nextMonth);
    final prevMonth = DateTime(_selectedDate.year, _selectedDate.month - 1, 1);
    final prevKey = _monthKey(prevMonth);
    final validMonthKeys = {currKey, nextKey, prevKey};
    if (!validMonthKeys.contains(_accountingMonthKey)) {
      _accountingMonthKey = currKey;
    }

    final currentAmt = double.tryParse(_amountCtrl.text.trim()) ?? 0.0;
    final isWalletSource = FamilyFinanceRepository.defaultWallets.contains(_paidBy);
    final currentWalletBal = isWalletSource ? repo.walletBalance(_paidBy) : 0.0;
    final afterWalletBal = widget.isIncome
        ? currentWalletBal + currentAmt
        : currentWalletBal - currentAmt;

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
          constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.85),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        widget.isIncome
                            ? context.tr('নতুন পারিবারিক আয়', 'New Family Income')
                            : context.tr('নতুন পারিবারিক খরচ', 'New Family Expense'),
                        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () async {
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
                      icon: const Icon(Icons.calendar_today_outlined, size: 15),
                      label: Text(
                        '${_selectedDate.day}/${_selectedDate.month}/${_selectedDate.year}',
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),

                // 1. Borderless Paribarik Khoroch Hero Amount Card
                Container(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: widget.isIncome
                          ? const [Color(0xFF065F46), Color(0xFF059669)]
                          : const [Color(0xFF283593), Color(0xFF3F51B5), Color(0xFF5C6BC0)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.isIncome
                            ? context.tr('মোট আয়ের পরিমাণ (৳) *', 'Total Income Amount (BDT) *')
                            : context.tr('মোট খরচের পরিমাণ (৳) *', 'Total Expense Amount (BDT) *'),
                        style: const TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.w600),
                      ),
                      Row(
                        children: [
                          const Text('৳', style: TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.bold)),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextField(
                              controller: _amountCtrl,
                              onChanged: (_) => setState(() {}),
                              keyboardType: const TextInputType.numberWithOptions(decimal: true),
                              style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.bold),
                              cursorColor: Colors.white,
                              decoration: const InputDecoration(
                                hintText: '0',
                                hintStyle: TextStyle(color: Colors.white54, fontSize: 28, fontWeight: FontWeight.bold),
                                border: InputBorder.none,
                                enabledBorder: InputBorder.none,
                                focusedBorder: InputBorder.none,
                                disabledBorder: InputBorder.none,
                                isDense: true,
                                contentPadding: EdgeInsets.symmetric(vertical: 4),
                                filled: false,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // Optional Flexible Accounting Month for Income (Defaults cleanly to Current Month)
                if (widget.isIncome) ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF0FDF4),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFBBF7D0)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          context.tr('আয়ের প্রযোজ্য মাস (ঐচ্ছিক)', 'Accounting Month (Optional)'),
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5, color: Color(0xFF166534)),
                        ),
                        const SizedBox(height: 6),
                        DropdownButtonFormField<String>(
                          isExpanded: true,
                          value: _accountingMonthKey,
                          decoration: AppLabeledField.decoration(),
                          items: [
                            DropdownMenuItem(
                              value: currKey,
                              child: Text('$currKey (${context.tr("চলতি মাস — ১ তারিখ থেকে", "Current Month")})'),
                            ),
                            DropdownMenuItem(
                              value: nextKey,
                              child: Text('$nextKey (${context.tr("পরবর্তী মাসের বেতন", "Next Month Salary")})'),
                            ),
                            DropdownMenuItem(
                              value: prevKey,
                              child: Text('$prevKey (${context.tr("পূর্বের বকেয়া", "Previous Month Due")})'),
                            ),
                          ],
                          onChanged: (v) => setState(() => _accountingMonthKey = v ?? currKey),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                ],

                // 2. কার উদ্দেশ্যে (For Whom — Expense only)
                if (!widget.isIncome) ...[
                  _SectionBox(
                    title: context.tr('কার উদ্দেশ্যে খরচ? (For Whom)', 'For Whom?'),
                    icon: Icons.people_alt_outlined,
                    color: const Color(0xFF6D28D9),
                    trailing: TextButton.icon(
                      onPressed: _openAddMemberDialog,
                      icon: const Icon(Icons.person_add_alt_1, size: 15),
                      label: Text(context.tr('সদস্য যোগ', 'Add'), style: const TextStyle(fontSize: 11.5)),
                    ),
                    child: Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: forWhomOptions.map((person) {
                        final selected = _forWhom == person;
                        return ChoiceChip(
                          selected: selected,
                          selectedColor: const Color(0xFF6D28D9).withValues(alpha: 0.16),
                          label: Text(person, style: const TextStyle(fontSize: 12)),
                          onSelected: (_) => setState(() => _forWhom = person),
                        );
                      }).toList(),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],

                // 3. কিভাবে পরিশোধ / গ্রহণ + Live Balance Impact Preview Box
                _SectionBox(
                  title: widget.isIncome
                      ? context.tr('কোথায় টাকা জমা হলো? (Wallet)', 'Received Into Wallet')
                      : context.tr('কিভাবে পরিশোধ করলেন? (Paid By)', 'Paid By (Pocket / Wallet / Card)'),
                  icon: Icons.account_balance_wallet_outlined,
                  color: const Color(0xFF1D4ED8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: sources.map((src) {
                          final selected = _paidBy == src;
                          return ChoiceChip(
                            selected: selected,
                            selectedColor: const Color(0xFF1D4ED8).withValues(alpha: 0.15),
                            label: Text(src, style: const TextStyle(fontSize: 12)),
                            onSelected: (_) => setState(() => _paidBy = src),
                          );
                        }).toList(),
                      ),
                      if (isWalletSource) ...[
                        const SizedBox(height: 8),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                          decoration: BoxDecoration(
                            color: afterWalletBal < 0
                                ? AppColors.error.withValues(alpha: 0.08)
                                : const Color(0xFFEFF6FF),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Wrap(
                            spacing: 10,
                            runSpacing: 2,
                            children: [
                              Text(
                                context.tr(
                                  'বর্তমান: ৳${currentWalletBal.toStringAsFixed(0)}',
                                  'Now: ৳${currentWalletBal.toStringAsFixed(0)}',
                                ),
                                style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600),
                              ),
                              Text(
                                context.tr(
                                  'পরবর্তী ব্যালেন্স: ৳${afterWalletBal.toStringAsFixed(0)}',
                                  'After: ৳${afterWalletBal.toStringAsFixed(0)}',
                                ),
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w800,
                                  color: afterWalletBal < 0 ? AppColors.error : const Color(0xFF1D4ED8),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // 4. Dynamic Category & Item Details (4 Expense Kinds!)
                _SectionBox(
                  title: widget.isIncome
                      ? context.tr('আয়ের উৎস ও বিবরণ', 'Income Source & Details')
                      : context.tr('ক্যাটাগরি ও খরচের ধরন অনুযায়ী বিবরণ', 'Category & Dynamic Details'),
                  icon: Icons.category_outlined,
                  color: AppColors.primary,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppLabeledField(
                        label: widget.isIncome
                            ? context.tr('আয়ের উৎস', 'Income Source')
                            : context.tr('ক্যাটাগরি', 'Category'),
                        child: DropdownButtonFormField<String>(
                          isExpanded: true,
                          value: categories.contains(_category) ? _category : categories.first,
                          decoration: AppLabeledField.decoration(),
                          items: categories.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                          onChanged: (v) => setState(() => _category = v ?? _category),
                        ),
                      ),
                      if (!widget.isIncome) ...[
                        // Quick Chips for Recharge, Transport, Bike, Medicine, Education, Baby, Utility, Clothing, Food
                        if (chips.isNotEmpty) ...[
                          const SizedBox(height: 10),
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
                        ],

                        // Transport From -> To Route Fields
                        if (kind == _ExpenseKind.transport) ...[
                          const SizedBox(height: 10),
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
                                    decoration: AppLabeledField.decoration(hint: context.tr('যেমন: ঢাকা', 'e.g. Dhaka')),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],

                        // Bazar Mode: Mega Bazar Switch + Qty * Unit * Unit Price Auto-Calc
                        if (kind == _ExpenseKind.bazar) ...[
                          const SizedBox(height: 8),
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
                        ],

                        const SizedBox(height: 8),
                        AppLabeledField(
                          label: context.tr('পণ্য / বিবরণ (Item)', 'Item'),
                          child: TextField(
                            controller: _itemCtrl,
                            decoration: AppLabeledField.decoration(
                              hint: context.tr('যেমন: মিনিকেট চাল / রুই মাছ / ওষুধ', 'e.g. Rice / Fish / Medicine'),
                            ).copyWith(
                              suffixIcon: voiceEnabled
                                  ? IconButton(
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
                                    )
                                  : null,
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
                      const SizedBox(height: 10),
                      AppLabeledField(
                        label: context.tr('বিবরণ / নোট', 'Note'),
                        child: TextField(
                          controller: _noteCtrl,
                          maxLines: 2,
                          decoration: AppLabeledField.decoration(
                            hint: context.tr('অতিরিক্ত কোনো তথ্য থাকলে লিখুন', 'Optional note'),
                          ).copyWith(
                            suffixIcon: voiceEnabled
                                ? IconButton(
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
                                  )
                                : null,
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
                ),

                const SizedBox(height: 16),
                SizedBox(
                  height: 48,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: widget.isIncome ? AppColors.primary : const Color(0xFF3F51B5),
                      foregroundColor: Colors.white,
                    ),
                    icon: const Icon(Icons.check_circle_outline),
                    label: Text(
                      widget.isIncome
                          ? context.tr('আয় সংরক্ষণ করুন', 'Save Income')
                          : context.tr('খরচ সংরক্ষণ করুন', 'Save Expense'),
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                    ),
                    onPressed: _save,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SectionBox extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color color;
  final Widget child;
  final Widget? trailing;

  const _SectionBox({
    required this.title,
    required this.icon,
    required this.color,
    required this.child,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.35), width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.09),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(12.5)),
            ),
            child: Row(
              children: [
                CircleAvatar(radius: 12, backgroundColor: color, child: Icon(icon, size: 14, color: Colors.white)),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: color),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                ?trailing,
              ],
            ),
          ),
          Padding(padding: const EdgeInsets.all(12), child: child),
        ],
      ),
    );
  }
}
