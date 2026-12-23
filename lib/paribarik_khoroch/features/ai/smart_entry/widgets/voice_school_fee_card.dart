import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../voice/voice_school_fee_parser.dart';

class VoiceSchoolFeeCard extends StatelessWidget {
  final VoiceSchoolFeeDraft draft;
  final DateTime referenceDate;
  final ValueChanged<VoiceSchoolFeeDraft> onChanged;

  const VoiceSchoolFeeCard({
    super.key,
    required this.draft,
    required this.referenceDate,
    required this.onChanged,
  });

  List<DateTime> _monthOptions() => List.generate(
        6,
        (i) => DateTime(referenceDate.year, referenceDate.month - 2 + i, 1),
      );

  bool _sameMonth(DateTime a, DateTime b) => a.year == b.year && a.month == b.month;

  void _toggleMonth(DateTime m) {
    final list = List<DateTime>.from(draft.selectedMonths);
    final idx = list.indexWhere((x) => _sameMonth(x, m));
    if (idx >= 0) {
      if (list.length > 1) list.removeAt(idx);
    } else {
      list.add(m);
      list.sort((a, b) => a.compareTo(b));
    }
    onChanged(draft.copyWith(selectedMonths: list));
  }

  @override
  Widget build(BuildContext context) {
    final months = _monthOptions();
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.indigo.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.indigo.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.school, size: 18, color: Colors.indigo),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'স্কুল ফি ব্রেকডাউন (${draft.studentName})',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.indigo),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          const Text('কোন কোন মাসের ফি? (ট্যাপ করে সিলেক্ট করুন):', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: months.map((m) {
              final selected = draft.selectedMonths.any((x) => _sameMonth(x, m));
              return FilterChip(
                label: Text(DateFormat('MMM yy').format(m), style: const TextStyle(fontSize: 11.5)),
                selected: selected,
                selectedColor: Colors.indigo.shade200,
                visualDensity: VisualDensity.compact,
                onSelected: (_) => _toggleMonth(m),
              );
            }).toList(),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  initialValue: draft.monthlyFeeRate.toStringAsFixed(0),
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: 'প্রতি মাসের ফি (৳)',
                    isDense: true,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                    filled: true,
                    fillColor: Colors.white,
                  ),
                  onChanged: (v) {
                    final r = double.tryParse(v.trim());
                    if (r != null && r >= 0) onChanged(draft.copyWith(monthlyFeeRate: r));
                  },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextFormField(
                  initialValue: draft.examAnnualFee > 0 ? draft.examAnnualFee.toStringAsFixed(0) : '0',
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: '${draft.examFeeLabel} (৳)',
                    isDense: true,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                    filled: true,
                    fillColor: Colors.white,
                  ),
                  onChanged: (v) {
                    final e = double.tryParse(v.trim()) ?? 0;
                    onChanged(draft.copyWith(examAnnualFee: e < 0 ? 0 : e));
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'মাসিক (${draft.selectedMonths.length} মাস): ৳${draft.monthlyTotal.toStringAsFixed(0)}'
            '${draft.examAnnualFee > 0 ? ' + ${draft.examFeeLabel}: ৳${draft.examAnnualFee.toStringAsFixed(0)}' : ''}'
            ' = মোট ৳${draft.grandTotal.toStringAsFixed(0)}',
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.indigo.shade900),
          ),
          const SizedBox(height: 4),
          Text(
            'সেভ করলেই সিলেক্ট করা ${draft.selectedMonths.length} মাসের স্কুল ফি অ্যালার্ম অটো বন্ধ হবে।',
            style: TextStyle(fontSize: 11, color: Colors.green.shade800),
          ),
        ],
      ),
    );
  }
}
