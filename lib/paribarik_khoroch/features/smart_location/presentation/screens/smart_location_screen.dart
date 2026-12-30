import 'package:flutter/material.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../ai/smart_entry/screens/voice_entry_sheet.dart';
import '../../models/location_zone_model.dart';
import '../../services/smart_location_service.dart';
import '../widgets/add_location_task_sheet.dart';
import '../widgets/task_action_sheets.dart';
import '../widgets/zone_map_picker_sheet.dart';
import 'briefing_and_eod_screens.dart';
import 'equipment_inspection_screen.dart';
import 'personal_grooming_screen.dart';
import 'smart_backup_screen.dart';

class SmartLocationScreen extends StatefulWidget {
  final bool embeddedInNav;
  const SmartLocationScreen({super.key, this.embeddedInNav = false});

  @override
  State<SmartLocationScreen> createState() => _SmartLocationScreenState();
}

class _SmartLocationScreenState extends State<SmartLocationScreen> with WidgetsBindingObserver {
  final _service = SmartLocationService.instance;
  Map<String, bool> _perms = const {};
  String _selectedZoneId = 'office_main';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _service.addListener(_onChanged);
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    await _service.init();
    await _refreshPerms();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refreshPerms();
      _service.reloadFromDisk();
      _service.refreshActiveZones();
    }
  }

  Future<void> _refreshPerms() async {
    final p = await _service.getPermissionStatus();
    if (mounted) setState(() => _perms = p);
  }

  void _onChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _service.removeListener(_onChanged);
    super.dispose();
  }

  Color _colorOf(ZoneType t) => switch (t) {
        ZoneType.quick => const Color(0xFFD84315),
        ZoneType.office => const Color(0xFF00796B),
        ZoneType.home => const Color(0xFF1565C0),
        ZoneType.mosque => const Color(0xFF2E7D32),
      };

  IconData _iconOf(ZoneType t) => switch (t) {
        ZoneType.quick => Icons.alarm_on_rounded,
        ZoneType.office => Icons.business_center_rounded,
        ZoneType.home => Icons.home_rounded,
        ZoneType.mosque => Icons.mosque_rounded,
      };

  void _openAddTask(LocationZoneModel zone, {LocationTaskModel? editing}) {
    AddLocationTaskSheet.show(
      context,
      zone: zone,
      zoneColor: _colorOf(zone.type),
      editing: editing,
      onSave: ({
        required String zoneId,
        required String title,
        required int qty,
        required TaskPriority priority,
        int? customIntervalMinutes,
        required TaskRepeatType repeatType,
        int? repeatDayOfMonth,
        String? scheduledDateIso,
        String? scheduledTime,
        List<String> scheduledTimes = const [],
        String? timeWindowStart,
        String? timeWindowEnd,
      }) async {
        if (editing == null) {
          await _service.addTask(
            zoneId: zoneId,
            title: title,
            quantity: qty,
            priority: priority,
            customIntervalMinutes: customIntervalMinutes,
            repeatType: repeatType,
            repeatDayOfMonth: repeatDayOfMonth,
            scheduledDateIso: scheduledDateIso,
            scheduledTime: scheduledTime,
            scheduledTimes: scheduledTimes,
            timeWindowStart: timeWindowStart,
            timeWindowEnd: timeWindowEnd,
          );
        } else {
          await _service.editTask(
            editing.id,
            title: title,
            quantity: qty,
            priority: priority,
            customIntervalMinutes: customIntervalMinutes,
            repeatType: repeatType,
            repeatDayOfMonth: repeatDayOfMonth,
            scheduledDateIso: scheduledDateIso,
            scheduledTime: scheduledTime,
            scheduledTimes: scheduledTimes,
            timeWindowStart: timeWindowStart,
            timeWindowEnd: timeWindowEnd,
          );
        }
      },
    );
  }

  void _openBackupPage() {
    Navigator.push(context, MaterialPageRoute(builder: (_) => const SmartBackupScreen()));
  }

  String _formatScheduleBadge(LocationTaskModel t) {
    String fmt(String hhmm) {
      final p = hhmm.split(':');
      final h = int.tryParse(p[0]) ?? 0;
      final m = int.tryParse(p[1]) ?? 0;
      return TimeOfDay(hour: h, minute: m).format(context);
    }

    final parts = <String>[];
    if (t.hasTimeWindow) {
      parts.add('${fmt(t.timeWindowStart!)} - ${fmt(t.timeWindowEnd!)}');
    } else if (t.allClockTimes.isNotEmpty) {
      parts.add(t.allClockTimes.map(fmt).join(', '));
    }
    if (t.customIntervalMinutes != null && t.customIntervalMinutes! > 0) {
      final m = t.customIntervalMinutes!;
      parts.add(m >= 60 && m % 60 == 0 ? '${m ~/ 60} ঘণ্টা পর পর' : '$m মি. পর পর');
    }
    if (t.repeatType == TaskRepeatType.yearly) {
      parts.add('বাৎসরিক');
    } else if (t.repeatType == TaskRepeatType.monthly && t.repeatDayOfMonth != null) {
      parts.add('প্রতি মাসের ${t.repeatDayOfMonth} তারিখ');
    } else if (t.repeatType == TaskRepeatType.weekly) {
      parts.add('সাপ্তাহিক');
    } else if (t.repeatType == TaskRepeatType.daily) {
      parts.add('প্রতিদিন');
    }
    if (t.scheduledDateIso != null) {
      final d = DateTime.tryParse(t.scheduledDateIso!);
      if (d != null) parts.add(DateFormatter.formatShortDate(d));
    }
    return parts.join(' • ');
  }

  Future<void> _addExtraMosque() async {
    final ctrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('নতুন মসজিদ যোগ করুন', style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.bold)),
        content: TextField(controller: ctrl, autofocus: true, decoration: const InputDecoration(labelText: 'মসজিদের নাম', hintText: 'যেমন: অফিস জামে মসজিদ', border: OutlineInputBorder())),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('বাতিল')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('যোগ করুন')),
        ],
      ),
    );
    if (ok == true && ctrl.text.trim().isNotEmpty) {
      final created = await _service.addZone(name: ctrl.text.trim(), type: ZoneType.mosque);
      setState(() => _selectedZoneId = created.id);
      if (mounted) {
        await Navigator.push(context, MaterialPageRoute(builder: (_) => ZoneMapPickerScreen(zone: created)));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final zones = _service.zones;
    if (zones.isEmpty) return const Scaffold(body: Center(child: CircularProgressIndicator()));

    final activeZone = zones.firstWhere((z) => z.id == _selectedZoneId, orElse: () => zones.first);
    final zoneColor = _colorOf(activeZone.type);
    final allTasks = _service.tasksForZone(activeZone.id);
    final pending = allTasks.where((t) => !t.isCompleted && !t.isHandedOver).toList()
      ..sort((a, b) => a.priority.index.compareTo(b.priority.index));
    final handedOver = allTasks.where((t) => t.isHandedOver && !t.isCompleted).toList();
    final completed = allTasks.where((t) => t.isCompleted).toList();

    final needsPerm = _perms.isNotEmpty &&
        (!(_perms['fineLocation'] ?? false) ||
            !(_perms['backgroundLocation'] ?? false) ||
            !(_perms['dndAccess'] ?? false) ||
            !(_perms['batteryExempt'] ?? false));

    return Scaffold(
      backgroundColor: const Color(0xFFF3F6FA),
      appBar: AppBar(
        automaticallyImplyLeading: !widget.embeddedInNav,
        title: const Text('স্মার্ট রিমাইন্ডার', overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 16.5)),
        actions: [
          IconButton(
            tooltip: 'ভয়েসে রিমাইন্ডার বা খরচ বলুন',
            icon: const Icon(Icons.mic_rounded),
            onPressed: () => showModalBottomSheet(
              context: context,
              isScrollControlled: true,
              backgroundColor: Colors.transparent,
              builder: (_) => const VoiceEntrySheet(),
            ),
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert_rounded),
            tooltip: 'অন্যান্য টুলস',
            onSelected: (v) {
              switch (v) {
                case 'briefing':
                  Navigator.push(context, MaterialPageRoute(builder: (_) => const BriefingAndEodScreen(initialEveningTab: false)));
                case 'eod':
                  Navigator.push(context, MaterialPageRoute(builder: (_) => const BriefingAndEodScreen(initialEveningTab: true)));
                case 'equipment':
                  Navigator.push(context, MaterialPageRoute(builder: (_) => const EquipmentInspectionScreen()));
                case 'grooming':
                  Navigator.push(context, MaterialPageRoute(builder: (_) => const PersonalGroomingScreen()));
                case 'backup':
                  _openBackupPage();
                case 'add_mosque':
                  _addExtraMosque();
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'grooming', child: ListTile(dense: true, leading: Icon(Icons.clean_hands_rounded, color: Color(0xFF00796B)), title: Text('পরিচ্ছন্নতা ও গ্রুমিং (১৫ দিন)'))),
              PopupMenuItem(value: 'briefing', child: ListTile(dense: true, leading: Icon(Icons.wb_sunny_outlined, color: Color(0xFF0284C7)), title: Text('সকালের ব্রিফিং'))),
              PopupMenuItem(value: 'eod', child: ListTile(dense: true, leading: Icon(Icons.nights_stay_outlined, color: Color(0xFF4F46E5)), title: Text('দিনের শেষ রিপোর্ট'))),
              PopupMenuItem(value: 'equipment', child: ListTile(dense: true, leading: Icon(Icons.build_circle_outlined, color: Color(0xFF00796B)), title: Text('Equipment Inspection'))),
              PopupMenuItem(value: 'backup', child: ListTile(dense: true, leading: Icon(Icons.cloud_done_outlined, color: Colors.deepOrange), title: Text('স্মার্ট ব্যাকআপ ও ড্রাইভ'))),
              PopupMenuDivider(),
              PopupMenuItem(value: 'add_mosque', child: ListTile(dense: true, leading: Icon(Icons.add_location_alt_outlined, color: Color(0xFF2E7D32)), title: Text('+ নতুন মসজিদ যোগ করুন'))),
            ],
          ),
        ],
      ),
      bottomNavigationBar: activeZone.type == ZoneType.mosque
          ? null
          : SafeArea(
              child: Container(
                padding: const EdgeInsets.fromLTRB(14, 8, 14, 10),
                decoration: BoxDecoration(color: Colors.white, border: Border(top: BorderSide(color: Colors.grey.shade200))),
                child: FilledButton.icon(
                  onPressed: () => _openAddTask(activeZone),
                  style: FilledButton.styleFrom(backgroundColor: zoneColor, padding: const EdgeInsets.symmetric(vertical: 13), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                  icon: Icon(activeZone.type == ZoneType.quick ? Icons.alarm_add_rounded : Icons.add_task_rounded),
                  label: Text(
                    activeZone.type == ZoneType.quick ? 'নতুন কুইক অ্যালার্ম সেট করুন' : '${activeZone.name}-এ নতুন কাজ যোগ করুন',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                  ),
                ),
              ),
            ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 24),
        children: [
          if (needsPerm) _buildCompactPermissionGrid(),

          // Clean Horizontal Zone Tabs (Quick Alarm • Office • Home • Mosque)
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: zones.map((z) {
                final sel = z.id == activeZone.id;
                final c = _colorOf(z.type);
                final count = _service.pendingTasksForZone(z.id).length;
                final label = count > 0 && z.type != ZoneType.mosque ? '${z.name} ($count)' : z.name;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    avatar: Icon(_iconOf(z.type), size: 17, color: sel ? Colors.white : c),
                    label: Text(label, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5, color: sel ? Colors.white : Colors.black87)),
                    selected: sel,
                    selectedColor: c,
                    backgroundColor: Colors.white,
                    side: BorderSide(color: sel ? c : Colors.grey.shade300),
                    onSelected: (_) => setState(() => _selectedZoneId = z.id),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 10),

          // Slim 1-Line Status & Map Bar (replaces the cluttered giant Hero Card!)
          if (activeZone.type == ZoneType.quick)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.deepOrange.shade50,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.deepOrange.shade200),
              ),
              child: const Row(
                children: [
                  Icon(Icons.shopping_bag_outlined, color: Color(0xFFD84315), size: 20),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'বাইরে গেলে কেনাকাটা বা জরুরি কাজের টাইমার অ্যালার্ম — সম্পন্ন না হওয়া পর্যন্ত ভাইব্রেশনসহ বাজবে।',
                      style: TextStyle(fontSize: 12, color: Color(0xFFBF360C), fontWeight: FontWeight.w500),
                    ),
                  ),
                ],
              ),
            )
          else
            Container(
              padding: const EdgeInsets.fromLTRB(14, 10, 10, 10),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: zoneColor.withValues(alpha: 0.28)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 16,
                        backgroundColor: zoneColor.withValues(alpha: 0.12),
                        child: Icon(_iconOf(activeZone.type), color: zoneColor, size: 18),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          activeZone.name,
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                        ),
                      ),
                      Switch.adaptive(
                        value: activeZone.isEnabled,
                        activeTrackColor: zoneColor,
                        onChanged: (v) => _service.updateZone(activeZone.copyWith(isEnabled: v)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Icon(
                            activeZone.hasLocation ? Icons.gps_fixed_rounded : Icons.gps_off_rounded,
                            size: 15,
                            color: activeZone.hasLocation ? zoneColor : Colors.orange,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            activeZone.hasLocation
                                ? 'রেডিয়াস: ${activeZone.radiusMeters.round()}m${_service.activeZoneIds.contains(activeZone.id) ? ' • ভেতরে আছেন ✓' : ''}'
                                : 'লোকেশন সেট করা হয়নি',
                            style: TextStyle(fontSize: 12, color: Colors.grey.shade700, fontWeight: FontWeight.w500),
                          ),
                        ],
                      ),
                      FilledButton.tonalIcon(
                        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ZoneMapPickerScreen(zone: activeZone))),
                        icon: Icon(Icons.map_outlined, size: 15, color: zoneColor),
                        label: Text(
                          activeZone.hasLocation ? 'ম্যাপ বদলান' : 'ম্যাপ সেট করুন',
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: zoneColor),
                        ),
                        style: FilledButton.styleFrom(
                          backgroundColor: zoneColor.withValues(alpha: 0.1),
                          visualDensity: VisualDensity.compact,
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          const SizedBox(height: 12),

          if (activeZone.type == ZoneType.mosque)
            _buildMosquePanel(activeZone)
          else ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('বাকি কাজ (${pending.length}টি)', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14.5)),
                Text('জরুরি ১৫মি • সাধারণ ১ঘণ্টা', style: TextStyle(fontSize: 11, color: Colors.grey.shade600)),
              ],
            ),
            const SizedBox(height: 8),
            if (pending.isEmpty)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 24),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.grey.shade200)),
                child: Column(
                  children: [
                    Icon(Icons.task_alt_rounded, size: 40, color: zoneColor.withOpacity(0.45)),
                    const SizedBox(height: 6),
                    const Text('কোনো বাকি কাজ নেই!', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                    const SizedBox(height: 4),
                    Text('নিচের বাটন চাপুন অথবা লাল মাইকে বলুন:\n"আগামীকাল অফিসে গিয়ে ব্যাটারি ভোল্টেজ চেক করতে হবে"', textAlign: TextAlign.center, style: TextStyle(color: Colors.grey.shade600, fontSize: 11.5)),
                  ],
                ),
              )
            else
              ...pending.map((t) => _buildTaskTile(activeZone, t, zoneColor)),

            if (handedOver.isNotEmpty) ...[
              const SizedBox(height: 10),
              ExpansionTile(
                tilePadding: EdgeInsets.zero,
                title: Text('হস্তান্তরকৃত কাজ (${handedOver.length}টি)', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5, color: Colors.teal)),
                children: handedOver
                    .map((t) => Card(
                          margin: const EdgeInsets.only(bottom: 6),
                          child: ListTile(
                            dense: true,
                            leading: const Icon(Icons.swap_horiz_rounded, color: Colors.teal),
                            title: Text(t.title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                            subtitle: Text('হস্তান্তর: ${t.handoverTo}${t.handoverNote?.isNotEmpty == true ? ' • ${t.handoverNote}' : ''}', style: const TextStyle(fontSize: 11)),
                            trailing: TextButton(onPressed: () => _service.reclaimHandover(t.id), child: const Text('ফিরিয়ে নিন', style: TextStyle(fontSize: 11))),
                          ),
                        ))
                    .toList(),
              ),
            ],

            if (completed.isNotEmpty) ...[
              const SizedBox(height: 8),
              ExpansionTile(
                tilePadding: EdgeInsets.zero,
                title: Text('সম্পন্ন কাজ (${completed.length}টি)', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5, color: Colors.green)),
                children: completed.map((t) => _buildTaskTile(activeZone, t, Colors.green)).toList(),
              ),
            ],
          ],
        ],
      ),
    );
  }

  Widget _buildMosquePanel(LocationZoneModel zone) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.grey.shade200)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(children: [Icon(Icons.volume_off_rounded, color: Color(0xFF2E7D32)), SizedBox(width: 8), Text('মসজিদ অটো-সাইলেন্ট মোড', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15))]),
          const SizedBox(height: 6),
          Text('মসজিদের ${zone.radiusMeters.round()} মিটার এরিয়ায় ${zone.dwellSeconds} সেকেন্ড অবস্থান করলে ফোন অটোমেটিক সাইলেন্ট হয়ে যাবে। বের হলেই আবার নরমাল রিং চালু হবে।', style: TextStyle(fontSize: 12.5, color: Colors.grey.shade700, height: 1.4)),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: FilledButton.tonalIcon(
                  onPressed: () async {
                    final ok = await _service.setSilentMode(true);
                    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(ok ? 'ফোন সাইলেন্ট করা হয়েছে (টেস্ট)' : 'DND পারমিশন দিন')));
                  },
                  icon: const Icon(Icons.notifications_off_outlined, size: 17),
                  label: const Text('সাইলেন্ট টেস্ট', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () async {
                    await _service.setSilentMode(false);
                    if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('রিংগার স্বাভাবিক করা হয়েছে')));
                  },
                  icon: const Icon(Icons.notifications_active_outlined, size: 17),
                  label: const Text('নরমাল টেস্ট', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTaskTile(LocationZoneModel zone, LocationTaskModel t, Color color) {
    final priColor = t.priority == TaskPriority.urgent || t.isEscalated
        ? Colors.red.shade700
        : (t.priority == TaskPriority.important ? Colors.orange.shade800 : color);
    final priLabel = t.isEscalated
        ? 'সতর্কতা!'
        : (t.priority == TaskPriority.urgent ? 'জরুরি' : (t.priority == TaskPriority.important ? 'গুরুত্বপূর্ণ' : ''));
    final scheduleText = _formatScheduleBadge(t);

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: t.isEscalated ? Colors.red.shade300 : Colors.grey.shade200)),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(13),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(width: 4.5, color: t.isCompleted ? Colors.green : priColor),
              Checkbox(value: t.isCompleted, activeColor: Colors.green, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)), onChanged: (_) => _service.toggleTask(t.id)),
              Expanded(
                child: InkWell(
                  onTap: () => _openAddTask(zone, editing: t),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 9),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                t.title,
                                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5, decoration: t.isCompleted ? TextDecoration.lineThrough : null, color: t.isCompleted ? Colors.grey : Colors.black87),
                              ),
                            ),
                            if (priLabel.isNotEmpty && !t.isCompleted)
                              Container(
                                margin: const EdgeInsets.only(left: 4),
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                                decoration: BoxDecoration(color: priColor.withOpacity(0.12), borderRadius: BorderRadius.circular(8)),
                                child: Text(priLabel, style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.bold, color: priColor)),
                              ),
                          ],
                        ),
                        if (scheduleText.isNotEmpty || t.isSnoozedActive)
                          Padding(
                            padding: const EdgeInsets.only(top: 3),
                            child: Text(
                              t.isSnoozedActive ? '⏸️ স্নুজ করা আছে${scheduleText.isNotEmpty ? ' • $scheduleText' : ''}' : '🕒 $scheduleText',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontSize: 10.5, color: t.isSnoozedActive ? Colors.deepOrange : color, fontWeight: FontWeight.w600),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
              if (!t.isCompleted) ...[
                IconButton(
                  tooltip: 'স্নুজ করুন',
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.snooze_rounded, size: 18, color: Colors.deepOrange),
                  onPressed: () => TaskActionSheets.showSnoozeSheet(context, t),
                ),
                if (zone.type == ZoneType.office)
                  IconButton(
                    tooltip: 'সহকর্মীকে হস্তান্তর',
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(Icons.swap_horiz_rounded, size: 19, color: Colors.teal),
                    onPressed: () => TaskActionSheets.showHandoverDialog(context, t),
                  ),
                Center(
                  child: Container(
                    margin: const EdgeInsets.only(right: 2),
                    decoration: BoxDecoration(color: color.withOpacity(0.08), borderRadius: BorderRadius.circular(18)),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        InkWell(onTap: t.quantity > 1 ? () => _service.updateTaskQuantity(t.id, -1) : null, child: Padding(padding: const EdgeInsets.all(5), child: Icon(Icons.remove, size: 14, color: t.quantity > 1 ? color : Colors.grey))),
                        Text('${t.quantity}', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: color)),
                        InkWell(onTap: () => _service.updateTaskQuantity(t.id, 1), child: Padding(padding: const EdgeInsets.all(5), child: Icon(Icons.add, size: 14, color: color))),
                      ],
                    ),
                  ),
                ),
              ],
              IconButton(visualDensity: VisualDensity.compact, icon: const Icon(Icons.delete_outline, size: 18, color: Colors.redAccent), onPressed: () => _service.deleteTask(t.id)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCompactPermissionGrid() {
    final items = [
      ('GPS লোকেশন', _perms['fineLocation'] == true, () async { await _service.requestLocationPermission(); await Future.delayed(const Duration(seconds: 1)); _refreshPerms(); }),
      ('ব্যাকগ্রাউন্ড (All time)', _perms['backgroundLocation'] == true, () async { await _service.requestBackgroundLocation(); await Future.delayed(const Duration(seconds: 1)); _refreshPerms(); }),
      ('মসজিদ সাইলেন্ট (DND)', _perms['dndAccess'] == true, _service.openDndSettings),
      ('ব্যাটারি Unrestricted', _perms['batteryExempt'] == true, _service.openBatterySettings),
    ];

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(color: Colors.amber.shade50, borderRadius: BorderRadius.circular(14), border: Border.all(color: Colors.amber.shade300)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(children: [Icon(Icons.shield_outlined, size: 16, color: Colors.deepOrange), SizedBox(width: 6), Text('সঠিক লোকেশন ও অটো-সাইলেন্ট সেটআপ', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12))]),
          const SizedBox(height: 8),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 6,
            crossAxisSpacing: 6,
            childAspectRatio: 3.4,
            children: items.map((item) {
              final (label, ok, onTap) = item;
              return InkWell(
                onTap: ok ? null : onTap,
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  decoration: BoxDecoration(color: ok ? Colors.green.shade50 : Colors.white, borderRadius: BorderRadius.circular(10), border: Border.all(color: ok ? Colors.green.shade300 : Colors.amber.shade400)),
                  child: Row(
                    children: [
                      Icon(ok ? Icons.check_circle : Icons.error_outline, size: 15, color: ok ? Colors.green.shade700 : Colors.deepOrange),
                      const SizedBox(width: 5),
                      Expanded(child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: ok ? Colors.green.shade800 : Colors.black87))),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}
