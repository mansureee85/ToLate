import 'package:flutter/material.dart';
import '../../models/location_zone_model.dart';
import '../../services/smart_location_service.dart';

class TaskActionSheets {
  /// Smart Snooze Bottom Sheet: 10m, 30m, 1h, or Custom Clock Time
  static Future<void> showSnoozeSheet(BuildContext context, LocationTaskModel task) {
    return showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('স্নুজ করুন: ${task.title}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _snoozeChip(ctx, task, '১০ মিনিট', const Duration(minutes: 10)),
                  _snoozeChip(ctx, task, '৩০ মিনিট', const Duration(minutes: 30)),
                  _snoozeChip(ctx, task, '১ ঘণ্টা', const Duration(hours: 1)),
                  _snoozeChip(ctx, task, '২ ঘণ্টা', const Duration(hours: 2)),
                  ActionChip(
                    avatar: const Icon(Icons.schedule, size: 17, color: Colors.indigo),
                    label: const Text('নির্দিষ্ট সময় (ঘড়ি)', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.indigo)),
                    onPressed: () async {
                      final picked = await showTimePicker(context: ctx, initialTime: TimeOfDay.now());
                      if (picked == null) return;
                      final now = DateTime.now();
                      var dt = DateTime(now.year, now.month, now.day, picked.hour, picked.minute);
                      if (dt.isBefore(now)) dt = dt.add(const Duration(days: 1));
                      await SmartLocationService.instance.snoozeTask(task.id, dt);
                      if (ctx.mounted) {
                        Navigator.pop(ctx);
                        ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content: Text('${picked.format(ctx)} পর্যন্ত স্নুজ করা হয়েছে।')));
                      }
                    },
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  static Widget _snoozeChip(BuildContext ctx, LocationTaskModel task, String label, Duration d) {
    return ActionChip(
      avatar: const Icon(Icons.snooze_rounded, size: 17, color: Colors.deepOrange),
      label: Text(label, style: const TextStyle(fontWeight: FontWeight.bold)),
      onPressed: () async {
        await SmartLocationService.instance.snoozeTask(task.id, DateTime.now().add(d));
        if (ctx.mounted) {
          Navigator.pop(ctx);
          ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content: Text('$label-এর জন্য স্নুজ করা হয়েছে।')));
        }
      },
    );
  }

  /// Work Handover Dialog: assign pending office task to a colleague with note & timestamp
  static Future<void> showHandoverDialog(BuildContext context, LocationTaskModel task) {
    final nameCtrl = TextEditingController(text: task.handoverTo ?? '');
    final noteCtrl = TextEditingController(text: task.handoverNote ?? '');
    const quickColleagues = ['পরাগ', 'সোহেল', 'রাকিব', 'কামরুল', 'মামুন'];

    return showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('সহকর্মীকে কাজ হস্তান্তর (Handover)', style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.bold)),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('কাজ: ${task.title}', style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: Colors.teal)),
              const SizedBox(height: 10),
              TextField(
                controller: nameCtrl,
                autofocus: true,
                decoration: const InputDecoration(labelText: 'সহকর্মীর নাম', hintText: 'নাম লিখুন বা নিচ থেকে বাছুন', border: OutlineInputBorder(), isDense: true),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                children: quickColleagues
                    .map((n) => ActionChip(
                          label: Text(n, style: const TextStyle(fontSize: 11)),
                          visualDensity: VisualDensity.compact,
                          onPressed: () => nameCtrl.text = n,
                        ))
                    .toList(),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: noteCtrl,
                maxLines: 2,
                decoration: const InputDecoration(labelText: 'মন্তব্য (ঐচ্ছিক)', hintText: 'যেমন: ফাইল টেবিলে রাখা আছে', border: OutlineInputBorder(), isDense: true),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('বাতিল')),
          FilledButton.icon(
            onPressed: () async {
              if (nameCtrl.text.trim().isEmpty) return;
              await SmartLocationService.instance.handoverTask(
                task.id,
                colleagueName: nameCtrl.text,
                note: noteCtrl.text,
              );
              if (ctx.mounted) {
                Navigator.pop(ctx);
                ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content: Text('${nameCtrl.text.trim()}-এর কাছে কাজটি হস্তান্তর করা হয়েছে।')));
              }
            },
            icon: const Icon(Icons.swap_horiz_rounded, size: 18),
            label: const Text('হস্তান্তর করুন'),
          ),
        ],
      ),
    );
  }
}
