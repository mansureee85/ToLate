import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import '../../../app/constants/app_constants.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../shared/controllers/finance_provider.dart';
import '../../../shared/enums/transaction_type.dart';
import '../../../shared/models/transaction_model.dart';
import '../../../shared/utils/custom_dropdown_helper.dart';
import '../../../shared/widgets/balance_impact_preview_box.dart';
import '../../../shared/widgets/transport_location_field.dart';
import '../../ai/voice/voice_quantity_parser.dart';
import '../../office/constants/office_colleagues.dart';
import '../presentation/utils/expense_formatter.dart';
import 'receipt_parser.dart';
import 'receipt_review_controller.dart';
import 'receipt_transport_fields.dart';

class ReceiptReviewScreen extends StatefulWidget {
  final ParsedReceiptResult parsedResult;
  final String? imagePath;

  const ReceiptReviewScreen({
    super.key,
    required this.parsedResult,
    this.imagePath,
  });

  @override
  State<ReceiptReviewScreen> createState() => _ReceiptReviewScreenState();
}

class _ReceiptReviewScreenState extends State<ReceiptReviewScreen> {
  late final ReceiptReviewController _controller;

  @override
  void initState() {
    super.initState();
    _controller = ReceiptReviewController(parsedResult: widget.parsedResult);
    if (AppConstants.isSarminLockedBuild) {
      _controller.paidBy = AppConstants.accountSarminMoney;
    } else if (_controller.paidBy.trim().isEmpty) {
      _controller.paidBy = AppConstants.accountMansurPocket;
    }
  }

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

  static const _noUnitCategories = {
    'Education', 'Transport', 'Transport & Ticket', 'Bills', 'Home Rent',
    'Office Personal', 'Office Meal', 'Charity / Donation', 'Salary', 'Income', 'Other',
  };

  List<String> _unitsForCategory(String cat) {
    if (_noUnitCategories.contains(cat)) return const [];
    if (cat == 'Medical' || cat == 'Medicine') return const ['strip', 'bottle', 'pcs', 'box'];
    if (cat == 'Bike Fuel') return const ['ltr'];
    if (cat == 'Shopping' || cat == 'Electronics') return const ['pcs', 'box', 'packet'];
    return VoiceQuantityParser.units;
  }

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

  void _openReceiptViewer() {
    final path = widget.imagePath;
    if (path == null || !File(path).existsSync()) return;
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.black,
        insetPadding: const EdgeInsets.all(12),
        child: Stack(
          children: [
            InteractiveViewer(
              minScale: 0.8,
              maxScale: 4.0,
              child: Center(child: Image.file(File(path), fit: BoxFit.contain)),
            ),
            Positioned(
              top: 8,
              right: 8,
              child: CircleAvatar(
                backgroundColor: Colors.black54,
                child: IconButton(
                  icon: const Icon(Icons.close, color: Colors.white),
                  onPressed: () => Navigator.pop(ctx),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _saveAll() async {
    final validItems = _controller.items.where((i) => i.amount > 0).toList();
    if (validItems.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('কমপক্ষে একটি আইটেমের সঠিক টাকা লিখুন।')),
      );
      return;
    }

    setState(() => _controller.isSaving = true);
    final finance = context.read<FinanceProvider>();
    final paidBy = AppConstants.isSarminLockedBuild ? AppConstants.accountSarminMoney : _controller.paidBy;
    final isCard = paidBy.toLowerCase().contains('card');

    for (final item in validItems) {
      final hasQty = item.quantity != null && item.quantity! > 0;
      final unit = (item.unit != null && item.unit!.trim().isNotEmpty) ? item.unit!.trim() : 'pcs';
      await finance.addTransaction(TransactionModel(
        id: const Uuid().v4(),
        type: isCard ? TransactionType.creditCardPurchase : TransactionType.expense,
        date: _controller.selectedDate,
        amount: item.amount,
        quantity: hasQty ? item.quantity : null,
        unit: hasQty ? unit : null,
        unitPrice: hasQty ? item.amount / item.quantity! : null,
        paidBy: paidBy,
        enteredBy: finance.settings.activeUser,
        forWhom: item.forWhom ?? 'Family',
        category: item.category ?? 'Grocery',
        subcategory: 'Receipt Scan',
        item: item.item.trim().isNotEmpty ? item.item.trim() : (item.category ?? 'Grocery'),
        note: _controller.merchant.isNotEmpty ? 'রিসিট: ${_controller.merchant}' : 'AI Receipt Scan',
      ));
      await TransportLocationHelper.rememberFromText(finance, item.item);
    }

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('✅ ${validItems.length}টি আইটেম (মোট ৳${_controller.totalAmount.toStringAsFixed(0)}) সেভ হয়েছে!'),
          backgroundColor: Colors.green.shade700,
        ),
      );
      Navigator.pop(context, true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final finance = context.watch<FinanceProvider>();
    final isSarmin = AppConstants.isSarminLockedBuild ||
        finance.settings.activeUser.toLowerCase().contains('sarmin') ||
        finance.settings.activeUser.toLowerCase().contains('sharmin');

    final accountOptions = isSarmin
        ? <String>[AppConstants.accountSarminMoney]
        : <String>{
            ...finance.accounts.map((a) => a.name),
            ...finance.creditCards.map((c) => c.name),
            AppConstants.accountMansurPocket,
            AppConstants.accountPubaliBank,
            AppConstants.cardBrac,
            AppConstants.cardMeghna,
            AppConstants.accountBkash,
            AppConstants.accountNagad,
            AppConstants.accountRocket,
          }.toList();
    final safePaidBy = accountOptions.contains(_controller.paidBy) ? _controller.paidBy : accountOptions.first;
    if (_controller.paidBy != safePaidBy) _controller.paidBy = safePaidBy;

    final memberOptions = isSarmin
        ? <String>['Family', 'Samia Rahman', 'Saria Rahman', 'Mayaz Rahman', AppConstants.userMansur, AppConstants.userSarmin]
        : <String>{
            'Family',
            'Office',
            ...finance.familyMembers.map((m) => m.name),
            AppConstants.userMansur,
            AppConstants.userSarmin,
          }.toList();

    final hasReceiptImage = widget.imagePath != null && File(widget.imagePath!).existsSync();

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        return Scaffold(
          backgroundColor: const Color(0xFFF5F7FB),
          appBar: AppBar(
            title: const Padding(
              padding: EdgeInsets.only(right: 44),
              child: Text('AI Receipt Review', overflow: TextOverflow.ellipsis),
            ),
          ),
          bottomNavigationBar: SafeArea(
            child: Container(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.06), blurRadius: 8, offset: const Offset(0, -2))],
              ),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 13)),
                      child: const Text('বাতিল'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFF3F51B5),
                        padding: const EdgeInsets.symmetric(vertical: 13),
                      ),
                      onPressed: _controller.isSaving ? null : _saveAll,
                      icon: _controller.isSaving
                          ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                          : const Icon(Icons.check_circle_outline, size: 19),
                      label: Text(
                        'সব সেভ করুন (${ExpenseFormatter.formatCurrency(_controller.totalAmount)})',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          body: ListView(
            padding: const EdgeInsets.all(14),
            children: [
              // Merchant Header + View Receipt Image button
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFEDE7F6),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.receipt_long, color: Color(0xFF5E35B1), size: 28),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _controller.merchant.isNotEmpty ? _controller.merchant : 'রিসিটের বিবরণ',
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15.5),
                          ),
                          Text(
                            'মোট ${_controller.items.length}টি আইটেম • ${DateFormatter.formatShortDate(_controller.selectedDate)}',
                            style: const TextStyle(color: Color(0xFF4B5563), fontSize: 12.5),
                          ),
                        ],
                      ),
                    ),
                    if (hasReceiptImage)
                      FilledButton.tonalIcon(
                        onPressed: _openReceiptViewer,
                        icon: const Icon(Icons.image_outlined, size: 17),
                        label: const Text('রিসিট দেখুন', style: TextStyle(fontSize: 12)),
                        style: FilledButton.styleFrom(visualDensity: VisualDensity.compact),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('আইটেম তালিকা (রিভিউ ও এডিট):', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14.5)),
                  TextButton.icon(
                    onPressed: () => _controller.addItem(ReceiptLineItem(item: '', amount: 0, unit: 'pcs', category: 'Grocery', forWhom: 'Family')),
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('আইটেম যোগ'),
                    style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
                  ),
                ],
              ),
              const SizedBox(height: 6),

              // Clean item cards (NO "HIGH CONFIDENCE" badge!)
              ...List.generate(_controller.items.length, (idx) {
                final item = _controller.items[idx];
                final baseCats = CustomDropdownHelper.options(finance, 'cat:', OfficeColleagues.voiceCategories);
                final catOptions = <String>[
                  ...baseCats,
                  if (item.category != null && item.category!.trim().isNotEmpty && !baseCats.contains(item.category))
                    item.category!.trim(),
                ];
                final safeCat = (item.category != null && catOptions.contains(item.category)) ? item.category! : 'Grocery';
                final baseUnits = _unitsForCategory(safeCat);
                final showQtyUnit = baseUnits.isNotEmpty;
                final unitOptions = showQtyUnit
                    ? <String>[
                        ...baseUnits,
                        if (item.unit != null && item.unit!.trim().isNotEmpty && !baseUnits.contains(item.unit))
                          item.unit!.trim(),
                      ]
                    : const <String>[];
                final safeUnit = showQtyUnit
                    ? ((item.unit != null && unitOptions.contains(item.unit)) ? item.unit! : unitOptions.first)
                    : '';
                final safeMember = (item.forWhom != null && memberOptions.contains(item.forWhom)) ? item.forWhom! : 'Family';

                return Card(
                  key: ValueKey('receipt_item_${idx}_${_controller.amountRevision}'),
                  elevation: 0,
                  color: Colors.white,
                  margin: const EdgeInsets.only(bottom: 10),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(color: Colors.grey.shade200),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            CircleAvatar(
                              radius: 12,
                              backgroundColor: const Color(0xFF3F51B5).withOpacity(0.12),
                              child: Text('${idx + 1}', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF3F51B5))),
                            ),
                            const SizedBox(width: 8),
                            const Text('আইটেম বিবরণ', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                            const Spacer(),
                            IconButton(
                              icon: const Icon(Icons.delete_outline, size: 19, color: Colors.redAccent),
                              onPressed: () => _controller.removeItem(idx),
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        if (safeCat.toLowerCase().contains('transport') || safeCat.toLowerCase().contains('ticket'))
                          ReceiptTransportFields(
                            key: ValueKey('transport_fields_${idx}_$safeCat'),
                            item: item,
                            boxDeco: _boxDeco,
                            onChanged: () => setState(() {}),
                          )
                        else
                          _labeled(
                            'আইটেমের নাম',
                            TextFormField(
                              initialValue: item.item,
                              decoration: _boxDeco(hintText: 'যেমন: মিনিকেট চাল'),
                              onChanged: (val) => item.item = val,
                            ),
                          ),
                        const SizedBox(height: 8),
                        if (showQtyUnit)
                          Row(
                            children: [
                              Expanded(
                                flex: 2,
                                child: _labeled(
                                  'পরিমাণ',
                                  TextFormField(
                                    initialValue: item.quantity != null
                                        ? (item.quantity! % 1 == 0 ? item.quantity!.toInt().toString() : item.quantity.toString())
                                        : '',
                                    decoration: _boxDeco(hintText: '1'),
                                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                    onChanged: (val) => item.quantity = double.tryParse(val.trim()),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                flex: 2,
                                child: _labeled(
                                  'একক (Unit)',
                                  DropdownButtonFormField<String>(
                                    value: safeUnit,
                                    isExpanded: true,
                                    decoration: _boxDeco(),
                                    items: unitOptions.map((u) => DropdownMenuItem(value: u, child: Text(u, style: const TextStyle(fontSize: 13)))).toList(),
                                    onChanged: (v) {
                                      if (v != null) setState(() => item.unit = v);
                                    },
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                flex: 3,
                                child: _labeled(
                                  'টাকা (৳)',
                                  TextFormField(
                                    initialValue: item.amount % 1 == 0 ? item.amount.toInt().toString() : item.amount.toString(),
                                    decoration: _boxDeco(prefixText: '৳ '),
                                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                    onChanged: (val) {
                                      item.amount = double.tryParse(val.trim()) ?? 0.0;
                                      setState(() {});
                                    },
                                  ),
                                ),
                              ),
                            ],
                          )
                        else
                          _labeled(
                            'টাকা (৳)',
                            TextFormField(
                              initialValue: item.amount % 1 == 0 ? item.amount.toInt().toString() : item.amount.toString(),
                              decoration: _boxDeco(prefixText: '৳ '),
                              keyboardType: const TextInputType.numberWithOptions(decimal: true),
                              onChanged: (val) {
                                item.amount = double.tryParse(val.trim()) ?? 0.0;
                                setState(() {});
                              },
                            ),
                          ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: _labeled(
                                'ক্যাটাগরি',
                                DropdownButtonFormField<String>(
                                  value: safeCat,
                                  isExpanded: true,
                                  decoration: _boxDeco(),
                                  items: catOptions.map((c) => DropdownMenuItem(value: c, child: Text(c, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12.5)))).toList(),
                                  onChanged: (v) {
                                    if (v != null) {
                                      setState(() {
                                        item.category = v;
                                        final nextUnits = _unitsForCategory(v);
                                        if (nextUnits.isEmpty) {
                                          item.quantity = null;
                                          item.unit = null;
                                        } else if (item.unit == null || !nextUnits.contains(item.unit)) {
                                          item.unit = nextUnits.first;
                                        }
                                      });
                                    }
                                  },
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
                                  onChanged: (v) {
                                    if (v != null) setState(() => item.forWhom = v);
                                  },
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

              // Bottom Summary Card: Grand Total + Date + Paid By Account + Balance Impact
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFF3F51B5).withOpacity(0.28)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (_controller.hasDiscount) ...[
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'মোট (${_controller.items.length}টি আইটেম)',
                            style: TextStyle(fontSize: 13.5, color: Colors.grey.shade700, fontWeight: FontWeight.w500),
                          ),
                          Text(
                            ExpenseFormatter.formatCurrency(
                              _controller.originalSubtotal ?? (_controller.totalAmount + _controller.discount),
                            ),
                            style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, color: Colors.grey.shade800),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'ডিসকাউন্ট (বাদ)',
                            style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: Colors.green.shade700),
                          ),
                          Text(
                            '- ${ExpenseFormatter.formatCurrency(_controller.discount)}',
                            style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.bold, color: Colors.green.shade700),
                          ),
                        ],
                      ),
                      const Divider(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'সর্বমোট (ডিসকাউন্ট বাদে)',
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15.5),
                          ),
                          Text(
                            ExpenseFormatter.formatCurrency(_controller.totalAmount),
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 22, color: Color(0xFF3F51B5)),
                          ),
                        ],
                      ),
                    ] else
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('সর্বমোট (${_controller.items.length}টি আইটেম)', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                          Text(
                            ExpenseFormatter.formatCurrency(_controller.totalAmount),
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 20, color: Color(0xFF3F51B5)),
                          ),
                        ],
                      ),
                    const Divider(height: 20),
                    _labeled(
                      'তারিখ (Date)',
                      InkWell(
                        onTap: () async {
                          final picked = await showDatePicker(
                            context: context,
                            initialDate: _controller.selectedDate,
                            firstDate: DateTime(2020),
                            lastDate: DateTime.now().add(const Duration(days: 365)),
                          );
                          if (picked != null) _controller.setDate(picked);
                        },
                        child: InputDecorator(
                          decoration: _boxDeco(prefixIcon: const Icon(Icons.calendar_today, size: 17, color: Color(0xFF3F51B5))),
                          child: Text(
                            DateFormatter.formatShortDate(_controller.selectedDate),
                            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    _labeled(
                      'কোন অ্যাকাউন্ট থেকে টাকা কাটবে (Paid By)',
                      DropdownButtonFormField<String>(
                        value: safePaidBy,
                        isExpanded: true,
                        decoration: _boxDeco(prefixIcon: const Icon(Icons.account_balance_wallet_outlined, size: 18, color: Color(0xFF3F51B5))),
                        items: accountOptions.map((a) => DropdownMenuItem(value: a, child: Text(a, overflow: TextOverflow.ellipsis))).toList(),
                        onChanged: (v) {
                          if (v != null) _controller.setPaidBy(v);
                        },
                      ),
                    ),
                    const SizedBox(height: 10),
                    BalanceImpactPreviewBox(
                      finance: finance,
                      sourceName: safePaidBy,
                      amount: _controller.totalAmount,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        );
      },
    );
  }
}
