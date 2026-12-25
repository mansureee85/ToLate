import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../shared/controllers/finance_provider.dart';
import '../../../../shared/enums/transaction_type.dart';
import '../../../../shared/models/transaction_model.dart';
import '../../../../shared/widgets/event_name_field.dart';

class EventActionDialogs {
  static Future<void> showAddRefund(BuildContext context, String eventName) {
    final finance = context.read<FinanceProvider>();
    final accounts = finance.accounts.map((a) => a.name).toList();
    final amountCtrl = TextEditingController();
    final noteCtrl = TextEditingController(text: '$eventName রিফান্ড');
    String receivedTo = accounts.first;
    DateTime date = DateTime.now();

    return showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: Text('ইভেন্ট রিফান্ড: $eventName', style: const TextStyle(fontSize: 15.5)),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              TextField(
                controller: amountCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'রিফান্ড অ্যামাউন্ট (৳)', prefixText: '৳ ', border: OutlineInputBorder()),
              ),
              const SizedBox(height: 10),
              InkWell(
                onTap: () async {
                  final p = await showDatePicker(context: ctx, initialDate: date, firstDate: DateTime(2020), lastDate: DateTime.now().add(const Duration(days: 365)));
                  if (p != null) setState(() => date = p);
                },
                child: InputDecorator(
                  decoration: const InputDecoration(labelText: 'তারিখ', prefixIcon: Icon(Icons.calendar_today, size: 18), border: OutlineInputBorder()),
                  child: Text(DateFormatter.formatShortDate(date), style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5)),
                ),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                initialValue: receivedTo,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'কোন অ্যাকাউন্টে পেলেন', border: OutlineInputBorder()),
                items: accounts.map((a) => DropdownMenuItem(value: a, child: Text(a))).toList(),
                onChanged: (v) { if (v != null) setState(() => receivedTo = v); },
              ),
              const SizedBox(height: 10),
              TextField(controller: noteCtrl, decoration: const InputDecoration(labelText: 'বিবরণ', border: OutlineInputBorder())),
            ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('বাতিল')),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: AppColors.incomeGreen),
              onPressed: () async {
                final amt = double.tryParse(amountCtrl.text.trim()) ?? 0;
                if (amt <= 0) return;
                await finance.addTransaction(TransactionModel(
                  id: const Uuid().v4(),
                  type: TransactionType.reimbursement,
                  date: date,
                  amount: amt,
                  paidBy: eventName,
                  receivedTo: receivedTo,
                  enteredBy: finance.settings.activeUser,
                  forWhom: 'Family',
                  category: 'Event Refund',
                  item: noteCtrl.text.trim().isNotEmpty ? noteCtrl.text.trim() : '$eventName রিফান্ড',
                  note: noteCtrl.text.trim(),
                  eventName: eventName,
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

  static Future<void> showTagExistingExpenses(BuildContext context, List<String> suggestions) {
    final finance = context.read<FinanceProvider>();
    final recent = finance.getAllTransactions()
        .where((t) => !t.isPending && (t.type == TransactionType.expense || t.type == TransactionType.creditCardPurchase))
        .toList()..sort((a, b) => b.date.compareTo(a.date));
    final visible = recent.take(25).toList();
    final nameCtrl = TextEditingController();
    final selectedIds = <String>{};

    return showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text('ইভেন্টে খরচ যুক্ত করুন', style: TextStyle(fontSize: 15.5)),
          content: SizedBox(
            width: double.maxFinite,
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              EventNameField(
                controller: nameCtrl,
                labelText: 'ইভেন্ট / উপলক্ষের নাম',
                hintText: 'যেমন: ডিপপ্রকৌশল ঢাকা সফর',
                onChanged: (_) => setState(() {}),
              ),
              if (suggestions.isNotEmpty) ...[
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  children: suggestions.take(5).map((s) => ActionChip(
                    label: Text(s, style: const TextStyle(fontSize: 11)),
                    visualDensity: VisualDensity.compact,
                    onPressed: () => setState(() => nameCtrl.text = s),
                  )).toList(),
                ),
              ],
              const SizedBox(height: 8),
              const Text('সাম্প্রতিক খরচগুলো সিলেক্ট করুন:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
              Flexible(
                child: SizedBox(
                  height: 220,
                  child: ListView.builder(
                    itemCount: visible.length,
                    itemBuilder: (_, i) {
                      final tx = visible[i];
                      return CheckboxListTile(
                        dense: true, contentPadding: EdgeInsets.zero,
                        value: selectedIds.contains(tx.id),
                        title: Text(tx.item ?? tx.category ?? 'Expense', style: const TextStyle(fontSize: 12.5), maxLines: 1, overflow: TextOverflow.ellipsis),
                        subtitle: Text('${DateFormatter.formatShortDate(tx.date)} • ${CurrencyFormatter.format(tx.amount)}', style: const TextStyle(fontSize: 11)),
                        onChanged: (v) => setState(() => v == true ? selectedIds.add(tx.id) : selectedIds.remove(tx.id)),
                      );
                    },
                  ),
                ),
              ),
            ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('বাতিল')),
            FilledButton(
              onPressed: () async {
                final ev = nameCtrl.text.trim();
                if (ev.isEmpty || selectedIds.isEmpty) return;
                await EventNameHelper.remember(finance, ev);
                for (final tx in visible.where((t) => selectedIds.contains(t.id))) {
                  await finance.updateTransaction(tx.copyWith(eventName: ev));
                }
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('যুক্ত করুন'),
            ),
          ],
        ),
      ),
    );
  }
}
