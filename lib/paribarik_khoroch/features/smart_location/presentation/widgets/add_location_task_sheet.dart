import 'package:flutter/material.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../models/location_zone_model.dart';
import '../../services/smart_location_service.dart';

enum _ClockMode { anytime, specificClocks, timeWindow }

class AddLocationTaskSheet extends StatefulWidget {
  final LocationZoneModel zone;
  final LocationTaskModel? editing;
  final LocationTaskModel? voicePrefill;
  final Color zoneColor;
  final Future<void> Function({
    required String zoneId,
    required String title,
    required int qty,
    required TaskPriority priority,
    int? customIntervalMinutes,
    required TaskRepeatType repeatType,
    int? repeatDayOfMonth,
    String? scheduledDateIso,
    String? scheduledTime,
    List<String> scheduledTimes,
    String? timeWindowStart,
    String? timeWindowEnd,
  }) onSave;

  const AddLocationTaskSheet({
    super.key,
    required this.zone,
    required this.zoneColor,
    required this.onSave,
    this.editing,
    this.voicePrefill,
  });

  static Future<void> show(
    BuildContext context, {
    required LocationZoneModel zone,
    required Color zoneColor,
    required Future<void> Function({
      required String zoneId,
      required String title,
      required int qty,
      required TaskPriority priority,
      int? customIntervalMinutes,
      required TaskRepeatType repeatType,
      int? repeatDayOfMonth,
      String? scheduledDateIso,
      String? scheduledTime,
      List<String> scheduledTimes,
      String? timeWindowStart,
      String? timeWindowEnd,
    }) onSave,
    LocationTaskModel? editing,
    LocationTaskModel? voicePrefill,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => AddLocationTaskSheet(
        zone: zone,
        zoneColor: zoneColor,
        onSave: onSave,
        editing: editing,
        voicePrefill: voicePrefill,
      ),
    );
  }

  @override
  State<AddLocationTaskSheet> createState() => _AddLocationTaskSheetState();
}

class _AddLocationTaskSheetState extends State<AddLocationTaskSheet> {
  static const _addNewTitleKey = '__add_new_task_title__';
  static const _customIntervalKey = -1;
  static const _presetIntervals = <int, String>{
    15: 'প্রতি ১৫ মিনিট পর পর',
    30: 'প্রতি ৩০ মিনিট পর পর',
    60: 'প্রতি ১ ঘণ্টা পর পর',
    120: 'প্রতি ২ ঘণ্টা পর পর',
    180: 'প্রতি ৩ ঘণ্টা পর পর',
    360: 'প্রতি ৬ ঘণ্টা পর পর',
    600: 'প্রতি ১০ ঘণ্টা পর পর',
  };

  late LocationZoneModel _selectedZone;
  late TextEditingController _customTitleCtrl;
  late TextEditingController _customIntervalCtrl;
  String _selectedTitleDropdown = _addNewTitleKey;
  late int _qty;
  late TaskPriority _priority;
  late int _intervalChoice; // preset minutes or _customIntervalKey
  bool _customIntervalIsHours = true;
  late TaskRepeatType _repeatType;
  DateTime? _pickedDate;
  _ClockMode _clockMode = _ClockMode.anytime;
  final List<TimeOfDay> _specificClocks = [];
  TimeOfDay _windowStart = const TimeOfDay(hour: 21, minute: 0);
  TimeOfDay _windowEnd = const TimeOfDay(hour: 23, minute: 0);

  TimeOfDay? _parseTime(String? hhmm) {
    if (hhmm == null || !hhmm.contains(':')) return null;
    final p = hhmm.split(':');
    final h = int.tryParse(p[0]);
    final m = int.tryParse(p[1]);
    if (h == null || m == null) return null;
    return TimeOfDay(hour: h.clamp(0, 23), minute: m.clamp(0, 59));
  }

  String _fmt24(TimeOfDay t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  @override
  void initState() {
    super.initState();
    _selectedZone = widget.zone;
    final src = widget.editing ?? widget.voicePrefill;
    final savedTitles = SmartLocationService.instance.savedTitlesForZoneType(_selectedZone.type);

    final initTitle = src?.title.trim() ?? '';
    if (initTitle.isNotEmpty && savedTitles.contains(initTitle)) {
      _selectedTitleDropdown = initTitle;
      _customTitleCtrl = TextEditingController();
    } else if (initTitle.isNotEmpty) {
      _selectedTitleDropdown = _addNewTitleKey;
      _customTitleCtrl = TextEditingController(text: initTitle);
    } else {
      _selectedTitleDropdown = savedTitles.isNotEmpty ? savedTitles.first : _addNewTitleKey;
      _customTitleCtrl = TextEditingController();
    }

    _qty = src?.quantity ?? 1;
    _priority = src?.priority ?? TaskPriority.normal;
    _repeatType = src?.repeatType ?? TaskRepeatType.once;

    final initInt = src?.customIntervalMinutes ?? src?.effectiveIntervalMinutes ?? 60;
    if (_presetIntervals.containsKey(initInt)) {
      _intervalChoice = initInt;
      _customIntervalCtrl = TextEditingController();
    } else {
      _intervalChoice = _customIntervalKey;
      if (initInt >= 60 && initInt % 60 == 0) {
        _customIntervalIsHours = true;
        _customIntervalCtrl = TextEditingController(text: '${initInt ~/ 60}');
      } else {
        _customIntervalIsHours = false;
        _customIntervalCtrl = TextEditingController(text: '$initInt');
      }
    }

    if (src?.scheduledDateIso != null && src!.scheduledDateIso!.isNotEmpty) {
      _pickedDate = DateTime.tryParse(src.scheduledDateIso!);
    }

    if (src != null && src.hasTimeWindow) {
      _clockMode = _ClockMode.timeWindow;
      _windowStart = _parseTime(src.timeWindowStart) ?? _windowStart;
      _windowEnd = _parseTime(src.timeWindowEnd) ?? _windowEnd;
    } else if (src != null && src.allClockTimes.isNotEmpty) {
      _clockMode = _ClockMode.specificClocks;
      for (final s in src.allClockTimes) {
        final t = _parseTime(s);
        if (t != null) _specificClocks.add(t);
      }
    }
  }

  @override
  void dispose() {
    _customTitleCtrl.dispose();
    _customIntervalCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickCalendarDate() async {
    final now = DateTime.now();
    final res = await showDatePicker(
      context: context,
      initialDate: _pickedDate ?? now,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: now.add(const Duration(days: 365 * 5)),
    );
    if (res != null) setState(() => _pickedDate = res);
  }

  Future<void> _addSpecificClock() async {
    final res = await showTimePicker(context: context, initialTime: TimeOfDay.now());
    if (res != null) {
      setState(() {
        final exists = _specificClocks.any((t) => t.hour == res.hour && t.minute == res.minute);
        if (!exists) _specificClocks.add(res);
      });
    }
  }

  Future<void> _pickWindowTime(bool isStart) async {
    final res = await showTimePicker(
      context: context,
      initialTime: isStart ? _windowStart : _windowEnd,
    );
    if (res != null) {
      setState(() {
        if (isStart) {
          _windowStart = res;
        } else {
          _windowEnd = res;
        }
      });
    }
  }

  int _resolvedIntervalMinutes() {
    if (_intervalChoice != _customIntervalKey) return _intervalChoice;
    final val = int.tryParse(_customIntervalCtrl.text.trim()) ?? 1;
    final mins = _customIntervalIsHours ? val * 60 : val;
    return mins.clamp(5, 1440);
  }

  Widget _segmentCard({
    required IconData icon,
    required Color accent,
    required String title,
    String? subtitle,
    required Widget child,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: accent.withValues(alpha: 0.28), width: 1.2),
        boxShadow: [
          BoxShadow(
            color: accent.withValues(alpha: 0.06),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                Icon(icon, color: accent, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: accent,
                        ),
                      ),
                      if (subtitle != null)
                        Text(
                          subtitle,
                          style: TextStyle(fontSize: 11.5, color: Colors.grey.shade700),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = switch (_selectedZone.type) {
      ZoneType.quick => const Color(0xFFD84315),
      ZoneType.office => const Color(0xFF00695C),
      _ => const Color(0xFF1565C0),
    };
    final savedTitles = SmartLocationService.instance.savedTitlesForZoneType(_selectedZone.type);
    final titleOptions = <String>[...savedTitles, _addNewTitleKey];
    final safeTitleVal = titleOptions.contains(_selectedTitleDropdown) ? _selectedTitleDropdown : _addNewTitleKey;

    final selectableZones = SmartLocationService.instance.zones
        .where((z) => z.type == ZoneType.quick || z.type == ZoneType.office || z.type == ZoneType.home)
        .toList();

    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFFF4F6FA),
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.fromLTRB(16, 10, 16, MediaQuery.of(context).viewInsets.bottom + 18),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 44,
                height: 4.5,
                decoration: BoxDecoration(color: Colors.grey.shade400, borderRadius: BorderRadius.circular(4)),
              ),
            ),
            const SizedBox(height: 12),

            // Top Header
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: [c, c.withValues(alpha: 0.85)]),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  const CircleAvatar(
                    backgroundColor: Colors.white24,
                    child: Icon(Icons.add_task_rounded, color: Colors.white, size: 22),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.editing != null
                              ? 'রিমাইন্ডার এডিট করুন'
                              : (widget.voicePrefill != null
                                  ? 'ভয়েস রিমাইন্ডার রিভিউ'
                                  : '${_selectedZone.name}-এ নতুন কাজ'),
                          style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.bold, color: Colors.white),
                        ),
                        const Text(
                          'প্রতিটি সেগমেন্ট নিজের মতো সেট করুন',
                          style: TextStyle(fontSize: 12, color: Colors.white70),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Zone selector when opened from Voice (Quick Alarm / Office / Home)
            if (widget.voicePrefill != null && selectableZones.length >= 2) ...[
              const SizedBox(height: 12),
              Row(
                children: selectableZones.map((z) {
                  final sel = z.id == _selectedZone.id;
                  final zColor = switch (z.type) {
                    ZoneType.quick => const Color(0xFFD84315),
                    ZoneType.office => const Color(0xFF00695C),
                    _ => const Color(0xFF1565C0),
                  };
                  final shortName = switch (z.type) {
                    ZoneType.quick => 'কুইক অ্যালার্ম',
                    ZoneType.office => 'অফিস',
                    _ => 'বাসা',
                  };
                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 3),
                      child: ChoiceChip(
                        label: Center(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              shortName,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: sel ? Colors.white : Colors.black87,
                              ),
                            ),
                          ),
                        ),
                        selected: sel,
                        selectedColor: zColor,
                        onSelected: (_) => setState(() => _selectedZone = z),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
            const SizedBox(height: 14),

            // SEGMENT 1: কাজের বিবরণ (Dropdown + Auto-save new task)
            _segmentCard(
              icon: Icons.assignment_rounded,
              accent: c,
              title: '১. কাজের বিবরণ',
              subtitle: 'আগের কাজ ড্রপডাউন থেকে নিন অথবা নতুন লিখুন (অটো সেভ হবে)',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  DropdownButtonFormField<String>(
                    value: safeTitleVal,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: 'কাজ নির্বাচন করুন',
                      filled: true,
                      fillColor: Colors.grey.shade50,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    items: titleOptions.map((item) {
                      final isNew = item == _addNewTitleKey;
                      return DropdownMenuItem(
                        value: item,
                        child: Row(
                          children: [
                            if (isNew) ...[
                              Icon(Icons.add_circle_outline, size: 18, color: c),
                              const SizedBox(width: 6),
                            ],
                            Expanded(
                              child: Text(
                                isNew ? '+ নতুন কাজ লিখুন (ড্রপডাউনে সেভ হবে)' : item,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontWeight: isNew ? FontWeight.bold : FontWeight.w500,
                                  color: isNew ? c : Colors.black87,
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                    onChanged: (v) {
                      if (v == null) return;
                      setState(() => _selectedTitleDropdown = v);
                    },
                  ),
                  if (safeTitleVal == _addNewTitleKey) ...[
                    const SizedBox(height: 10),
                    TextField(
                      controller: _customTitleCtrl,
                      autofocus: widget.voicePrefill == null,
                      decoration: InputDecoration(
                        labelText: 'নতুন কাজের নাম লিখুন',
                        hintText: _selectedZone.type == ZoneType.office
                            ? 'যেমন: ট্রান্সফরমার অয়েল চেক'
                            : 'যেমন: বাসার পানির ট্যাংক চেক',
                        prefixIcon: Icon(Icons.edit_note_rounded, color: c),
                        filled: true,
                        fillColor: Colors.grey.shade50,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ],
                ],
              ),
            ),

            // SEGMENT 2: গুরুত্ব ও অ্যালার্ম বিরতি (Dropdown + Custom Type)
            _segmentCard(
              icon: Icons.notifications_active_rounded,
              accent: const Color(0xFFD84315),
              title: '২. গুরুত্ব ও অ্যালার্ম বিরতি',
              subtitle: 'কতক্ষণ পর পর অ্যালার্ম বাজবে তা ড্রপডাউন বা কাস্টম টাইপ করুন',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      _priButton(TaskPriority.urgent, 'জরুরি', Colors.red.shade700, defaultMinutes: 15),
                      const SizedBox(width: 8),
                      _priButton(TaskPriority.important, 'গুরুত্বপূর্ণ', Colors.orange.shade800, defaultMinutes: 30),
                      const SizedBox(width: 8),
                      _priButton(TaskPriority.normal, 'সাধারণ', Colors.blue.shade700, defaultMinutes: 60),
                    ],
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<int>(
                    value: _intervalChoice,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: 'অ্যালার্ম বিরতি (কতক্ষণ পর পর)',
                      prefixIcon: const Icon(Icons.timer_outlined, color: Color(0xFFD84315)),
                      filled: true,
                      fillColor: Colors.grey.shade50,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    items: [
                      ..._presetIntervals.entries.map(
                        (e) => DropdownMenuItem(value: e.key, child: Text(e.value)),
                      ),
                      const DropdownMenuItem(
                        value: _customIntervalKey,
                        child: Text(
                          '+ কাস্টম সময় লিখুন (যেমন: ৪ ঘণ্টা বা ৪৫ মিনিট)',
                          style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFFD84315)),
                        ),
                      ),
                    ],
                    onChanged: (v) {
                      if (v == null) return;
                      setState(() => _intervalChoice = v);
                    },
                  ),
                  if (_intervalChoice == _customIntervalKey) ...[
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          flex: 3,
                          child: TextField(
                            controller: _customIntervalCtrl,
                            keyboardType: TextInputType.number,
                            decoration: InputDecoration(
                              labelText: 'সংখ্যা লিখুন',
                              hintText: _customIntervalIsHours ? 'যেমন: 4' : 'যেমন: 45',
                              filled: true,
                              fillColor: Colors.grey.shade50,
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          flex: 3,
                          child: DropdownButtonFormField<bool>(
                            value: _customIntervalIsHours,
                            decoration: InputDecoration(
                              labelText: 'একক',
                              filled: true,
                              fillColor: Colors.grey.shade50,
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            items: const [
                              DropdownMenuItem(value: true, child: Text('ঘণ্টা পর পর')),
                              DropdownMenuItem(value: false, child: Text('মিনিট পর পর')),
                            ],
                            onChanged: (v) => setState(() => _customIntervalIsHours = v ?? true),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),

            // SEGMENT 3: ক্যালেন্ডার রিপিট ও তারিখ নির্বাচন
            _segmentCard(
              icon: Icons.calendar_month_rounded,
              accent: const Color(0xFF3949AB),
              title: '৩. ক্যালেন্ডার রিপিট ও তারিখ',
              subtitle: 'রিপিটের ধরন বেছে নিন এবং ক্যালেন্ডার থেকে যেকোনো তারিখ সেট করুন',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  DropdownButtonFormField<TaskRepeatType>(
                    value: _repeatType,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: 'কত দিন পর পর রিপিট হবে',
                      prefixIcon: const Icon(Icons.repeat_rounded, color: Color(0xFF3949AB)),
                      filled: true,
                      fillColor: Colors.grey.shade50,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    items: const [
                      DropdownMenuItem(value: TaskRepeatType.once, child: Text('একদিন (শুধু একবার)')),
                      DropdownMenuItem(value: TaskRepeatType.daily, child: Text('প্রতিদিন (Daily)')),
                      DropdownMenuItem(value: TaskRepeatType.weekly, child: Text('সাপ্তাহিক (Weekly)')),
                      DropdownMenuItem(value: TaskRepeatType.monthly, child: Text('মাসিক (Monthly)')),
                      DropdownMenuItem(value: TaskRepeatType.yearly, child: Text('বাৎসরিক (Yearly)')),
                    ],
                    onChanged: (v) {
                      if (v != null) setState(() => _repeatType = v);
                    },
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _pickCalendarDate,
                          icon: const Icon(Icons.event_rounded, color: Color(0xFF3949AB)),
                          label: Text(
                            _pickedDate == null
                                ? 'ক্যালেন্ডার থেকে তারিখ সেট করুন (ঐচ্ছিক)'
                                : 'নির্বাচিত তারিখ: ${DateFormatter.formatShortDate(_pickedDate!)}',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                              color: _pickedDate != null ? const Color(0xFF3949AB) : Colors.black87,
                            ),
                          ),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 12),
                            side: BorderSide(color: const Color(0xFF3949AB).withValues(alpha: 0.45)),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                        ),
                      ),
                      if (_pickedDate != null) ...[
                        const SizedBox(width: 6),
                        IconButton(
                          tooltip: 'তারিখ মুছুন',
                          icon: const Icon(Icons.close_rounded, color: Colors.redAccent),
                          onPressed: () => setState(() => _pickedDate = null),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),

            // SEGMENT 4: ঘড়ির সময় নির্ধারণ (Anytime / Specific or Multiple Clocks / Time Window Phase)
            _segmentCard(
              icon: Icons.schedule_rounded,
              accent: const Color(0xFF00796B),
              title: '৪. ঘড়ির সময় নির্ধারণ',
              subtitle: 'একটি বা একাধিক ঘড়ি অথবা নির্দিষ্ট সময়সীমা (ফেজ) সেট করুন',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      _modeTab(_ClockMode.anytime, 'যেকোনো সময়'),
                      const SizedBox(width: 6),
                      _modeTab(_ClockMode.specificClocks, 'নির্দিষ্ট / একাধিক ঘড়ি'),
                      const SizedBox(width: 6),
                      _modeTab(_ClockMode.timeWindow, 'সময়সীমা (ফেজ)'),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (_clockMode == _ClockMode.anytime)
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.teal.shade50,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Text(
                        'লোকেশনে ঢুকলেই অ্যালার্ম চালু হয়ে যাবে (কোনো নির্দিষ্ট ঘড়ি ছাড়া)।',
                        style: TextStyle(fontSize: 12.5, color: Color(0xFF004D40)),
                      ),
                    )
                  else if (_clockMode == _ClockMode.specificClocks) ...[
                    // 1-tap quick timer presets (+15m, +30m, +1h)
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [15, 30, 60].map((mins) {
                        final label = mins == 60 ? '+১ ঘণ্টা পর' : '+$mins মি. পর';
                        return ActionChip(
                          avatar: const Icon(Icons.bolt_rounded, size: 15, color: Color(0xFF00796B)),
                          label: Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF00796B))),
                          backgroundColor: Colors.teal.shade50,
                          side: BorderSide(color: Colors.teal.shade200),
                          onPressed: () {
                            final t = DateTime.now().add(Duration(minutes: mins));
                            final tod = TimeOfDay(hour: t.hour, minute: t.minute);
                            setState(() {
                              _pickedDate ??= t;
                              if (!_specificClocks.any((e) => e.hour == tod.hour && e.minute == tod.minute)) {
                                _specificClocks.add(tod);
                              }
                            });
                          },
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 8),
                    if (_specificClocks.isNotEmpty)
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: _specificClocks
                            .map((t) => InputChip(
                                  avatar: const Icon(Icons.alarm, size: 16, color: Color(0xFF00796B)),
                                  label: Text(
                                    t.format(context),
                                    style: const TextStyle(fontWeight: FontWeight.bold),
                                  ),
                                  backgroundColor: Colors.teal.shade50,
                                  deleteIconColor: Colors.redAccent,
                                  onDeleted: () => setState(() => _specificClocks.remove(t)),
                                ))
                            .toList(),
                      ),
                    if (_specificClocks.isNotEmpty) const SizedBox(height: 10),
                    OutlinedButton.icon(
                      onPressed: _addSpecificClock,
                      icon: const Icon(Icons.add_alarm_rounded, color: Color(0xFF00796B)),
                      label: Text(
                        _specificClocks.isEmpty ? 'ঘড়ির সময় যোগ করুন' : '+ আরও একটি ঘড়ির সময় যোগ করুন',
                        style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF00796B)),
                      ),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 11),
                        side: const BorderSide(color: Color(0xFF00796B)),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ] else ...[
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => _pickWindowTime(true),
                            icon: const Icon(Icons.play_arrow_rounded, color: Color(0xFF00796B)),
                            label: Text(
                              'শুরু: ${_windowStart.format(context)}',
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                            ),
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                          ),
                        ),
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 6),
                          child: Icon(Icons.arrow_forward_rounded, size: 18, color: Color(0xFF00796B)),
                        ),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => _pickWindowTime(false),
                            icon: const Icon(Icons.stop_rounded, color: Colors.redAccent),
                            label: Text(
                              'শেষ: ${_windowEnd.format(context)}',
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                            ),
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(9),
                      decoration: BoxDecoration(
                        color: Colors.teal.shade50,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '${_windowStart.format(context)} থেকে ${_windowEnd.format(context)} পর্যন্ত আপনার নির্ধারিত বিরতিতে বারবার অ্যালার্ম বাজবে।',
                        style: const TextStyle(fontSize: 12, color: Color(0xFF004D40), fontWeight: FontWeight.w500),
                      ),
                    ),
                  ],
                ],
              ),
            ),

            // SEGMENT 5: কাজের পরিমাণ / সংখ্যা (Optional)
            _segmentCard(
              icon: Icons.format_list_numbered_rounded,
              accent: const Color(0xFF6A1B9A),
              title: '৫. কাজের পরিমাণ / সংখ্যা (ঐচ্ছিক)',
              subtitle: 'যেমন: ৫টি ফাইল সাইন বা ৪টি ব্যাটারি চেক (একটি কাজ হলে ১ রাখুন)',
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    _qty == 1 ? 'সাধারণ ১টি কাজ' : 'মোট $_qtyটি ধাপ/আইটেম সম্পন্ন করতে হবে',
                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5),
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton.filledTonal(
                        icon: const Icon(Icons.remove, size: 18),
                        onPressed: _qty > 1 ? () => setState(() => _qty--) : null,
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Text('$_qty', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Color(0xFF6A1B9A))),
                      ),
                      IconButton.filledTonal(
                        icon: const Icon(Icons.add, size: 18),
                        onPressed: () => setState(() => _qty++),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Save Button
            FilledButton.icon(
              onPressed: () async {
                final title = (safeTitleVal == _addNewTitleKey ? _customTitleCtrl.text : safeTitleVal).trim();
                if (title.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('অনুগ্রহ করে কাজের নাম লিখুন বা ড্রপডাউন থেকে নির্বাচন করুন।')),
                  );
                  return;
                }
                final dateStr = _pickedDate == null
                    ? null
                    : '${_pickedDate!.year}-${_pickedDate!.month.toString().padLeft(2, '0')}-${_pickedDate!.day.toString().padLeft(2, '0')}';
                final clocks = _clockMode == _ClockMode.specificClocks
                    ? _specificClocks.map(_fmt24).toList()
                    : const <String>[];
                final wStart = _clockMode == _ClockMode.timeWindow ? _fmt24(_windowStart) : null;
                final wEnd = _clockMode == _ClockMode.timeWindow ? _fmt24(_windowEnd) : null;

                await widget.onSave(
                  zoneId: _selectedZone.id,
                  title: title,
                  qty: _qty,
                  priority: _priority,
                  customIntervalMinutes: _resolvedIntervalMinutes(),
                  repeatType: _repeatType,
                  repeatDayOfMonth: _repeatType == TaskRepeatType.monthly ? (_pickedDate?.day ?? DateTime.now().day) : null,
                  scheduledDateIso: dateStr,
                  scheduledTime: clocks.isNotEmpty ? clocks.first : null,
                  scheduledTimes: clocks,
                  timeWindowStart: wStart,
                  timeWindowEnd: wEnd,
                );
                if (context.mounted) Navigator.pop(context);
              },
              style: FilledButton.styleFrom(
                backgroundColor: c,
                padding: const EdgeInsets.symmetric(vertical: 15),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              icon: const Icon(Icons.check_circle_outline, size: 22),
              label: const Text('কাজটি সেভ করুন', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15.5)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _priButton(TaskPriority p, String label, Color color, {required int defaultMinutes}) {
    final sel = _priority == p;
    return Expanded(
      child: InkWell(
        onTap: () => setState(() {
          _priority = p;
          if (_intervalChoice != _customIntervalKey) {
            _intervalChoice = defaultMinutes;
          }
        }),
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: sel ? color : color.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: color.withValues(alpha: sel ? 1 : 0.35)),
          ),
          child: Text(
            label,
            style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: sel ? Colors.white : color),
          ),
        ),
      ),
    );
  }

  Widget _modeTab(_ClockMode mode, String label) {
    final sel = _clockMode == mode;
    const accent = Color(0xFF00796B);
    return Expanded(
      child: InkWell(
        onTap: () => setState(() => _clockMode = mode),
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 4),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: sel ? accent : Colors.grey.shade100,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: sel ? accent : Colors.grey.shade300),
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.bold,
                color: sel ? Colors.white : Colors.black87,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
