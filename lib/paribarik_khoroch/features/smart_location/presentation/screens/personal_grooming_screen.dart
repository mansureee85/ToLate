import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../shared/controllers/finance_provider.dart';
import '../../../../shared/enums/transaction_type.dart';
import '../../../../shared/utils/item_name_normalizer.dart';
import '../../models/location_zone_model.dart';
import '../../services/smart_location_service.dart';

class PersonalGroomingScreen extends StatefulWidget {
  const PersonalGroomingScreen({super.key});

  @override
  State<PersonalGroomingScreen> createState() => _PersonalGroomingScreenState();
}

class _PersonalGroomingScreenState extends State<PersonalGroomingScreen> {
  static const _prefKey = 'personal_grooming_logs_v1';
  static const _prefIntervalKey = 'personal_hygiene_interval_days_v1';

  // keys: 'hygiene' (বগল ও অবাঞ্ছিত লোম পরিষ্কার), 'haircut' (চুল কাটা), 'beard' (দাড়ি কাটা/ট্রিম)
  Map<String, List<String>> _logs = {'hygiene': [], 'haircut': [], 'beard': []};
  int _hygieneIntervalDays = 15;
  int _selectedYear = DateTime.now().year;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_prefKey);
    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw) as Map;
        _logs = {
          'hygiene': List<String>.from(decoded['hygiene'] ?? const []),
          'haircut': List<String>.from(decoded['haircut'] ?? const []),
          'beard': List<String>.from(decoded['beard'] ?? const []),
        };
      } catch (_) {}
    }
    _hygieneIntervalDays = prefs.getInt(_prefIntervalKey) ?? 15;
    // Seed today's hygiene date (2026-12-30) on first open & schedule 15-day reminder if not yet logged
    if ((_logs['hygiene'] ?? const []).isEmpty) {
      const seedDateIso = '2026-12-30';
      _logs['hygiene'] = [seedDateIso];
      await _save();
      final dt = DateTime.tryParse(seedDateIso) ?? DateTime.now();
      await _scheduleNextHygieneReminder(dt);
    }
    if (mounted) setState(() => _loaded = true);
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefKey, jsonEncode(_logs));
    await prefs.setInt(_prefIntervalKey, _hygieneIntervalDays);
  }

  Future<void> _scheduleNextHygieneReminder(DateTime fromDate) async {
    final svc = SmartLocationService.instance;
    await svc.init();
    final nextDate = fromDate.add(Duration(days: _hygieneIntervalDays));
    final dateIso = '${nextDate.year}-${nextDate.month.toString().padLeft(2, '0')}-${nextDate.day.toString().padLeft(2, '0')}';

    // Remove previous pending hygiene reminder so there are no duplicates
    final existing = svc.tasks.where((t) => t.title.contains('ব্যক্তিগত পরিচ্ছন্নতা')).toList();
    for (final t in existing) {
      await svc.deleteTask(t.id);
    }

    await svc.addTask(
      zoneId: 'home_main',
      title: 'ব্যক্তিগত পরিচ্ছন্নতা (অবাঞ্ছিত লোম ও বগল পরিষ্কার)',
      priority: TaskPriority.important,
      customIntervalMinutes: 60,
      repeatType: TaskRepeatType.once,
      scheduledDateIso: dateIso,
      scheduledTime: '08:00',
      scheduledTimes: const ['08:00', '20:00'],
    );
  }

  Future<void> _logDate(String key, {DateTime? customDate}) async {
    final dt = customDate ?? DateTime.now();
    final iso = '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';
    final list = List<String>.from(_logs[key] ?? const []);
    if (!list.contains(iso)) {
      list.add(iso);
      list.sort((a, b) => b.compareTo(a));
    }
    _logs[key] = list;
    await _save();
    if (key == 'hygiene') {
      await _scheduleNextHygieneReminder(dt);
    }
    if (mounted) {
      setState(() {});
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: const Color(0xFF00796B),
          content: Text(
            key == 'hygiene'
                ? 'সংরক্ষিত হয়েছে! ঠিক $_hygieneIntervalDays দিন পর আবার অ্যালার্ম বাজবে।'
                : 'তারিখ (${DateFormatter.formatShortDate(dt)}) লগে যুক্ত হয়েছে!',
          ),
        ),
      );
    }
  }

  Future<void> _pickAndLogPastDate(String key) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: now,
      firstDate: DateTime(2024),
      lastDate: now,
    );
    if (picked != null) await _logDate(key, customDate: picked);
  }

  Future<void> _removeDate(String key, String iso) async {
    _logs[key]?.remove(iso);
    await _save();
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final finance = context.watch<FinanceProvider>();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    // Also include ALL salon/haircut expenses automatically for yearly count & auto-merge haircut dates!
    final allSalonExpenses = finance
        .getAllTransactions()
        .where((t) =>
            (t.type == TransactionType.expense || t.type == TransactionType.creditCardPurchase) &&
            ItemNameNormalizer.isGrooming(t))
        .toList();
    final salonExpenses = allSalonExpenses.where((t) => t.date.year == _selectedYear).toList();
    final salonTotal = salonExpenses.fold(0.0, (s, t) => s + t.amount);
    final autoHaircutDates = allSalonExpenses
        .map((t) => '${t.date.year}-${t.date.month.toString().padLeft(2, '0')}-${t.date.day.toString().padLeft(2, '0')}')
        .toSet();

    final years = <int>{now.year, 2027, 2026}.toList()..sort((a, b) => b.compareTo(a));

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FA),
      appBar: AppBar(
        title: const Text('ব্যক্তিগত পরিচ্ছন্নতা ও গ্রুমিং লগ', style: TextStyle(fontSize: 15.5)),
        backgroundColor: const Color(0xFF00695C),
        foregroundColor: Colors.white,
      ),
      body: !_loaded
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 28),
              children: [
                // Year selector
                Row(
                  children: years.map((y) {
                    final sel = y == _selectedYear;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text('$y সাল', style: TextStyle(fontWeight: FontWeight.bold, color: sel ? Colors.white : Colors.black87)),
                        selected: sel,
                        selectedColor: const Color(0xFF00695C),
                        onSelected: (_) => setState(() => _selectedYear = y),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 10),

                // 1. Hygiene 15-day Auto Reminder Card
                _buildTrackerCard(
                  keyName: 'hygiene',
                  title: 'ব্যক্তিগত পরিচ্ছন্নতা (অবাঞ্ছিত লোম ও বগল)',
                  subtitle: 'প্রতি $_hygieneIntervalDays দিন পর পর অটোমেটিক রিমাইন্ডার অ্যালার্ম',
                  icon: Icons.clean_hands_rounded,
                  color: const Color(0xFF00796B),
                  today: today,
                  showIntervalPicker: true,
                ),

                // 2. Haircut Tracker Card (auto-includes existing haircut/salon expense dates!)
                _buildTrackerCard(
                  keyName: 'haircut',
                  title: 'চুল কাটা (Haircut)',
                  subtitle: '$_selectedYear সালে সেলুন খরচ: ৳${salonTotal.toStringAsFixed(0)} (${salonExpenses.length} বার)',
                  icon: Icons.content_cut_rounded,
                  color: const Color(0xFF3949AB),
                  today: today,
                  extraAutoDates: autoHaircutDates,
                ),

                // 3. Beard Trim Tracker Card
                _buildTrackerCard(
                  keyName: 'beard',
                  title: 'দাড়ি কাটা / ট্রিম (Beard)',
                  subtitle: 'সারা বছরের তারিখ ও ব্যবধানের হিসাব',
                  icon: Icons.face_retouching_natural_rounded,
                  color: const Color(0xFF6A1B9A),
                  today: today,
                ),
              ],
            ),
    );
  }

  Widget _buildTrackerCard({
    required String keyName,
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required DateTime today,
    bool showIntervalPicker = false,
    Set<String> extraAutoDates = const {},
  }) {
    final allDates = <String>{...(_logs[keyName] ?? const <String>[]), ...extraAutoDates}.toList()
      ..sort((a, b) => b.compareTo(a));
    final yearDates = allDates.where((iso) => iso.startsWith('$_selectedYear-')).toList();
    DateTime? lastDt;
    if (allDates.isNotEmpty) lastDt = DateTime.tryParse(allDates.first);
    final daysAgo = lastDt != null ? today.difference(DateTime(lastDt.year, lastDt.month, lastDt.day)).inDays : null;
    final nextDue = (showIntervalPicker && lastDt != null) ? lastDt.add(Duration(days: _hygieneIntervalDays)) : null;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                backgroundColor: color.withValues(alpha: 0.12),
                child: Icon(icon, color: color, size: 20),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14.5, color: color)),
                    Text(subtitle, style: TextStyle(fontSize: 11.5, color: Colors.grey.shade600)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(color: color.withValues(alpha: 0.06), borderRadius: BorderRadius.circular(10)),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  lastDt == null
                      ? 'এখনো কোনো তারিখ যোগ করা হয়নি'
                      : 'সর্বশেষ: ${DateFormatter.formatShortDate(lastDt)} ($daysAgo দিন আগে)',
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                ),
                Text(
                  '$_selectedYear-এ: ${yearDates.length} বার',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: color),
                ),
              ],
            ),
          ),
          if (nextDue != null) ...[
            const SizedBox(height: 6),
            Text(
              'পরবর্তী রিমাইন্ডার অ্যালার্ম: ${DateFormatter.formatShortDate(nextDue)} (সকাল ৮টা ও রাত ৮টা)',
              style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: Colors.teal.shade800),
            ),
          ],
          if (showIntervalPicker) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                const Text('অ্যালার্ম বিরতি:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                const SizedBox(width: 8),
                ...[15, 20].map((d) {
                  final sel = _hygieneIntervalDays == d;
                  return Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      label: Text('$d দিন পর পর', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: sel ? Colors.white : Colors.black87)),
                      selected: sel,
                      selectedColor: color,
                      visualDensity: VisualDensity.compact,
                      onSelected: (_) async {
                        setState(() => _hygieneIntervalDays = d);
                        await _save();
                        if (lastDt != null) await _scheduleNextHygieneReminder(lastDt);
                      },
                    ),
                  );
                }),
              ],
            ),
          ],
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(backgroundColor: color, padding: const EdgeInsets.symmetric(vertical: 10)),
                  icon: const Icon(Icons.check_circle_outline, size: 17),
                  label: const Text('আজ সম্পন্ন হয়েছে ✓', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold)),
                  onPressed: () => _logDate(keyName),
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                icon: Icon(Icons.calendar_today, size: 15, color: color),
                label: Text('অন্য তারিখ', style: TextStyle(fontSize: 12, color: color, fontWeight: FontWeight.bold)),
                onPressed: () => _pickAndLogPastDate(keyName),
              ),
            ],
          ),
          if (yearDates.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: yearDates.map((iso) {
                final d = DateTime.tryParse(iso);
                return Chip(
                  visualDensity: VisualDensity.compact,
                  label: Text(d != null ? DateFormatter.formatShortDate(d) : iso, style: const TextStyle(fontSize: 11)),
                  deleteIcon: const Icon(Icons.close, size: 14),
                  onDeleted: () => _removeDate(keyName, iso),
                );
              }).toList(),
            ),
          ],
        ],
      ),
    );
  }
}
