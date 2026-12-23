import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../voice/voice_split_parser.dart';

class VoiceSplitReviewCard extends StatelessWidget {
  final List<VoiceSplitItem> splits;
  final List<String> memberOptions;
  final List<String> payOptions;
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
            Text(
              'সদস্যদের মাঝে ভাগ (${splits.length} জন • মোট ৳${total.toStringAsFixed(0)})',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.primary),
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
                          flex: 5,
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
                                    value: m, child: Text(m, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13))))
                                .toList(),
                            onChanged: (val) {
                              if (val != null) {
                                item.forWhom = val;
                                onChanged();
                              }
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          flex: 4,
                          child: TextFormField(
                            initialValue: item.amount.toStringAsFixed(0),
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            decoration: const InputDecoration(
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
                    DropdownButtonFormField<String>(
                      value: rowPay,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'কোন অ্যাকাউন্ট থেকে (Paid By)',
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
                  ],
                ),
              );
            }),
            const Divider(),
            const SizedBox(height: 6),
            TextFormField(
              initialValue: category,
              decoration: const InputDecoration(
                labelText: 'Category / ক্যাটাগরি',
                isDense: true,
                border: OutlineInputBorder(),
              ),
              onChanged: onCategoryChanged,
            ),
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
