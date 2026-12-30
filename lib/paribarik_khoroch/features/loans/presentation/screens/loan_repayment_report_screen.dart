import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../shared/controllers/finance_provider.dart';
import '../../../../shared/enums/transaction_type.dart';
import '../../../../shared/models/transaction_model.dart';

class LoanRepaymentReportScreen extends StatefulWidget {
  const LoanRepaymentReportScreen({super.key});

  @override
  State<LoanRepaymentReportScreen> createState() => _LoanRepaymentReportScreenState();
}

class _LoanRepaymentReportScreenState extends State<LoanRepaymentReportScreen> {
  // 'year_YYYY' | 'all'
  late String _periodKey;

  @override
  void initState() {
    super.initState();
    _periodKey = 'year_${DateTime.now().year}';
  }

  static bool isRepaymentTx(TransactionModel t) =>
      t.type == TransactionType.loanRepayment || t.type == TransactionType.creditCardPayment;

  static String _repaymentKind(TransactionModel t) {
    if (t.type == TransactionType.creditCardPayment) return 'card';
    final s = '${t.category ?? ''} ${t.subcategory ?? ''} ${t.item ?? ''} ${t.note ?? ''}'.toLowerCase();
    if (s.contains('bank') || s.contains('emi') || s.contains('ব্যাংক') || s.contains('কিস্তি') || s.contains('brac') || s.contains('pubali')) {
      return 'bank';
    }
    return 'personal';
  }

  @override
  Widget build(BuildContext context) {
    final finance = context.watch<FinanceProvider>();
    final now = DateTime.now();

    final allRepayments = finance
        .getAllTransactions()
        .where(isRepaymentTx)
        .toList()
      ..sort((a, b) => b.date.compareTo(a.date));

    final years = <int>{now.year, 2027, ...allRepayments.map((t) => t.date.year)}.toList()
      ..sort((a, b) => b.compareTo(a));

    final filtered = allRepayments.where((t) {
      if (_periodKey == 'all') return true;
      final y = int.tryParse(_periodKey.substring(5)) ?? now.year;
      return t.date.year == y;
    }).toList();

    final totalYear = filtered.fold(0.0, (s, t) => s + t.amount);
    final thisMonthTotal = allRepayments
        .where((t) => t.date.year == now.year && t.date.month == now.month)
        .fold(0.0, (s, t) => s + t.amount);

    double bankTotal = 0;
    double personalTotal = 0;
    double cardTotal = 0;
    for (final t in filtered) {
      switch (_repaymentKind(t)) {
        case 'bank':
          bankTotal += t.amount;
        case 'card':
          cardTotal += t.amount;
        default:
          personalTotal += t.amount;
      }
    }

    // Group by YYYY-MM
    final monthGroups = <String, List<TransactionModel>>{};
    for (final t in filtered) {
      final key = '${t.date.year}-${t.date.month.toString().padLeft(2, '0')}';
      monthGroups.putIfAbsent(key, () => []).add(t);
    }
    final sortedMonthKeys = monthGroups.keys.toList()..sort((a, b) => b.compareTo(a));

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FA),
      appBar: AppBar(
        title: const Text('লোন পরিশোধ রিপোর্ট', style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.bold)),
        backgroundColor: const Color(0xFF064E3B),
        foregroundColor: Colors.white,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 28),
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                ...years.map((y) => _chip('year_$y', '$y সাল')),
                _chip('all', 'সব সময়'),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // High-Contrast Deep Emerald Hero Card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF064E3B), Color(0xFF047857)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(18),
              boxShadow: [BoxShadow(color: const Color(0xFF064E3B).withValues(alpha: 0.25), blurRadius: 10, offset: const Offset(0, 4))],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _periodKey == 'all' ? 'সর্বমোট লোন পরিশোধ (${filtered.length} বার)' : '${_periodKey.substring(5)} সালে মোট লোন পরিশোধ (${filtered.length} বার)',
                  style: const TextStyle(color: Color(0xFFA7F3D0), fontWeight: FontWeight.bold, fontSize: 13.5),
                ),
                const SizedBox(height: 6),
                Text(
                  CurrencyFormatter.format(totalYear),
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 30),
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                  decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(10)),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('চলতি মাসে লোন শোধ:', style: TextStyle(color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.w600)),
                      Text(CurrencyFormatter.format(thisMonthTotal), style: const TextStyle(color: Color(0xFFFDE68A), fontSize: 14, fontWeight: FontWeight.bold)),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(child: _subMetric('ব্যাংক কিস্তি', bankTotal)),
                    const SizedBox(width: 8),
                    Expanded(child: _subMetric('ব্যক্তিগত ধার', personalTotal)),
                    const SizedBox(width: 8),
                    Expanded(child: _subMetric('কার্ড বিল', cardTotal)),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          const Text(
            'মাসভিত্তিক লোন পরিশোধের হিসাব',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14.5, color: Color(0xFF0F172A)),
          ),
          const SizedBox(height: 8),

          if (sortedMonthKeys.isEmpty)
            Container(
              padding: const EdgeInsets.all(28),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
              child: const Center(
                child: Text('এই সময়ে কোনো লোন পরিশোধের তথ্য পাওয়া যায়নি', style: TextStyle(color: Colors.grey)),
              ),
            )
          else
            ...sortedMonthKeys.map((key) {
              final list = monthGroups[key]!;
              final sum = list.fold(0.0, (s, t) => s + t.amount);
              final sampleDate = list.first.date;
              final monthLabel = DateFormat('MMMM yyyy').format(sampleDate);
              return Card(
                margin: const EdgeInsets.only(bottom: 10),
                elevation: 0,
                color: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: BorderSide(color: Colors.grey.shade200),
                ),
                child: ExpansionTile(
                  tilePadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                  leading: CircleAvatar(
                    backgroundColor: const Color(0xFFD1FAE5),
                    child: const Icon(Icons.check_circle_outline, color: Color(0xFF065F46), size: 20),
                  ),
                  title: Text(monthLabel, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF0F172A))),
                  subtitle: Text('${list.length}টি পরিশোধ', style: const TextStyle(fontSize: 11.5, color: Color(0xFF64748B))),
                  trailing: Text(
                    CurrencyFormatter.format(sum),
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5, color: Color(0xFF065F46)),
                  ),
                  children: list.map((tx) {
                    final kind = _repaymentKind(tx);
                    final tag = kind == 'bank' ? 'ব্যাংক লোন' : (kind == 'card' ? 'ক্রেডিট কার্ড' : 'ব্যক্তিগত ধার');
                    return ListTile(
                      dense: true,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 0),
                      title: Text(
                        (tx.item ?? tx.category ?? 'লোন শোধ').trim(),
                        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                      ),
                      subtitle: Text(
                        '${DateFormatter.formatShortDate(tx.date)} • $tag • ${tx.paidBy}',
                        style: const TextStyle(fontSize: 11.5, color: Color(0xFF64748B)),
                      ),
                      trailing: Text(
                        CurrencyFormatter.format(tx.amount),
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5, color: Color(0xFF0F172A)),
                      ),
                    );
                  }).toList(),
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _chip(String key, String label) {
    final sel = _periodKey == key;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5, color: sel ? Colors.white : const Color(0xFF0F172A))),
        selected: sel,
        selectedColor: const Color(0xFF064E3B),
        backgroundColor: Colors.white,
        onSelected: (_) => setState(() => _periodKey = key),
      ),
    );
  }

  Widget _subMetric(String label, double amt) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
        decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(10)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(color: Color(0xFFD1FAE5), fontSize: 10.5)),
            const SizedBox(height: 2),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(CurrencyFormatter.format(amt), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
            ),
          ],
        ),
      );
}
