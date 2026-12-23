import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import '../../../../app/constants/app_constants.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../shared/controllers/finance_provider.dart';
import '../../../../shared/enums/transaction_type.dart';
import '../../../../shared/models/transaction_model.dart';
import '../../../../shared/utils/custom_dropdown_helper.dart';
import '../../../../shared/widgets/balance_impact_preview_box.dart';
import '../../../expense/ai/receipt_parser.dart';
import '../../../expense/ai/receipt_transport_fields.dart';
import '../../../office/constants/office_colleagues.dart';
import '../models/parsed_statement_item.dart';

class StatementReviewScreen extends StatefulWidget {
  final String cardOrBankName;
  final List<ParsedStatementItem> items;

  const StatementReviewScreen({
    super.key,
    required this.cardOrBankName,
    required this.items,
  });

  @override
  State<StatementReviewScreen> createState() => _StatementReviewScreenState();
}

class _StatementReviewScreenState extends State<StatementReviewScreen> {
  late List<ParsedStatementItem> _items;
  late String _paidBy;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _items = List.from(widget.items);
    _paidBy = widget.cardOrBankName;
  }

  double get _totalAmount => _items.fold(0.0, (s, i) => s + i.amount);

  InputDecoration _boxDeco({String? prefixText, String? hintText, Widget? prefixIcon}) => InputDecoration(
        prefixText: prefixText,
        hintText: hintText,
        prefixIcon: prefixIcon,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(9), borderSide: BorderSide(color: Colors.grey.shade300)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(9), borderSide: BorderSide(color: Colors.grey.shade300)),
      );

  Widget _labeled(String label, Widget field) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 2, bottom: 4),
            child: Text(label, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: Colors.blueGrey.shade800)),
          ),
          field,
        ],
      );

  Future<void> _saveItems(List<ParsedStatementItem> itemsToSave, {bool popAfter = true}) async {
    final valid = itemsToSave.where((i) => i.amount > 0).toList();
    if (valid.isEmpty) return;
    setState(() => _isSaving = true);
    final finance = context.read<FinanceProvider>();
    final isCard = _paidBy.toLowerCase().contains('card');

    for (final item in valid) {
      await finance.addTransaction(TransactionModel(
        id: const Uuid().v4(),
        type: isCard ? TransactionType.creditCardPurchase : TransactionType.expense,
        date: item.date,
        amount: item.amount,
        paidBy: _paidBy,
        enteredBy: finance.settings.activeUser,
        forWhom: item.forWhom,
        category: item.category,
        subcategory: 'Statement Import',
        item: item.merchant.trim().isNotEmpty ? item.merchant.trim() : item.category,
        note: 'স্টেটমেন্ট: $_paidBy',
      ));
    }

    if (!mounted) return;
    setState(() => _isSaving = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('✅ ${valid.length}টি লেনদেন সেভ হয়েছে!'),
        backgroundColor: AppColors.incomeGreen,
      ),
    );
    if (popAfter) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final finance = context.watch<FinanceProvider>();
    final accountOptions = <String>{
      widget.cardOrBankName,
      ...finance.accounts.map((a) => a.name),
      ...finance.creditCards.map((c) => c.name),
      AppConstants.cardBrac,
      AppConstants.cardMeghna,
      AppConstants.accountPubaliBank,
      AppConstants.accountMansurPocket,
      AppConstants.accountBkash,
      AppConstants.accountNagad,
      AppConstants.accountRocket,
    }.toList();
    if (!accountOptions.contains(_paidBy)) _paidBy = accountOptions.first;

    final memberOptions = <String>{
      'Family',
      'Office',
      ...finance.familyMembers.map((m) => m.name),
      AppConstants.userMansur,
      AppConstants.userSarmin,
    }.toList();

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),
      appBar: AppBar(title: Text('Statement Review (${_items.length})')),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
          decoration: BoxDecoration(
            color: Colors.white,
            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.06), blurRadius: 8, offset: const Offset(0, -2))],
          ),
          child: FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: AppColors.incomeGreen, padding: const EdgeInsets.symmetric(vertical: 13)),
            onPressed: (_isSaving || _items.isEmpty) ? null : () => _saveItems(_items),
            icon: _isSaving
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                : const Icon(Icons.done_all),
            label: Text(
              'সব সেভ করুন (${_items.length}টি • ${CurrencyFormatter.format(_totalAmount)})',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
            ),
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          ...List.generate(_items.length, (idx) {
            final it = _items[idx];
            final baseCats = CustomDropdownHelper.options(finance, 'cat:', OfficeColleagues.voiceCategories);
            final catOptions = <String>{...baseCats, it.category}.toList();
            final safeMember = memberOptions.contains(it.forWhom) ? it.forWhom : 'Family';
            final isTransport = it.category.toLowerCase().contains('transport') || it.category.toLowerCase().contains('ticket');

            return Card(
              key: ValueKey('stmt_${idx}_${it.hashCode}'),
              elevation: 0,
              color: Colors.white,
              margin: const EdgeInsets.only(bottom: 10),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: Colors.grey.shade200)),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 12,
                          backgroundColor: AppColors.cardIndigo.withOpacity(0.12),
                          child: Text('${idx + 1}', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.cardIndigo)),
                        ),
                        const SizedBox(width: 8),
                        const Text('লেনদেন বিবরণ', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                        const Spacer(),
                        IconButton(
                          icon: const Icon(Icons.check_circle_outline, size: 20, color: AppColors.incomeGreen),
                          tooltip: 'শুধু এইটা সেভ করুন',
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                          onPressed: () async {
                            await _saveItems([it], popAfter: _items.length == 1);
                            if (mounted && _items.length > 1) setState(() => _items.removeAt(idx));
                          },
                        ),
                        const SizedBox(width: 10),
                        IconButton(
                          icon: const Icon(Icons.delete_outline, size: 20, color: Colors.redAccent),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                          onPressed: () => setState(() => _items.removeAt(idx)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    if (isTransport)
                      Builder(builder: (_) {
                        final adapter = ReceiptLineItem(item: it.merchant, amount: it.amount, category: it.category, forWhom: it.forWhom);
                        return ReceiptTransportFields(
                          key: ValueKey('stmt_tr_${idx}_${it.category}'),
                          item: adapter,
                          boxDeco: _boxDeco,
                          onChanged: () => it.merchant = adapter.item,
                        );
                      })
                    else
                      _labeled(
                        'বিবরণ / মার্চেন্ট',
                        TextFormField(
                          initialValue: it.merchant,
                          decoration: _boxDeco(hintText: 'যেমন: Bangladesh Railway'),
                          onChanged: (v) => it.merchant = v,
                        ),
                      ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: _labeled(
                            'টাকা (৳)',
                            TextFormField(
                              initialValue: it.amount % 1 == 0 ? it.amount.toInt().toString() : it.amount.toString(),
                              keyboardType: const TextInputType.numberWithOptions(decimal: true),
                              decoration: _boxDeco(prefixText: '৳ '),
                              onChanged: (v) => setState(() => it.amount = double.tryParse(v.trim()) ?? 0),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _labeled(
                            'তারিখ (Date)',
                            InkWell(
                              onTap: () async {
                                final d = await showDatePicker(
                                  context: context,
                                  initialDate: it.date,
                                  firstDate: DateTime(2020),
                                  lastDate: DateTime.now().add(const Duration(days: 365)),
                                );
                                if (d != null) setState(() => it.date = d);
                              },
                              child: InputDecorator(
                                decoration: _boxDeco(prefixIcon: const Icon(Icons.calendar_today, size: 15, color: AppColors.cardIndigo)),
                                child: Text(DateFormatter.formatShortDate(it.date), style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: _labeled(
                            'ক্যাটাগরি',
                            DropdownButtonFormField<String>(
                              value: it.category,
                              isExpanded: true,
                              decoration: _boxDeco(),
                              items: catOptions.map((c) => DropdownMenuItem(value: c, child: Text(c, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12.5)))).toList(),
                              onChanged: (v) { if (v != null) setState(() => it.category = v); },
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _labeled(
                            'কার জন্য',
                            DropdownButtonFormField<String>(
                              value: safeMember,
                              isExpanded: true,
                              decoration: _boxDeco(),
                              items: memberOptions.map((m) => DropdownMenuItem(value: m, child: Text(m, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12.5)))).toList(),
                              onChanged: (v) { if (v != null) setState(() => it.forWhom = v); },
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          }),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.cardIndigo.withOpacity(0.28)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('সর্বমোট (${_items.length}টি লেনদেন)', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                    Text(CurrencyFormatter.format(_totalAmount), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 19, color: AppColors.cardIndigo)),
                  ],
                ),
                const Divider(height: 20),
                _labeled(
                  'কোন অ্যাকাউন্ট / কার্ড থেকে কাটবে (Paid By)',
                  DropdownButtonFormField<String>(
                    value: _paidBy,
                    isExpanded: true,
                    decoration: _boxDeco(prefixIcon: const Icon(Icons.credit_card, size: 18, color: AppColors.cardIndigo)),
                    items: accountOptions.map((a) => DropdownMenuItem(value: a, child: Text(a, overflow: TextOverflow.ellipsis))).toList(),
                    onChanged: (v) { if (v != null) setState(() => _paidBy = v); },
                  ),
                ),
                const SizedBox(height: 10),
                BalanceImpactPreviewBox(finance: finance, sourceName: _paidBy, amount: _totalAmount),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}
