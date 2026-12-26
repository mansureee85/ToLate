import 'package:flutter/material.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../models/location_zone_model.dart';
import '../../services/smart_location_service.dart';
import '../widgets/add_location_task_sheet.dart';
import '../widgets/zone_map_picker_sheet.dart';

class SmartLocationScreen extends StatefulWidget {
  const SmartLocationScreen({super.key});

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
        ZoneType.office => const Color(0xFF00796B),
        ZoneType.home => const Color(0xFF1565C0),
        ZoneType.mosque => const Color(0xFF2E7D32),
      };

  List<Color> _gradientOf(ZoneType t) => switch (t) {
        ZoneType.office => const [Color(0xFF00695C), Color(0xFF26A69A)],
        ZoneType.home => const [Color(0xFF0D47A1), Color(0xFF1E88E5)],
        ZoneType.mosque => const [Color(0xFF1B5E20), Color(0xFF43A047)],
      };

  IconData _iconOf(ZoneType t) => switch (t) {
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
      onSave: (title, qty, daily, dateIso, timeStr) async {
        if (editing == null) {
          await _service.addTask(
            zoneId: zone.id,
            title: title,
            quantity: qty,
            isDailyRepeat: daily,
            scheduledDateIso: dateIso,
            scheduledTime: timeStr,
          );
        } else {
          await _service.editTask(
            editing.id,
            title: title,
            isDailyRepeat: daily,
            quantity: qty,
            scheduledDateIso: dateIso,
            scheduledTime: timeStr,
          );
        }
      },
    );
  }

  String _formatScheduleBadge(LocationTaskModel t) {
    final parts = <String>[];
    if (t.scheduledTime != null && t.scheduledTime!.contains(':')) {
      final p = t.scheduledTime!.split(':');
      final h = int.tryParse(p[0]) ?? 0;
      final m = int.tryParse(p[1]) ?? 0;
      parts.add(TimeOfDay(hour: h, minute: m).format(context));
    }
    if (!t.isDailyRepeat && t.scheduledDateIso != null) {
      final d = DateTime.tryParse(t.scheduledDateIso!);
      if (d != null) parts.add(DateFormatter.formatShortDate(d));
    }
    if (t.isDailyRepeat) parts.add('প্রতিদিন');
    return parts.join(' • ');
  }

  Future<void> _addExtraMosque() async {
    final ctrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('নতুন মসজিদ যোগ করুন', style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.bold)),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          decoration: const InputDecoration(labelText: 'মসজিদের নাম', hintText: 'যেমন: অফিস জামে মসজিদ', border: OutlineInputBorder()),
        ),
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
    if (zones.isEmpty) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final activeZone = zones.firstWhere((z) => z.id == _selectedZoneId, orElse: () => zones.first);
    final zoneColor = _colorOf(activeZone.type);
    final allTasks = _service.tasksForZone(activeZone.id);
    final pending = allTasks.where((t) => !t.isCompleted).toList();
    final completed = allTasks.where((t) => t.isCompleted).toList();

    final needsPerm = _perms.isNotEmpty &&
        (!(_perms['fineLocation'] ?? false) ||
            !(_perms['backgroundLocation'] ?? false) ||
            !(_perms['dndAccess'] ?? false) ||
            !(_perms['batteryExempt'] ?? false));

    return Scaffold(
      backgroundColor: const Color(0xFFF3F6FA),
      appBar: AppBar(
        title: const Padding(
          padding: EdgeInsets.only(right: 44),
          child: Text('স্মার্ট লোকেশন রিমাইন্ডার', overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 16)),
        ),
      ),
      bottomNavigationBar: activeZone.type == ZoneType.mosque
          ? null
          : SafeArea(
              child: Container(
                padding: const EdgeInsets.fromLTRB(14, 8, 14, 10),
                decoration: BoxDecoration(color: Colors.white, border: Border(top: BorderSide(color: Colors.grey.shade200))),
                child: FilledButton.icon(
                  onPressed: () => _openAddTask(activeZone),
                  style: FilledButton.styleFrom(
                    backgroundColor: zoneColor,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  icon: const Icon(Icons.add_task_rounded),
                  label: Text('${activeZone.name}-এ নতুন কাজ যোগ করুন', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                ),
              ),
            ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 24),
        children: [
          if (needsPerm) _buildCompactPermissionGrid(),

          // Zone Selector Chips
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                ...zones.map((z) {
                  final sel = z.id == activeZone.id;
                  final c = _colorOf(z.type);
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      avatar: Icon(_iconOf(z.type), size: 17, color: sel ? Colors.white : c),
                      label: Text(z.name, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5, color: sel ? Colors.white : Colors.black87)),
                      selected: sel,
                      selectedColor: c,
                      backgroundColor: Colors.white,
                      side: BorderSide(color: sel ? c : Colors.grey.shade300),
                      onSelected: (_) => setState(() => _selectedZoneId = z.id),
                    ),
                  );
                }),
                ActionChip(
                  avatar: const Icon(Icons.add_location_alt_outlined, size: 17, color: Color(0xFF2E7D32)),
                  label: const Text('+ মসজিদ', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Color(0xFF2E7D32))),
                  backgroundColor: Colors.white,
                  side: BorderSide(color: const Color(0xFF2E7D32).withOpacity(0.4)),
                  onPressed: _addExtraMosque,
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Premium Gradient Zone Hero Card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: _gradientOf(activeZone.type), begin: Alignment.topLeft, end: Alignment.bottomRight),
              borderRadius: BorderRadius.circular(18),
              boxShadow: [BoxShadow(color: zoneColor.withOpacity(0.28), blurRadius: 10, offset: const Offset(0, 4))],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), borderRadius: BorderRadius.circular(12)),
                      child: Icon(_iconOf(activeZone.type), color: Colors.white, size: 24),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(activeZone.name, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16.5)),
                          const SizedBox(height: 2),
                          Text(
                            activeZone.hasLocation ? 'লোকেশন সেট করা আছে ✓' : 'ম্যাপে লোকেশন সেট করুন',
                            style: TextStyle(color: Colors.white.withOpacity(0.88), fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                    Switch(
                      value: activeZone.isEnabled,
                      activeThumbColor: Colors.white,
                      activeTrackColor: Colors.white38,
                      onChanged: (v) => _service.updateZone(activeZone.copyWith(isEnabled: v)),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    _heroPill(Icons.radar_rounded, 'রেডিয়াস: ${activeZone.radiusMeters.round()}m'),
                    _heroPill(Icons.timer_outlined, 'Dwell: ${activeZone.dwellSeconds >= 60 ? '${activeZone.dwellSeconds ~/ 60} মি.' : '${activeZone.dwellSeconds} সে.'}'),
                    if (activeZone.type != ZoneType.mosque)
                      _heroPill(Icons.alarm_rounded, 'প্রতি ${activeZone.alarmIntervalMinutes == 60 ? '১ ঘণ্টা' : '${activeZone.alarmIntervalMinutes} মি.'}'),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ZoneMapPickerScreen(zone: activeZone))),
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: zoneColor,
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        icon: const Icon(Icons.map_rounded, size: 18),
                        label: Text(
                          activeZone.hasLocation ? 'ম্যাপ, রেডিয়াস ও Dwell বদলান' : 'ম্যাপে লোকেশন ও সার্কেল সেট করুন',
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5),
                        ),
                      ),
                    ),
                    if (activeZone.type == ZoneType.mosque && activeZone.id != 'mosque_main') ...[
                      const SizedBox(width: 8),
                      IconButton.filled(
                        style: IconButton.styleFrom(backgroundColor: Colors.white24),
                        icon: const Icon(Icons.delete_outline, color: Colors.white),
                        onPressed: () async {
                          await _service.deleteZone(activeZone.id);
                          setState(() => _selectedZoneId = 'mosque_main');
                        },
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          if (activeZone.type == ZoneType.mosque)
            _buildMosquePanel(activeZone, zoneColor)
          else ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('বাকি কাজ (${pending.length}টি)', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14.5)),
                Text('ভয়েস বা নিচের বাটনে কাজ যোগ করুন', style: TextStyle(fontSize: 11, color: Colors.grey.shade600)),
              ],
            ),
            const SizedBox(height: 8),
            if (pending.isEmpty)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 26),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: Column(
                  children: [
                    Icon(Icons.task_alt_rounded, size: 42, color: zoneColor.withOpacity(0.45)),
                    const SizedBox(height: 8),
                    const Text('কোনো বাকি কাজ নেই!', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                    const SizedBox(height: 4),
                    Text(
                      'নিচের বাটনে ট্যাপ করে অথবা লাল মাইকে বলুন:\n"অফিসে গিয়ে ফাইল সাইন করতে হবে রিমাইন্ডার দাও"',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                    ),
                  ],
                ),
              )
            else
              ...pending.map((t) => _buildTaskTile(activeZone, t, zoneColor)),

            if (completed.isNotEmpty) ...[
              const SizedBox(height: 12),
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

  Widget _heroPill(IconData icon, String label) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
        decoration: BoxDecoration(color: Colors.white.withOpacity(0.18), borderRadius: BorderRadius.circular(20)),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 13, color: Colors.white),
            const SizedBox(width: 4),
            Text(label, style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600)),
          ],
        ),
      );

  Widget _buildMosquePanel(LocationZoneModel zone, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.volume_off_rounded, color: Color(0xFF2E7D32)),
              SizedBox(width: 8),
              Text('মসজিদ অটো-সাইলেন্ট মোড', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'মসজিদের ${zone.radiusMeters.round()} মিটার এরিয়ায় ${zone.dwellSeconds} সেকেন্ড অবস্থান করলে ফোন অটোমেটিক সাইলেন্ট হয়ে যাবে। নামাজ শেষে বের হলেই আবার নরমাল রিং চালু হবে।',
            style: TextStyle(fontSize: 12.5, color: Colors.grey.shade700, height: 1.4),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: FilledButton.tonalIcon(
                  onPressed: () async {
                    final ok = await _service.setSilentMode(true);
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(ok ? 'ফোন সাইলেন্ট করা হয়েছে (টেস্ট)' : 'DND পারমিশন দিন')),
                      );
                    }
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
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('রিংগার স্বাভাবিক করা হয়েছে')));
                    }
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
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(13),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(width: 4.5, color: t.isCompleted ? Colors.green : color),
              Checkbox(
                value: t.isCompleted,
                activeColor: Colors.green,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
                onChanged: (_) => _service.toggleTask(t.id),
              ),
              Expanded(
                child: InkWell(
                  onTap: () => _openAddTask(zone, editing: t),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          t.title,
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 13.5,
                            decoration: t.isCompleted ? TextDecoration.lineThrough : null,
                            color: t.isCompleted ? Colors.grey : Colors.black87,
                          ),
                        ),
                        if (t.isDailyRepeat || t.scheduledTime != null || t.scheduledDateIso != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 3),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.schedule_rounded, size: 12, color: color),
                                const SizedBox(width: 4),
                                Flexible(
                                  child: Text(
                                    _formatScheduleBadge(t),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(fontSize: 10.5, color: color, fontWeight: FontWeight.w600),
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
              if (!t.isCompleted)
                Center(
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    decoration: BoxDecoration(
                      color: color.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        InkWell(
                          onTap: t.quantity > 1 ? () => _service.updateTaskQuantity(t.id, -1) : null,
                          borderRadius: BorderRadius.circular(16),
                          child: Padding(
                            padding: const EdgeInsets.all(6),
                            child: Icon(Icons.remove, size: 15, color: t.quantity > 1 ? color : Colors.grey),
                          ),
                        ),
                        Text('${t.quantity}', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5, color: color)),
                        InkWell(
                          onTap: () => _service.updateTaskQuantity(t.id, 1),
                          borderRadius: BorderRadius.circular(16),
                          child: Padding(
                            padding: const EdgeInsets.all(6),
                            child: Icon(Icons.add, size: 15, color: color),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              IconButton(
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.delete_outline, size: 19, color: Colors.redAccent),
                onPressed: () => _service.deleteTask(t.id),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCompactPermissionGrid() {
    final items = [
      ('GPS লোকেশন', _perms['fineLocation'] == true, () async {
        await _service.requestLocationPermission();
        await Future.delayed(const Duration(seconds: 1));
        _refreshPerms();
      }),
      ('ব্যাকগ্রাউন্ড (All time)', _perms['backgroundLocation'] == true, () async {
        await _service.requestBackgroundLocation();
        await Future.delayed(const Duration(seconds: 1));
        _refreshPerms();
      }),
      ('মসজিদ সাইলেন্ট (DND)', _perms['dndAccess'] == true, _service.openDndSettings),
      ('ব্যাটারি Unrestricted', _perms['batteryExempt'] == true, _service.openBatterySettings),
    ];

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.amber.shade50,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.amber.shade300),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.shield_outlined, size: 16, color: Colors.deepOrange),
              SizedBox(width: 6),
              Text('সঠিক লোকেশন ও অটো-সাইলেন্ট সেটআপ', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
            ],
          ),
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
                  decoration: BoxDecoration(
                    color: ok ? Colors.green.shade50 : Colors.white,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: ok ? Colors.green.shade300 : Colors.amber.shade400),
                  ),
                  child: Row(
                    children: [
                      Icon(ok ? Icons.check_circle : Icons.error_outline, size: 15, color: ok ? Colors.green.shade700 : Colors.deepOrange),
                      const SizedBox(width: 5),
                      Expanded(
                        child: Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: ok ? Colors.green.shade800 : Colors.black87),
                        ),
                      ),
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
