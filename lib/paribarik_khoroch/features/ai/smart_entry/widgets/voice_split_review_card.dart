import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../voice/voice_split_parser.dart';

class VoiceSplitReviewCard extends StatelessWidget {
  final List<VoiceSplitItem> splits;
  final List<String> memberOptions;
  final List<String> payOptions;
  final List<String> categoryOptions;
  final String category;
  final String paidBy;
  final ValueChanged<String> onCategoryChanged;
  final ValueChanged<String> onPaidByChanged;
  final VoidCallback onChanged;

  const VoiceSplitReviewCard({
    super.key,
    required this.splits,
    required this.memberOptions,
    required this.payOptions,
    required this.categoryOptions,
    required this.category,
    required this.paidBy,
    required this.onCategoryChanged,
    required this.onPaidByChanged,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final total = splits.fold(0.0, (sum, s) => sum + s.amount);
    final safePaidBy = payOptions.contains(paidBy) ? paidBy : payOptions.first;

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '${splits.length} জন সদস্য',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5, color: AppColors.primary),
                  ),
                ),
                FilledButton.tonalIcon(
                  onPressed: () {
                    final used = splits.map((s) => s.forWhom).toSet();
                    final nextMember = memberOptions.firstWhere(
                      (m) => m != 'Office' && m != 'Family' && !used.contains(m),
                      orElse: () => memberOptions.first,
                    );
                    splits.add(VoiceSplitItem(
                      forWhom: nextMember,
                      amount: 0,
                      item: splits.isNotEmpty ? splits.first.item : '',
                      paidBy: safePaidBy,
                      category: category,
                    ));
                    onChanged();
                  },
                  icon: const Icon(Icons.person_add_alt_1, size: 17),
                  label: const Text('সদস্য যোগ করুন', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary.withValues(alpha: 0.14),
                    foregroundColor: AppColors.primary,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ...splits.asMap().entries.map((entry) {
              final idx = entry.key;
              final item = entry.value;
              final options = {...memberOptions, item.forWhom}.toList();
              final rowPay = (item.paidBy != null && payOptions.contains(item.paidBy)) ? item.paidBy! : safePaidBy;
              final rowPayOpts = {...payOptions, rowPay}.toList();
              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.grey.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.grey.shade300),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            value: item.forWhom,
                            isExpanded: true,
                            decoration: InputDecoration(
                              labelText: item.item.isNotEmpty ? item.item : 'সদস্য',
                              isDense: true,
                              border: const OutlineInputBorder(),
                            ),
                            items: options
                                .map((m) => DropdownMenuItem(
                                    value: m, child: Text(m, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w500))))
                                .toList(),
                            onChanged: (val) {
                              if (val != null) {
                                item.forWhom = val;
                                onChanged();
                              }
                            },
                          ),
                        ),
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          icon: const Icon(Icons.close, size: 18, color: Colors.redAccent),
                          onPressed: splits.length > 1
                              ? () {
                                  splits.removeAt(idx);
                                  onChanged();
                                }
                              : null,
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          flex: 3,
                          child: TextFormField(
                            initialValue: item.amount % 1 == 0 ? item.amount.toStringAsFixed(0) : item.amount.toString(),
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            decoration: const InputDecoration(
                              labelText: 'টাকা',
                              prefixText: '৳',
                              isDense: true,
                              border: OutlineInputBorder(),
                            ),
                            onChanged: (val) {
                              item.amount = double.tryParse(val.trim()) ?? 0;
                              onChanged();
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          flex: 5,
                          child: DropdownButtonFormField<String>(
                            value: rowPay,
                            isExpanded: true,
                            decoration: const InputDecoration(
                              labelText: 'পেমেন্ট মাধ্যম',
                              isDense: true,
                              border: OutlineInputBorder(),
                            ),
                            items: rowPayOpts
                                .map((p) => DropdownMenuItem(value: p, child: Text(p, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12.5))))
                                .toList(),
                            onChanged: (val) {
                              if (val != null) {
                                item.paidBy = val;
                                onChanged();
                              }
                            },
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            }),
            // Bottom Total Summary Box right after the split rows
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.primary.withValues(alpha: 0.25)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'সর্বমোট (${splits.length} জন)',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.primary),
                  ),
                  Text(
                    '৳${total % 1 == 0 ? total.toStringAsFixed(0) : total.toStringAsFixed(2)}',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: AppColors.primary),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Builder(builder: (_) {
              final cats = <String>{
                ...categoryOptions,
                if (category.trim().isNotEmpty) category.trim(),
              }.toList();
              final safeCat = cats.contains(category) ? category : cats.first;
              return DropdownButtonFormField<String>(
                value: safeCat,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Category / ক্যাটাগরি',
                  isDense: true,
                  border: OutlineInputBorder(),
                ),
                items: cats
                    .map((c) => DropdownMenuItem(value: c, child: Text(c, overflow: TextOverflow.ellipsis)))
                    .toList(),
                onChanged: (val) {
                  if (val != null) onCategoryChanged(val);
                },
              );
            }),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: safePaidBy,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Paid By / পেমেন্ট মাধ্যম',
                isDense: true,
                border: OutlineInputBorder(),
              ),
              items: payOptions
                  .map((p) => DropdownMenuItem(value: p, child: Text(p, overflow: TextOverflow.ellipsis)))
                  .toList(),
              onChanged: (val) {
                if (val != null) onPaidByChanged(val);
              },
            ),
          ],
        ),
      ),
    );
  }
}
