import 'package:flutter/material.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../ai/smart_entry/screens/voice_entry_sheet.dart';
import '../../models/location_zone_model.dart';

/// Modern rounded bottom sheet for adding/editing a location task with
/// quick suggestions, quantity stepper pill, Date & Clock picker, daily repeat & voice mic shortcut.
class AddLocationTaskSheet extends StatefulWidget {
  final LocationZoneModel zone;
  final LocationTaskModel? editing;
  final Color zoneColor;
  final Future<void> Function(
    String title,
    int qty,
    bool isDaily,
    String? scheduledDateIso,
    String? scheduledTime,
  ) onSave;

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
    required Future<void> Function(
      String title,
      int qty,
      bool isDaily,
      String? scheduledDateIso,
      String? scheduledTime,
    ) onSave,
    LocationTaskModel? editing,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => AddLocationTaskSheet(
        zone: zone,
        zoneColor: zoneColor,
        onSave: onSave,
        editing: editing,
      ),
    );
  }

  @override
  State<AddLocationTaskSheet> createState() => _AddLocationTaskSheetState();
}

class _AddLocationTaskSheetState extends State<AddLocationTaskSheet> {
  late final TextEditingController _titleCtrl;
  late int _qty;
  late bool _daily;
  DateTime? _pickedDate;
  TimeOfDay? _pickedTime;

  List<String> get _quickSuggestions => widget.zone.type == ZoneType.office
      ? const ['ফাইল সাইন করা', 'বিল চেক করা', 'স্যারের সাথে মিটিং', 'চিঠি পাঠানো', 'মিলের টাকা দেওয়া']
      : const ['গ্যাস সিলিন্ডার চেক', 'ওষুধ খাওয়া', 'পানির ফিল্টার চেক', 'বাচ্চাদের পড়া দেখা', 'বাজার মিলানো'];

  @override
  void initState() {
    super.initState();
    _titleCtrl = TextEditingController(text: widget.editing?.title ?? '');
    _qty = widget.editing?.quantity ?? 1;
    _daily = widget.editing?.isDailyRepeat ?? false;
    final sd = widget.editing?.scheduledDateIso;
    if (sd != null && sd.isNotEmpty) {
      _pickedDate = DateTime.tryParse(sd);
    }
    final st = widget.editing?.scheduledTime;
    if (st != null && st.contains(':')) {
      final parts = st.split(':');
      final h = int.tryParse(parts[0]);
      final m = int.tryParse(parts[1]);
      if (h != null && m != null) _pickedTime = TimeOfDay(hour: h, minute: m);
    }
  }

  Future<void> _pickClockTime() async {
    final res = await showTimePicker(
      context: context,
      initialTime: _pickedTime ?? TimeOfDay.now(),
    );
    if (res != null) {
      setState(() {
        _pickedTime = res;
        if (!_daily && _pickedDate == null) _pickedDate = DateTime.now();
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
  void dispose() {
    _titleCtrl.dispose();
    super.dispose();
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
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(4)),
              ),
            ),
            const SizedBox(height: 14),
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
                      Text(
                        widget.editing == null ? '${widget.zone.name}-এ নতুন কাজ' : 'কাজ এডিট করুন',
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                      const Text('লোকেশনে ঢুকলেই অ্যালার্ম মনে করিয়ে দেবে', style: TextStyle(fontSize: 11.5, color: Colors.grey)),
                    ],
                  ),
                ),
                IconButton.filledTonal(
                  tooltip: 'ভয়েসে বলুন',
                  style: IconButton.styleFrom(backgroundColor: Colors.deepOrange.shade50),
                  icon: const Icon(Icons.mic, color: Colors.deepOrange),
                  onPressed: () {
                    Navigator.pop(context);
                    showModalBottomSheet(
                      context: context,
                      isScrollControlled: true,
                      backgroundColor: Colors.transparent,
                      builder: (_) => const VoiceEntrySheet(),
                    );
                  },
                ),
              ],
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _titleCtrl,
              autofocus: true,
              decoration: InputDecoration(
                labelText: 'কাজের বিবরণ',
                hintText: 'কী কাজ করতে হবে লিখুন...',
                prefixIcon: Icon(Icons.edit_note_rounded, color: c),
                filled: true,
                fillColor: Colors.grey.shade50,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: _quickSuggestions
                  .map((s) => ActionChip(
                        label: Text(s, style: const TextStyle(fontSize: 11.5)),
                        backgroundColor: c.withOpacity(0.07),
                        side: BorderSide(color: c.withOpacity(0.25)),
                        visualDensity: VisualDensity.compact,
                        onPressed: () => setState(() => _titleCtrl.text = s),
                      ))
                  .toList(),
            ),
            const SizedBox(height: 14),
            // Quantity Pill Row
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.grey.shade50,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.format_list_numbered_rounded, size: 19, color: Colors.blueGrey),
                      SizedBox(width: 8),
                      Text('কাজের পরিমাণ / সংখ্যা', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5)),
                    ],
                  ),
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: c.withOpacity(0.35)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          icon: Icon(Icons.remove, size: 18, color: _qty > 1 ? c : Colors.grey),
                          onPressed: _qty > 1 ? () => setState(() => _qty--) : null,
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          child: Text('$_qty', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: c)),
                        ),
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          icon: Icon(Icons.add, size: 18, color: c),
                          onPressed: () => setState(() => _qty++),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            // Date & Clock Time Picker Card
            Container(
              padding: const EdgeInsets.all(12),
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
                      Icon(Icons.access_time_filled_rounded, size: 18, color: _pickedTime != null ? c : Colors.blueGrey),
                      const SizedBox(width: 6),
                      const Expanded(
                        child: Text('নির্দিষ্ট তারিখ ও সময় (ঐচ্ছিক)', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                      ),
                      if (_pickedTime != null || _pickedDate != null)
                        InkWell(
                          onTap: () => setState(() {
                            _pickedTime = null;
                            _pickedDate = null;
                          }),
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
                          icon: Icon(Icons.schedule_rounded, size: 17, color: c),
                          label: Text(
                            _pickedTime == null ? 'সময় (ঘড়ি)' : _pickedTime!.format(context),
                            style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: _pickedTime != null ? c : Colors.black87),
                          ),
                          style: OutlinedButton.styleFrom(
                            backgroundColor: Colors.white,
                            side: BorderSide(color: _pickedTime != null ? c : Colors.grey.shade300),
                            padding: const EdgeInsets.symmetric(vertical: 10),
                          ),
                        ),
                      ),
                      if (!_daily) ...[
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _pickCalendarDate,
                            icon: Icon(Icons.calendar_today_rounded, size: 16, color: c),
                            label: Text(
                              _pickedDate == null ? 'তারিখ (Date)' : DateFormatter.formatShortDate(_pickedDate!),
                              style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: _pickedDate != null ? c : Colors.black87),
                            ),
                            style: OutlinedButton.styleFrom(
                              backgroundColor: Colors.white,
                              side: BorderSide(color: _pickedDate != null ? c : Colors.grey.shade300),
                              padding: const EdgeInsets.symmetric(vertical: 10),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'সময় সেট করলে ওই নির্দিষ্ট সময়ে এই লোকেশনে থাকলেই অ্যালার্ম বাজবে।',
                    style: TextStyle(fontSize: 10.5, color: Colors.grey.shade600),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Container(
              decoration: BoxDecoration(
                color: _daily ? c.withOpacity(0.08) : Colors.grey.shade50,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: _daily ? c.withOpacity(0.4) : Colors.grey.shade200),
              ),
              child: SwitchListTile(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                secondary: Icon(Icons.repeat_rounded, color: _daily ? c : Colors.grey),
                title: const Text('প্রতিদিন রিমাইন্ডার (Daily Repeat)', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
                subtitle: const Text('প্রতিদিন এই লোকেশনে এলে আবার চালু হবে', style: TextStyle(fontSize: 11)),
                activeThumbColor: c,
                value: _daily,
                onChanged: (v) => setState(() => _daily = v),
              ),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: () async {
                final t = _titleCtrl.text.trim();
                if (t.isEmpty) return;
                final timeStr = _pickedTime == null
                    ? null
                    : '${_pickedTime!.hour.toString().padLeft(2, '0')}:${_pickedTime!.minute.toString().padLeft(2, '0')}';
                final dateStr = (_daily || _pickedDate == null)
                    ? null
                    : '${_pickedDate!.year}-${_pickedDate!.month.toString().padLeft(2, '0')}-${_pickedDate!.day.toString().padLeft(2, '0')}';
                await widget.onSave(t, _qty, _daily, dateStr, timeStr);
                if (context.mounted) Navigator.pop(context);
              },
              style: FilledButton.styleFrom(
                backgroundColor: c,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              icon: const Icon(Icons.check_circle_outline),
              label: const Text('কাজটি সেভ করুন', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14.5)),
            ),
          ],
        ),
      ),
    );
  }
}
