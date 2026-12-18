import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../app/app_colors.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/services/ai_config_service.dart';
import '../../../../core/widgets/app_labeled_field.dart';
import '../../../../core/widgets/voice_input_sheet.dart';
import '../../../../data/repositories/family_finance_repository.dart';

/// Full Paribarik Khoroch themed Income/Expense entry bottom sheet with:
/// - Indigo Hero Amount Card (৳)
/// - কার উদ্দেশ্যে (forWhom) + custom family member add
/// - কিভাবে (paidBy: Cash, Bank, bKash, Nagad, Rocket, Credit Card)
/// - ক্যাটাগরি, পণ্য/আইটেম, পরিমাণ, একক (কেজি/লিটার/পিস), নোট (ভয়েসসহ)
/// - বিশেষ অনুষ্ঠান/সফর ট্যাগ এবং অফিস/ফেরতযোগ্য (Reimbursable) টগল
class FamilyTransactionEntrySheet extends StatefulWidget {
  final bool isIncome;

  const FamilyTransactionEntrySheet({super.key, required this.isIncome});

  static Future<void> show(BuildContext context, {required bool isIncome}) {
    return showModalBottomSheet(
      context: context,
      useRootNavigator: true,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => FamilyTransactionEntrySheet(isIncome: isIncome),
    );
  }

  @override
  State<FamilyTransactionEntrySheet> createState() => _FamilyTransactionEntrySheetState();
}

class _FamilyTransactionEntrySheetState extends State<FamilyTransactionEntrySheet> {
  final _amountCtrl = TextEditingController();
  final _itemCtrl = TextEditingController();
  final _qtyCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();
  final _eventCtrl = TextEditingController();

  late String _category;
  String _paidBy = 'নগদ (Cash)';
  String _forWhom = 'পরিবার (Family)';
  String _unit = '';
  bool _isReimbursable = false;

  @override
  void initState() {
    super.initState();
    _category = widget.isIncome
        ? FamilyFinanceRepository.incomeCategories.first
        : FamilyFinanceRepository.expenseCategories.first;
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _itemCtrl.dispose();
    _qtyCtrl.dispose();
    _noteCtrl.dispose();
    _eventCtrl.dispose();
    super.dispose();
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
          paidBy: _paidBy,
          forWhom: _forWhom,
          item: _itemCtrl.text,
          quantity: double.tryParse(_qtyCtrl.text.trim()),
          unit: _unit,
          eventName: _eventCtrl.text,
          isReimbursable: !widget.isIncome && _isReimbursable,
        );

    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final repo = context.watch<FamilyFinanceRepository>();
    final categories = widget.isIncome
        ? FamilyFinanceRepository.incomeCategories
        : FamilyFinanceRepository.expenseCategories;
    final sources = widget.isIncome
        ? FamilyFinanceRepository.defaultWallets
        : repo.paymentSourceOptions;
    final forWhomOptions = repo.forWhomOptions;
    final voiceEnabled = context.read<AiConfigService>().isVoiceEnabled;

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
          constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.84),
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
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),

              // 1. Paribarik Khoroch Indigo Hero Amount Card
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

              // 2. কার উদ্দেশ্যে (For Whom)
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
                        onSelected: (_) => setState(() {
                          _forWhom = person;
                          if (person.contains('অফিস')) _isReimbursable = true;
                        }),
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(height: 12),
              ],

              // 3. কিভাবে পরিশোধ / গ্রহণ (Payment Source / Wallet / Card)
              _SectionBox(
                title: widget.isIncome
                    ? context.tr('কোথায় টাকা জমা হলো? (Wallet)', 'Received Into Wallet')
                    : context.tr('কিভাবে পরিশোধ করলেন? (Paid By)', 'Paid By (Wallet / Card)'),
                icon: Icons.account_balance_wallet_outlined,
                color: const Color(0xFF1D4ED8),
                child: Wrap(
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
              ),
              const SizedBox(height: 12),

              // 4. ক্যাটাগরি ও পণ্যের বিবরণ (Category, Item, Qty, Unit, Note)
              _SectionBox(
                title: widget.isIncome
                    ? context.tr('আয়ের উৎস ও বিবরণ', 'Income Source & Details')
                    : context.tr('ক্যাটাগরি ও পণ্যের বিবরণ', 'Category & Item Details'),
                icon: Icons.category_outlined,
                color: AppColors.primary,
                child: Column(
                  children: [
                    AppLabeledField(
                      label: context.tr('ক্যাটাগরি', 'Category'),
                      child: DropdownButtonFormField<String>(
                        isExpanded: true,
                        value: categories.contains(_category) ? _category : categories.first,
                        decoration: AppLabeledField.decoration(),
                        items: categories.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                        onChanged: (v) => setState(() => _category = v ?? _category),
                      ),
                    ),
                    if (!widget.isIncome) ...[
                      const SizedBox(height: 10),
                      AppLabeledField(
                        label: context.tr('পণ্য / আইটেমের নাম (ঐচ্ছিক)', 'Item Name (Optional)'),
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
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: AppLabeledField(
                              label: context.tr('পরিমাণ (ঐচ্ছিক)', 'Qty'),
                              child: TextField(
                                controller: _qtyCtrl,
                                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                decoration: AppLabeledField.decoration(hint: '2'),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: AppLabeledField(
                              label: context.tr('একক (Unit)', 'Unit'),
                              child: DropdownButtonFormField<String>(
                                isExpanded: true,
                                value: _unit,
                                decoration: AppLabeledField.decoration(),
                                items: FamilyFinanceRepository.commonUnits
                                    .map((u) => DropdownMenuItem(
                                          value: u,
                                          child: Text(u.isEmpty ? context.tr('নির্বাচন', 'None') : u),
                                        ))
                                    .toList(),
                                onChanged: (v) => setState(() => _unit = v ?? ''),
                              ),
                            ),
                          ),
                        ],
                      ),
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
                                      title: context.trRead('খরচ বা আয়ের বিবরণ বলুন', 'Speak Transaction Note'),
                                      exampleHint: context.trRead('বিস্তারিত বলুন', 'Speak details'),
                                      fieldHint: 'Family finance note',
                                      samplePhrases: const [
                                        'মাসিক কাঁচাবাজার ও মুরগি কেনা',
                                        'বাচ্চার স্কুলের মাসিক বেতন',
                                        'অফিসের কাজে যাতায়াত ভাড়া',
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
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // 5. বিশেষ অনুষ্ঠান / সফর ও অফিস রিইম্বার্সমেন্ট
              if (!widget.isIncome)
                _SectionBox(
                  title: context.tr('বিশেষ অনুষ্ঠান / অফিস হিসাব (ঐচ্ছিক)', 'Event / Office Reimbursement'),
                  icon: Icons.celebration_outlined,
                  color: const Color(0xFFD97706),
                  child: Column(
                    children: [
                      AppLabeledField(
                        label: context.tr('অনুষ্ঠান / সফর ট্যাগ', 'Event / Trip Tag'),
                        child: TextField(
                          controller: _eventCtrl,
                          decoration: AppLabeledField.decoration(
                            hint: context.tr('যেমন: ঈদ শপিং / ঢাকা সফর / বিয়ে', 'e.g. Eid Shopping / Dhaka Trip'),
                          ),
                        ),
                      ),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        activeColor: AppColors.primary,
                        value: _isReimbursable,
                        onChanged: (v) => setState(() => _isReimbursable = v),
                        title: Text(
                          context.tr('অফিস / অন্যের কাছ থেকে ফেরতযোগ্য?', 'Reimbursable from Office/Others?'),
                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                        ),
                      ),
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
