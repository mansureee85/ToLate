import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../app/app_colors.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/speech/speech_input_service.dart';
import '../../../../core/widgets/app_labeled_field.dart';
import '../../../../data/repositories/family_finance_repository.dart';
import '../../domain/family_voice_parser.dart';

/// All-in-one Paribarik Khoroch Voice Smart Entry Sheet:
/// Speak -> instantly parses and shows editable structured review card
/// (Amount, Date, For Whom, Paid By + Balance Impact, Category & Item)
/// -> 1-tap Confirm & Save directly into FamilyFinanceRepository!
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

  bool _isParsed = false;
  bool _isIncome = false;
  DateTime _selectedDate = DateTime.now();
  String _forWhom = 'পরিবার (Family)';
  String _paidBy = FamilyFinanceRepository.defaultWallets.first;
  String _category = FamilyFinanceRepository.expenseCategories.first;
  double? _quantity;
  String _unit = '';

  @override
  void dispose() {
    _spokenCtrl.dispose();
    _amountCtrl.dispose();
    _itemCtrl.dispose();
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
      _isIncome = parsed.isIncome;
      _selectedDate = parsed.date;
      _forWhom = parsed.forWhom;
      _paidBy = parsed.paidBy;
      _category = parsed.category;
      _itemCtrl.text = parsed.item;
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
        fieldHint: 'Bengali or English family expense or income voice entry with amount, item, person, and wallet',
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

  Future<void> _confirmAndSave() async {
    final amt = double.tryParse(_amountCtrl.text.trim()) ?? 0;
    if (amt <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.trRead('সঠিক টাকার পরিমাণ লিখুন', 'Enter a valid amount'))),
      );
      return;
    }

    await context.read<FamilyFinanceRepository>().addTransaction(
          isIncome: _isIncome,
          category: _category,
          amount: amt,
          note: _spokenCtrl.text.trim(),
          date: _selectedDate,
          paidBy: _paidBy,
          forWhom: _isIncome ? 'পরিবার (Family)' : _forWhom,
          item: _itemCtrl.text.trim(),
          quantity: _quantity,
          unit: _unit,
        );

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

  @override
  Widget build(BuildContext context) {
    final speech = context.watch<SpeechInputService>();
    final repo = context.watch<FamilyFinanceRepository>();
    final categories = _isIncome
        ? repo.incomeSourceOptions
        : FamilyFinanceRepository.expenseCategories;
    final sources = _isIncome
        ? FamilyFinanceRepository.defaultWallets
        : repo.paymentSourceOptions;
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
          constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.86),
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

                // Mic button + live speech box
                Center(
                  child: Column(
                    children: [
                      GestureDetector(
                        onTap: _toggleListen,
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 220),
                          width: 68,
                          height: 68,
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

                // Spoken text field + manual Parse button
                TextField(
                  controller: _spokenCtrl,
                  maxLines: 2,
                  decoration: AppLabeledField.decoration(
                    hint: context.tr(
                      'যেমন: আজ আমার মেয়ের জন্য ওষুধ কিনেছি ৫০০ টাকা',
                      'e.g. Bought medicine for daughter 500 taka from bKash',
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

                // Example quick phrases before parsing
                if (!_isParsed) ...[
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: const [
                      'আজ আমার মেয়ের জন্য ওষুধ কিনেছি ৫০০ টাকা',
                      '২ কেজি রুই মাছ ৬০০ টাকা বিকাশ থেকে',
                      'মাসিক বেতন ৪৫০০০ টাকা ব্যাংকে পেলাম',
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

                // INSTANT STRUCTURED PREVIEW & CONFIRM CARD (Paribarik Khoroch style!)
                if (_isParsed) ...[
                  const SizedBox(height: 14),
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
                                _isIncome
                                    ? context.tr('আয় (Income)', 'Income')
                                    : context.tr('খরচ (Expense)', 'Expense'),
                                style: const TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w700),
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

                        // কার উদ্দেশ্যে (For Whom)
                        if (!_isIncome) ...[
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

                        // কোথা থেকে টাকা কাটবে / কোথায় জমা হবে (Paid By + Live Balance Impact)
                        AppLabeledField(
                          label: _isIncome
                              ? context.tr('কোথায় জমা হবে?', 'Received Into')
                              : context.tr('কোথা থেকে টাকা কাটবে?', 'Paid From (Wallet / Card)'),
                          child: DropdownButtonFormField<String>(
                            isExpanded: true,
                            value: sources.contains(_paidBy) ? _paidBy : sources.first,
                            decoration: AppLabeledField.decoration(),
                            items: sources
                                .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                                .toList(),
                            onChanged: (v) => setState(() => _paidBy = v ?? _paidBy),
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
                        ],
                        const SizedBox(height: 10),

                        // কী কাজে / ক্যাটাগরি ও আইটেম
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
