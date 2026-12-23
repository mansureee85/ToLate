import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../shared/controllers/finance_provider.dart';
import '../../domain/crop_visuals.dart';
import '../../domain/office_farming_calculator.dart';
import '../widgets/farming_entry_dialogs.dart';
import '../widgets/office_3d_box_card.dart';

class CropDetailScreen extends StatelessWidget {
  final String cropName;
  const CropDetailScreen({super.key, required this.cropName});

  @override
  Widget build(BuildContext context) {
    final finance = context.watch<FinanceProvider>();
    final summary = OfficeFarmingCalculator.summarize(
      finance.getAllTransactions(),
      finance.settings.customItems,
    ).firstWhere((c) => c.cropName == cropName);
    final vis = CropVisuals.forCrop(cropName);

    return Scaffold(
      appBar: AppBar(title: Text('${vis.emoji} $cropName — কৃষি হিসাব')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: vis.gradient, begin: Alignment.topLeft, end: Alignment.bottomRight),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [BoxShadow(color: vis.gradient.last.withOpacity(0.35), blurRadius: 10, offset: const Offset(0, 5))],
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${vis.emoji} $cropName (অফিসের জমি)', style: const TextStyle(color: Colors.white70, fontSize: 13)),
              const SizedBox(height: 6),
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('মোট খরচ', style: TextStyle(color: Colors.white70, fontSize: 11)),
                  Text(CurrencyFormatter.format(summary.totalExpense), style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
                ]),
                Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  const Text('মোট ফসল প্রাপ্তি', style: TextStyle(color: Colors.white70, fontSize: 11)),
                  Text(summary.harvestText, style: const TextStyle(color: Colors.amberAccent, fontSize: 15, fontWeight: FontWeight.bold)),
                ]),
              ]),
              if (summary.costPerKg != null) ...[
                const SizedBox(height: 8),
                Text('প্রতি কেজি উৎপাদন খরচ: ${CurrencyFormatter.format(summary.costPerKg!)}/kg', style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600)),
              ],
            ]),
          ),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(
              child: FilledButton.icon(
                style: FilledButton.styleFrom(backgroundColor: Colors.green.shade700, padding: const EdgeInsets.symmetric(vertical: 12)),
                onPressed: () => FarmingEntryDialogs.showAddExpense(context, finance, cropName),
                icon: const Icon(Icons.add_circle_outline, size: 18),
                label: const Text('খরচ যোগ করুন', style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: FilledButton.icon(
                style: FilledButton.styleFrom(backgroundColor: Colors.amber.shade800, padding: const EdgeInsets.symmetric(vertical: 12)),
                onPressed: () => FarmingEntryDialogs.showAddHarvest(context, finance, cropName),
                icon: const Icon(Icons.agriculture, size: 18),
                label: const Text('ফসল পেলাম', style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ),
          ]),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: Colors.green.shade50, borderRadius: BorderRadius.circular(10), border: Border.all(color: Colors.green.shade200)),
            child: Text(
              'ভয়েস উদাহরণ:\n• "অফিসের জমিতে $cropName এর সার কিনেছি ২০০ টাকা"\n• "অফিসের জমি থেকে ৩ কেজি $cropName তুলেছি"',
              style: TextStyle(fontSize: 11.5, color: Colors.green.shade900),
            ),
          ),
          const SizedBox(height: 16),
          Text('ডে-বাই-ডে হিসাব (${summary.entries.length}টি)', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14.5)),
          const SizedBox(height: 8),
          if (summary.entries.isEmpty)
            const Padding(padding: EdgeInsets.symmetric(vertical: 30), child: Center(child: Text('এখনো কোনো খরচ বা ফসল প্রাপ্তি যোগ হয়নি।', style: TextStyle(color: Colors.grey))))
          else
            ...summary.entries.map((tx) {
              final isHarvest = tx.category == OfficeFarmingCalculator.harvestCategory;
              final hasNote = tx.note != null && tx.note!.trim().isNotEmpty;
              return Card(
                margin: const EdgeInsets.only(bottom: 8),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                child: ListTile(
                  dense: true,
                  onTap: () => Office3dBoxCard.showDetailSheet(context, tx, finance),
                  leading: CircleAvatar(
                    radius: 17,
                    backgroundColor: (isHarvest ? Colors.amber : Colors.green).withOpacity(0.15),
                    child: Icon(isHarvest ? Icons.agriculture : Icons.payments_outlined, size: 18, color: isHarvest ? Colors.amber.shade900 : Colors.green.shade800),
                  ),
                  title: Text(tx.item ?? cropName, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5)),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${DateFormatter.formatShortDate(tx.date)} • ${isHarvest ? 'অফিসের জমি' : tx.paidBy}', style: const TextStyle(fontSize: 11, color: Colors.grey)),
                      if (hasNote)
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Text(
                            tx.note!.trim(),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 11.5, color: Colors.grey.shade700),
                          ),
                        ),
                    ],
                  ),
                  trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                    Text(
                      isHarvest
                          ? '+${tx.quantity != null ? (tx.quantity! % 1 == 0 ? tx.quantity!.toInt() : tx.quantity) : 0} ${tx.unit ?? 'kg'}'
                          : '-${CurrencyFormatter.format(tx.amount)}',
                      style: TextStyle(fontWeight: FontWeight.bold, color: isHarvest ? Colors.amber.shade900 : Colors.red.shade700),
                    ),
                    const SizedBox(width: 2),
                    const Icon(Icons.chevron_right, size: 17, color: Colors.grey),
                  ]),
                ),
              );
            }),
        ],
      ),
    );
  }
}
