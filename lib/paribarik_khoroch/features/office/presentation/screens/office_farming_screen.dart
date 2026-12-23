import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../shared/controllers/finance_provider.dart';
import '../../domain/crop_visuals.dart';
import '../../domain/office_farming_calculator.dart';
import '../widgets/farming_entry_dialogs.dart';
import '../widgets/office_3d_box_card.dart';
import 'crop_detail_screen.dart';

class OfficeFarmingScreen extends StatelessWidget {
  const OfficeFarmingScreen({super.key});

  static const List<IconData> _icons = [
    Icons.eco,
    Icons.grass,
    Icons.spa,
    Icons.local_florist,
    Icons.yard,
    Icons.park,
    Icons.agriculture,
    Icons.wb_sunny,
  ];

  @override
  Widget build(BuildContext context) {
    final finance = context.watch<FinanceProvider>();
    final crops = OfficeFarmingCalculator.summarize(
      finance.getAllTransactions(),
      finance.settings.customItems,
    );
    final totalCost = crops.fold(0.0, (s, c) => s + c.totalExpense);

    return Scaffold(
      appBar: AppBar(title: const Text('অফিস কৃষি / বাগান')),
      floatingActionButton: FloatingActionButton(
        backgroundColor: Colors.green.shade700,
        foregroundColor: Colors.white,
        tooltip: 'কৃষি খরচ বা নতুন ফসল যোগ করুন',
        onPressed: () => showModalBottomSheet(
          context: context,
          shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(18))),
          builder: (ctx) => SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('কৃষি এন্ট্রি বেছে নিন', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15.5)),
                  const SizedBox(height: 8),
                  ...crops.map((c) => ListTile(
                        dense: true,
                        leading: Text(CropVisuals.forCrop(c.cropName).emoji, style: const TextStyle(fontSize: 22)),
                        title: Text('${c.cropName} — খরচ / ফলন যোগ করুন', style: const TextStyle(fontWeight: FontWeight.w600)),
                        onTap: () {
                          Navigator.pop(ctx);
                          FarmingEntryDialogs.showAddExpense(context, finance, c.cropName);
                        },
                      )),
                  const Divider(),
                  ListTile(
                    leading: CircleAvatar(backgroundColor: Colors.green.shade50, child: Icon(Icons.add, color: Colors.green.shade700)),
                    title: const Text('নতুন ফসল যোগ করুন', style: TextStyle(fontWeight: FontWeight.bold)),
                    onTap: () {
                      Navigator.pop(ctx);
                      FarmingEntryDialogs.showAddCrop(context, finance);
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
        child: const Icon(Icons.add),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 84),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: [Colors.green.shade800, Colors.teal.shade600], begin: Alignment.topLeft, end: Alignment.bottomRight),
              borderRadius: BorderRadius.circular(18),
              boxShadow: [BoxShadow(color: Colors.green.withOpacity(0.35), blurRadius: 12, offset: const Offset(0, 6))],
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('অফিসের জমিতে কৃষি মোট খরচ', style: TextStyle(color: Colors.white70, fontSize: 12.5)),
              const SizedBox(height: 4),
              Text(CurrencyFormatter.format(totalCost), style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.bold)),
              const SizedBox(height: 6),
              Text(
                crops.isEmpty
                    ? 'ভয়েসে বা "+ নতুন ফসল" দিয়ে খরচ দিলেই ফসলের ফাইল অটো তৈরি হবে'
                    : 'মোট ${crops.length}টি ফসলের ফাইল • যেকোনো ফসলে ট্যাপ করুন',
                style: const TextStyle(color: Colors.white70, fontSize: 11.5),
              ),
            ]),
          ),
          const SizedBox(height: 16),
          if (crops.isEmpty)
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.green.shade50,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.green.shade200),
              ),
              child: Column(children: [
                Icon(Icons.eco_outlined, size: 42, color: Colors.green.shade700),
                const SizedBox(height: 10),
                Text('এখনো কোনো ফসলের ফাইল তৈরি হয়নি', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14.5, color: Colors.green.shade900)),
                const SizedBox(height: 6),
                Text(
                  'যে ফসলের নাম দিয়ে খরচ বা ফলন ইনপুট দেবেন (ভয়েস বা হাতে), সেই নামে এখানে রঙিন ৩ডি ফাইল অটোমেটিক তৈরি হয়ে যাবে।\n\nভয়েস উদাহরণ:\n• "অফিসের জমিতে পেঁয়াজের সার কিনেছি ২৫০ টাকা"\n• "অফিসের জমি থেকে ৩ কেজি গাজর তুলেছি"',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: Colors.green.shade800),
                ),
              ]),
            )
          else
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 1.02,
              ),
              itemCount: crops.length,
              itemBuilder: (ctx, i) {
                final c = crops[i];
                final vis = CropVisuals.forCrop(c.cropName);
                return Office3dBoxCard(
                  title: c.cropName,
                  subtitle: c.harvestText,
                  amount: c.totalExpense,
                  icon: _icons[i % _icons.length],
                  emoji: vis.emoji,
                  gradient: vis.gradient,
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => CropDetailScreen(cropName: c.cropName))),
                );
              },
            ),
        ],
      ),
    );
  }
}
