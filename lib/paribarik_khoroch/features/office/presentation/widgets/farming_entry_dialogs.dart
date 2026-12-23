import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import '../../../../app/constants/app_constants.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../shared/controllers/finance_provider.dart';
import '../../../../shared/enums/transaction_type.dart';
import '../../../../shared/models/transaction_model.dart';
import '../../domain/office_farming_calculator.dart';

class FarmingEntryDialogs {
  static InputDecoration _boxDeco({String? prefixText, String? hintText, Widget? prefixIcon}) => InputDecoration(
        prefixText: prefixText,
        hintText: hintText,
        prefixIcon: prefixIcon,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: Colors.grey.shade300)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: Colors.grey.shade300)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: Colors.green.shade700, width: 1.5)),
      );

  static Widget _labeled(String label, Widget field) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 2, bottom: 5),
            child: Text(label, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: Color(0xFF2E4D36))),
          ),
          field,
        ],
      );

  static Future<void> showAddExpense(BuildContext context, FinanceProvider finance, String cropName) {
    final amtCtrl = TextEditingController();
    final customExpCtrl = TextEditingController();
    final noteCtrl = TextEditingController();
    final expOptions = OfficeFarmingCalculator.allExpenseTypes(finance.settings.customItems);
    String expType = expOptions.first;
    final accounts = finance.accounts.map((a) => a.name).toList();
    String paidBy = accounts.contains(AppConstants.accountMansurPocket) ? AppConstants.accountMansurPocket : accounts.first;
    DateTime date = DateTime.now();

    return showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          backgroundColor: const Color(0xFFF6FAF7),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          title: Text('$cropName — খরচ যোগ করুন', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              _labeled(
                'খরচের টাকা (৳)',
                TextField(
                  controller: amtCtrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: _boxDeco(prefixText: '৳ ', hintText: 'যেমন: 200'),
                ),
              ),
              const SizedBox(height: 12),
              _labeled(
                'খরচের খাত',
                DropdownButtonFormField<String>(
                  value: expType,
                  isExpanded: true,
                  decoration: _boxDeco(),
                  items: expOptions.map((e) => DropdownMenuItem(value: e, child: Text(e, overflow: TextOverflow.ellipsis))).toList(),
                  onChanged: (v) { if (v != null) setState(() => expType = v); },
                ),
              ),
              if (expType == 'অন্যান্য') ...[
                const SizedBox(height: 12),
                _labeled(
                  'অন্যান্য খরচের নাম',
                  TextField(controller: customExpCtrl, decoration: _boxDeco(hintText: 'যেমন: ব্যাগ, বস্তা, দড়ি')),
                ),
              ],
              const SizedBox(height: 12),
              _labeled(
                'কোন অ্যাকাউন্ট থেকে',
                DropdownButtonFormField<String>(
                  value: paidBy,
                  isExpanded: true,
                  decoration: _boxDeco(),
                  items: accounts.map((a) => DropdownMenuItem(value: a, child: Text(a, overflow: TextOverflow.ellipsis))).toList(),
                  onChanged: (v) { if (v != null) setState(() => paidBy = v); },
                ),
              ),
              const SizedBox(height: 12),
              _labeled(
                'তারিখ',
                InkWell(
                  onTap: () async {
                    final p = await showDatePicker(context: ctx, initialDate: date, firstDate: DateTime(2020), lastDate: DateTime.now().add(const Duration(days: 365)));
                    if (p != null) setState(() => date = p);
                  },
                  child: InputDecorator(
                    decoration: _boxDeco(prefixIcon: Icon(Icons.calendar_today, size: 17, color: Colors.green.shade700)),
                    child: Text(DateFormatter.formatShortDate(date), style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5)),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              _labeled(
                'বিবরণ / নোট (ঐচ্ছিক)',
                TextField(controller: noteCtrl, maxLines: 2, decoration: _boxDeco(hintText: 'বিস্তারিত লিখুন...')),
              ),
            ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('বাতিল')),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: Colors.green.shade700),
              onPressed: () async {
                final amt = double.tryParse(amtCtrl.text.trim()) ?? 0;
                if (amt <= 0) return;
                final customLabel = customExpCtrl.text.trim();
                final resolvedType = (expType == 'অন্যান্য' && customLabel.isNotEmpty) ? customLabel : expType;
                if (expType == 'অন্যান্য' && customLabel.isNotEmpty) {
                  final key = '${OfficeFarmingCalculator.expenseTypePrefix}$customLabel';
                  if (!finance.settings.customItems.contains(key)) {
                    await finance.updateSettings(
                      finance.settings.copyWith(customItems: [...finance.settings.customItems, key]),
                    );
                  }
                }
                await finance.addTransaction(TransactionModel(
                  id: const Uuid().v4(),
                  type: TransactionType.expense,
                  date: date,
                  amount: amt,
                  paidBy: paidBy,
                  enteredBy: finance.settings.activeUser,
                  forWhom: 'Office',
                  category: OfficeFarmingCalculator.expenseCategory,
                  subcategory: cropName,
                  item: '$cropName — $resolvedType',
                  note: noteCtrl.text.trim().isNotEmpty ? noteCtrl.text.trim() : '$cropName ($resolvedType)',
                ));
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('সেভ করুন'),
            ),
          ],
        ),
      ),
    );
  }

  static Future<void> showAddHarvest(BuildContext context, FinanceProvider finance, String cropName) {
    final qtyCtrl = TextEditingController();
    final noteCtrl = TextEditingController();
    String unit = 'kg';
    DateTime date = DateTime.now();

    return showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          backgroundColor: const Color(0xFFFFFBF2),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          title: Text('$cropName — ফসল প্রাপ্তি যোগ', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(children: [
                Expanded(
                  flex: 3,
                  child: _labeled(
                    'পরিমাণ',
                    TextField(controller: qtyCtrl, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: _boxDeco(hintText: 'যেমন: 3')),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  flex: 2,
                  child: _labeled(
                    'একক',
                    DropdownButtonFormField<String>(
                      value: unit,
                      isExpanded: true,
                      decoration: _boxDeco(),
                      items: OfficeFarmingCalculator.harvestUnits.map((u) => DropdownMenuItem(value: u, child: Text(u))).toList(),
                      onChanged: (v) { if (v != null) setState(() => unit = v); },
                    ),
                  ),
                ),
              ]),
              const SizedBox(height: 12),
              _labeled(
                'তোলার তারিখ',
                InkWell(
                  onTap: () async {
                    final p = await showDatePicker(context: ctx, initialDate: date, firstDate: DateTime(2020), lastDate: DateTime.now().add(const Duration(days: 365)));
                    if (p != null) setState(() => date = p);
                  },
                  child: InputDecorator(
                    decoration: _boxDeco(prefixIcon: Icon(Icons.calendar_today, size: 17, color: Colors.amber.shade800)),
                    child: Text(DateFormatter.formatShortDate(date), style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5)),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              _labeled(
                'নোট (ঐচ্ছিক)',
                TextField(controller: noteCtrl, maxLines: 2, decoration: _boxDeco(hintText: 'যেমন: বাসায় আনা হয়েছে')),
              ),
            ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('বাতিল')),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: Colors.amber.shade800),
              onPressed: () async {
                final qty = double.tryParse(qtyCtrl.text.trim()) ?? 0;
                if (qty <= 0) return;
                await finance.addTransaction(TransactionModel(
                  id: const Uuid().v4(),
                  type: TransactionType.expense,
                  date: date,
                  amount: 0.0,
                  quantity: qty,
                  unit: unit,
                  paidBy: 'Office Land',
                  enteredBy: finance.settings.activeUser,
                  forWhom: 'Office',
                  category: OfficeFarmingCalculator.harvestCategory,
                  subcategory: cropName,
                  item: '$cropName ফসল প্রাপ্তি (${qty % 1 == 0 ? qty.toInt() : qty} $unit)',
                  note: noteCtrl.text.trim().isNotEmpty ? noteCtrl.text.trim() : 'অফিসের জমি থেকে ফসল তোলা হয়েছে',
                ));
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('সেভ করুন'),
            ),
          ],
        ),
      ),
    );
  }

  static Future<void> showAddCrop(BuildContext context, FinanceProvider finance) {
    final ctrl = TextEditingController();
    return showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFFF6FAF7),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text('নতুন ফসল যোগ করুন', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        content: _labeled(
          'ফসলের নাম',
          TextField(controller: ctrl, decoration: _boxDeco(hintText: 'যেমন: মরিচ, টমেটো')),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('বাতিল')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.green.shade700),
            onPressed: () async {
              final name = ctrl.text.trim();
              if (name.isEmpty) return;
              final list = List<String>.from(finance.settings.customItems);
              if (!list.contains('crop:$name')) {
                list.add('crop:$name');
                await finance.updateSettings(finance.settings.copyWith(customItems: list));
              }
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('যোগ করুন'),
          ),
        ],
      ),
    );
  }
}
