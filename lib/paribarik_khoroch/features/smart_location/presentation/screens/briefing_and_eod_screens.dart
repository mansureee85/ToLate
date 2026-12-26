import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../shared/controllers/finance_provider.dart';
import '../../models/location_zone_model.dart';
import '../../services/smart_location_service.dart';

/// Smart Daily Briefing (Morning Summary) & End of Day Report (Evening Summary)
class BriefingAndEodScreen extends StatefulWidget {
  final bool initialEveningTab;
  const BriefingAndEodScreen({super.key, this.initialEveningTab = false});

  @override
  State<BriefingAndEodScreen> createState() => _BriefingAndEodScreenState();
}

class _BriefingAndEodScreenState extends State<BriefingAndEodScreen> with SingleTickerProviderStateMixin {
  late final TabController _tabCtrl;
  final _service = SmartLocationService.instance;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 2, vsync: this, initialIndex: widget.initialEveningTab ? 1 : 0);
    _service.addListener(_refresh);
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _service.removeListener(_refresh);
    _tabCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final finance = context.watch<FinanceProvider>();
    final now = DateTime.now();
    final todayIso = '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

    final all = _service.tasks;
    final pending = all.where((t) => !t.isCompleted && !t.isHandedOver).toList();
    final officePending = pending.where((t) => t.zoneId.startsWith('office')).toList();
    final homePending = pending.where((t) => t.zoneId.startsWith('home')).toList();
    final escalated = pending.where((t) => t.isEscalated).toList();
    final snoozed = pending.where((t) => t.isSnoozedActive).toList();
    final handedOver = all.where((t) => t.isHandedOver && !t.isCompleted).toList();
    final doneToday = all.where((t) => t.isCompleted && (t.completedDateIso ?? '').startsWith(todayIso)).toList();
    final overdueFromPast = pending.where((t) {
      if (t.scheduledDateIso != null && t.scheduledDateIso!.compareTo(todayIso) < 0) return true;
      final c = DateTime.tryParse(t.createdAtIso);
      return c != null && DateTime(c.year, c.month, c.day).isBefore(DateTime(now.year, now.month, now.day));
    }).toList();

    // Bills / EMIs due today or soon
    final dueLoans = finance.loans.where((l) => l.isActive && l.remainingAmount > 0 && l.deductionDayOfMonth == now.day).toList();

    return Scaffold(
      backgroundColor: const Color(0xFFF3F6FA),
      appBar: AppBar(
        title: const Text('স্মার্ট ব্রিফিং ও দৈনিক রিপোর্ট', style: TextStyle(fontSize: 15.5)),
        bottom: TabBar(
          controller: _tabCtrl,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          indicatorColor: Colors.amberAccent,
          tabs: const [
            Tab(icon: Icon(Icons.wb_sunny_outlined, size: 18), text: 'সকালের ব্রিফিং'),
            Tab(icon: Icon(Icons.nights_stay_outlined, size: 18), text: 'দিনের শেষ রিপোর্ট'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabCtrl,
        children: [
          // 1. Morning Briefing Tab
          ListView(
            padding: const EdgeInsets.all(14),
            children: [
              _banner(
                title: 'শুভ সকাল! আজকের কাজের সারাংশ',
                subtitle: DateFormatter.formatShortDate(now),
                colors: const [Color(0xFF0284C7), Color(0xFF38BDF8)],
                icon: Icons.wb_sunny_rounded,
              ),
              const SizedBox(height: 12),
              _section('অফিসের বাকি কাজ (${officePending.length}টি)', officePending, const Color(0xFF00796B)),
              _section('বাসার বাকি কাজ (${homePending.length}টি)', homePending, const Color(0xFF1565C0)),
              if (dueLoans.isNotEmpty) ...[
                const SizedBox(height: 10),
                Card(
                  color: Colors.amber.shade50,
                  child: Column(
                    children: dueLoans
                        .map((l) => ListTile(
                              leading: const Icon(Icons.receipt_long, color: Colors.deepOrange),
                              title: Text('আজকের কিস্তি: ${l.lender}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5)),
                              subtitle: Text('মাসিক কিস্তি: ৳${l.monthlyInstallment.toStringAsFixed(0)}'),
                            ))
                        .toList(),
                  ),
                ),
              ],
              if (overdueFromPast.isNotEmpty)
                _section('গতকাল / আগের অসম্পূর্ণ কাজ (${overdueFromPast.length}টি)', overdueFromPast, Colors.deepOrange),
            ],
          ),

          // 2. End of Day Report Tab
          ListView(
            padding: const EdgeInsets.all(14),
            children: [
              _banner(
                title: 'দিনের শেষ রিপোর্ট (End of Day)',
                subtitle: 'আজ সম্পন্ন: ${doneToday.length}টি • বাকি: ${pending.length}টি',
                colors: const [Color(0xFF312E81), Color(0xFF6366F1)],
                icon: Icons.nights_stay_rounded,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  _kpi('সম্পন্ন', '${doneToday.length}', Colors.green.shade700),
                  const SizedBox(width: 8),
                  _kpi('বাকি', '${pending.length}', Colors.red.shade700),
                  const SizedBox(width: 8),
                  _kpi('স্নুজ/পিছানো', '${snoozed.length}', Colors.orange.shade800),
                  const SizedBox(width: 8),
                  _kpi('হস্তান্তর', '${handedOver.length}', Colors.teal.shade700),
                ],
              ),
              const SizedBox(height: 14),
              if (escalated.isNotEmpty)
                _section('জরুরি সতর্কতা / Escalated (${escalated.length}টি)', escalated, Colors.red.shade700, showMoveTomorrow: true),
              _section('আগামীকালের জন্য বাকি কাজ (${pending.length}টি)', pending, Colors.indigo, showMoveTomorrow: true),
              if (doneToday.isNotEmpty)
                _section('আজ সম্পন্ন করা কাজ (${doneToday.length}টি)', doneToday, Colors.green.shade700),
            ],
          ),
        ],
      ),
    );
  }

  Widget _banner({required String title, required String subtitle, required List<Color> colors, required IconData icon}) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(gradient: LinearGradient(colors: colors), borderRadius: BorderRadius.circular(16)),
      child: Row(
        children: [
          Icon(icon, color: Colors.white, size: 32),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
                Text(subtitle, style: const TextStyle(color: Colors.white70, fontSize: 12)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _kpi(String label, String val, Color c) => Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: c.withOpacity(0.3))),
          child: Column(
            children: [
              Text(val, style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: c)),
              Text(label, style: TextStyle(fontSize: 10, color: Colors.grey.shade700, fontWeight: FontWeight.w600)),
            ],
          ),
        ),
      );

  Widget _section(String title, List<LocationTaskModel> items, Color color, {bool showMoveTomorrow = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5, color: color)),
          const SizedBox(height: 6),
          if (items.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
              child: const Text('কোনো কাজ নেই ✓', style: TextStyle(color: Colors.grey, fontSize: 12)),
            )
          else
            ...items.map((t) => Card(
                  margin: const EdgeInsets.only(bottom: 6),
                  child: ListTile(
                    dense: true,
                    leading: Checkbox(value: t.isCompleted, activeColor: Colors.green, onChanged: (_) => _service.toggleTask(t.id)),
                    title: Text(t.title, style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13, decoration: t.isCompleted ? TextDecoration.lineThrough : null)),
                    trailing: showMoveTomorrow && !t.isCompleted
                        ? TextButton(
                            onPressed: () async {
                              await _service.postponeToTomorrow(t.id);
                              if (mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('আগামীকালের তালিকায় সরানো হয়েছে।')));
                              }
                            },
                            child: const Text('আগামীকাল', style: TextStyle(fontSize: 11.5)),
                          )
                        : null,
                  ),
                )),
        ],
      ),
    );
  }
}
