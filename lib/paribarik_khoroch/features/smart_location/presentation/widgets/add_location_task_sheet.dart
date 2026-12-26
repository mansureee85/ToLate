import 'package:flutter/material.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../ai/smart_entry/screens/voice_entry_sheet.dart';
import '../../models/location_zone_model.dart';

class AddLocationTaskSheet extends StatefulWidget {
  final LocationZoneModel zone;
  final LocationTaskModel? editing;
  final Color zoneColor;
  final Future<void> Function({
    required String title,
    required int qty,
    required TaskPriority priority,
    required TaskRepeatType repeatType,
    int? repeatDayOfMonth,
    String? scheduledDateIso,
    String? scheduledTime,
  }) onSave;

  const AddLocationTaskSheet({
    super.key,
    required this.zone,
    required this.zoneColor,
    required this.onSave,
    this.editing,
  });

  static Future<void> show(
    BuildContext context, {
    required LocationZoneModel zone,
    required Color zoneColor,
    required Future<void> Function({
      required String title,
      required int qty,
      required TaskPriority priority,
      required TaskRepeatType repeatType,
      int? repeatDayOfMonth,
      String? scheduledDateIso,
      String? scheduledTime,
    }) onSave,
    LocationTaskModel? editing,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => AddLocationTaskSheet(zone: zone, zoneColor: zoneColor, onSave: onSave, editing: editing),
    );
  }

  @override
  State<AddLocationTaskSheet> createState() => _AddLocationTaskSheetState();
}

class _AddLocationTaskSheetState extends State<AddLocationTaskSheet> {
  late final TextEditingController _titleCtrl;
  late int _qty;
  late TaskPriority _priority;
  late TaskRepeatType _repeatType;
  late int _dayOfMonth;
  DateTime? _pickedDate;
  TimeOfDay? _pickedTime;

  List<String> get _quickSuggestions => widget.zone.type == ZoneType.office
      ? const ['ব্যাটারি ভোল্টেজ চেক', 'ফাইল সাইন করা', 'বিল চেক করা', 'স্যারের সাথে মিটিং', 'চিঠি পাঠানো']
      : const ['বিদ্যুৎ বিল দেওয়া', 'গ্যাস সিলিন্ডার চেক', 'ওষুধ খাওয়া', 'পানির ফিল্টার চেক', 'বাজার মিলানো'];

  @override
  void initState() {
    super.initState();
    _titleCtrl = TextEditingController(text: widget.editing?.title ?? '');
    _qty = widget.editing?.quantity ?? 1;
    _priority = widget.editing?.priority ?? TaskPriority.normal;
    _repeatType = widget.editing?.repeatType ?? TaskRepeatType.once;
    _dayOfMonth = widget.editing?.repeatDayOfMonth ?? DateTime.now().day;
    final sd = widget.editing?.scheduledDateIso;
    if (sd != null && sd.isNotEmpty) _pickedDate = DateTime.tryParse(sd);
    final st = widget.editing?.scheduledTime;
    if (st != null && st.contains(':')) {
      final parts = st.split(':');
      final h = int.tryParse(parts[0]);
      final m = int.tryParse(parts[1]);
      if (h != null && m != null) _pickedTime = TimeOfDay(hour: h, minute: m);
    }
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickClockTime() async {
    final res = await showTimePicker(context: context, initialTime: _pickedTime ?? TimeOfDay.now());
    if (res != null) {
      setState(() {
        _pickedTime = res;
        if (_repeatType == TaskRepeatType.once && _pickedDate == null) _pickedDate = DateTime.now();
      });
    }
  }

  Future<void> _pickCalendarDate() async {
    final now = DateTime.now();
    final res = await showDatePicker(
      context: context,
      initialDate: _pickedDate ?? now,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: now.add(const Duration(days: 365 * 2)),
    );
    if (res != null) setState(() => _pickedDate = res);
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.zoneColor;
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.fromLTRB(18, 12, 18, MediaQuery.of(context).viewInsets.bottom + 20),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(4))),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(color: c.withOpacity(0.12), borderRadius: BorderRadius.circular(12)),
                  child: Icon(Icons.add_task_rounded, color: c, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(widget.editing == null ? '${widget.zone.name}-এ নতুন কাজ' : 'কাজ এডিট করুন', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                      const Text('প্রাইওরিটি, তারিখ ও ঘড়ি সেট করুন', style: TextStyle(fontSize: 11.5, color: Colors.grey)),
                    ],
                  ),
                ),
                IconButton.filledTonal(
                  tooltip: 'ভয়েসে বলুন',
                  style: IconButton.styleFrom(backgroundColor: Colors.deepOrange.shade50),
                  icon: const Icon(Icons.mic, color: Colors.deepOrange),
                  onPressed: () {
                    Navigator.pop(context);
                    showModalBottomSheet(context: context, isScrollControlled: true, backgroundColor: Colors.transparent, builder: (_) => const VoiceEntrySheet());
                  },
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _titleCtrl,
              autofocus: true,
              decoration: InputDecoration(
                labelText: 'কাজের বিবরণ',
                hintText: 'যেমন: ব্যাটারি ভোল্টেজ চেক করতে হবে',
                prefixIcon: Icon(Icons.edit_note_rounded, color: c),
                filled: true,
                fillColor: Colors.grey.shade50,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: _quickSuggestions
                  .map((s) => ActionChip(
                        label: Text(s, style: const TextStyle(fontSize: 11)),
                        backgroundColor: c.withOpacity(0.07),
                        side: BorderSide(color: c.withOpacity(0.25)),
                        visualDensity: VisualDensity.compact,
                        onPressed: () => setState(() => _titleCtrl.text = s),
                      ))
                  .toList(),
            ),
            const SizedBox(height: 12),

            // 1. Smart Priority Selector
            const Text('গুরুত্ব (Priority ও অ্যালার্ম বিরতি):', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5)),
            const SizedBox(height: 6),
            Row(
              children: [
                _priChip(TaskPriority.urgent, 'জরুরি (১৫ মি.)', Colors.red.shade700),
                const SizedBox(width: 6),
                _priChip(TaskPriority.important, 'গুরুত্বপূর্ণ (৩০ মি.)', Colors.orange.shade800),
                const SizedBox(width: 6),
                _priChip(TaskPriority.normal, 'সাধারণ (১ ঘণ্টা)', Colors.blue.shade700),
              ],
            ),
            const SizedBox(height: 12),

            // 2. Calendar Repeat Selector
            const Text('ক্যালেন্ডার রিপিট:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5)),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              children: [
                _repChip(TaskRepeatType.once, 'একবার'),
                _repChip(TaskRepeatType.daily, 'প্রতিদিন'),
                _repChip(TaskRepeatType.weekly, 'সাপ্তাহিক'),
                _repChip(TaskRepeatType.monthly, 'মাসিক'),
              ],
            ),
            if (_repeatType == TaskRepeatType.monthly) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  const Text('প্রতি মাসের কত তারিখ:', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
                  const SizedBox(width: 10),
                  DropdownButton<int>(
                    value: _dayOfMonth.clamp(1, 28),
                    items: List.generate(28, (i) => i + 1)
                        .map((d) => DropdownMenuItem(value: d, child: Text('$d তারিখ')))
                        .toList(),
                    onChanged: (v) => setState(() => _dayOfMonth = v ?? 5),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 10),

            // 3. Date & Clock Time Picker
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: _pickedTime != null ? c.withOpacity(0.06) : Colors.grey.shade50,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: _pickedTime != null ? c.withOpacity(0.4) : Colors.grey.shade200),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.access_time_filled_rounded, size: 17, color: _pickedTime != null ? c : Colors.blueGrey),
                      const SizedBox(width: 6),
                      const Expanded(child: Text('নির্দিষ্ট তারিখ ও ঘড়ি (ঐচ্ছিক)', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12.5))),
                      if (_pickedTime != null || _pickedDate != null)
                        InkWell(
                          onTap: () => setState(() { _pickedTime = null; _pickedDate = null; }),
                          child: const Text('মুছুন', style: TextStyle(fontSize: 11.5, color: Colors.redAccent, fontWeight: FontWeight.w600)),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _pickClockTime,
                          icon: Icon(Icons.schedule_rounded, size: 16, color: c),
                          label: Text(_pickedTime == null ? 'সময় (ঘড়ি)' : _pickedTime!.format(context), style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: _pickedTime != null ? c : Colors.black87)),
                          style: OutlinedButton.styleFrom(backgroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 9)),
                        ),
                      ),
                      if (_repeatType == TaskRepeatType.once) ...[
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _pickCalendarDate,
                            icon: Icon(Icons.calendar_today_rounded, size: 15, color: c),
                            label: Text(_pickedDate == null ? 'তারিখ (Date)' : DateFormatter.formatShortDate(_pickedDate!), style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: _pickedDate != null ? c : Colors.black87)),
                            style: OutlinedButton.styleFrom(backgroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 9)),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),

            // 4. Quantity Stepper
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(color: Colors.grey.shade50, borderRadius: BorderRadius.circular(14), border: Border.all(color: Colors.grey.shade200)),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('কাজের পরিমাণ / সংখ্যা', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(visualDensity: VisualDensity.compact, icon: Icon(Icons.remove_circle_outline, size: 20, color: _qty > 1 ? c : Colors.grey), onPressed: _qty > 1 ? () => setState(() => _qty--) : null),
                      Text('$_qty', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: c)),
                      IconButton(visualDensity: VisualDensity.compact, icon: Icon(Icons.add_circle_outline, size: 20, color: c), onPressed: () => setState(() => _qty++)),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: () async {
                final t = _titleCtrl.text.trim();
                if (t.isEmpty) return;
                final timeStr = _pickedTime == null ? null : '${_pickedTime!.hour.toString().padLeft(2, '0')}:${_pickedTime!.minute.toString().padLeft(2, '0')}';
                final dateStr = (_repeatType != TaskRepeatType.once || _pickedDate == null)
                    ? null
                    : '${_pickedDate!.year}-${_pickedDate!.month.toString().padLeft(2, '0')}-${_pickedDate!.day.toString().padLeft(2, '0')}';
                await widget.onSave(
                  title: t,
                  qty: _qty,
                  priority: _priority,
                  repeatType: _repeatType,
                  repeatDayOfMonth: _repeatType == TaskRepeatType.monthly ? _dayOfMonth : null,
                  scheduledDateIso: dateStr,
                  scheduledTime: timeStr,
                );
                if (context.mounted) Navigator.pop(context);
              },
              style: FilledButton.styleFrom(backgroundColor: c, padding: const EdgeInsets.symmetric(vertical: 13), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
              icon: const Icon(Icons.check_circle_outline),
              label: const Text('কাজটি সেভ করুন', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14.5)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _priChip(TaskPriority p, String label, Color color) {
    final sel = _priority == p;
    return Expanded(
      child: InkWell(
        onTap: () => setState(() => _priority = p),
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: sel ? color : color.withOpacity(0.08),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: color.withOpacity(sel ? 1 : 0.35)),
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: sel ? Colors.white : color)),
          ),
        ),
      ),
    );
  }

  Widget _repChip(TaskRepeatType r, String label) {
    final sel = _repeatType == r;
    return ChoiceChip(
      label: Text(label, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: sel ? Colors.white : Colors.black87)),
      selected: sel,
      selectedColor: widget.zoneColor,
      visualDensity: VisualDensity.compact,
      onSelected: (_) => setState(() => _repeatType = r),
    );
  }
}
