import 'dart:convert';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../services/smart_location_service.dart';

/// Dedicated Smart Backup & Restore Screen supporting BOTH Firebase Cloud & Google Drive / File export.
class SmartBackupScreen extends StatefulWidget {
  const SmartBackupScreen({super.key});

  @override
  State<SmartBackupScreen> createState() => _SmartBackupScreenState();
}

class _SmartBackupScreenState extends State<SmartBackupScreen> {
  final _service = SmartLocationService.instance;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _service.addListener(_refresh);
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _service.removeListener(_refresh);
    super.dispose();
  }

  void _toast(String msg, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: isError ? Colors.red.shade700 : const Color(0xFF00796B)),
    );
  }

  Future<void> _firebaseBackup() async {
    setState(() => _busy = true);
    final ok = await _service.backupToCloud();
    setState(() => _busy = false);
    _toast(ok ? 'Firebase ক্লাউডে ব্যাকআপ সম্পন্ন হয়েছে ✓' : 'ব্যাকআপ ব্যর্থ—ইন্টারনেট চেক করুন।', isError: !ok);
  }

  Future<void> _firebaseRestore() async {
    setState(() => _busy = true);
    final ok = await _service.restoreFromCloud();
    setState(() => _busy = false);
    _toast(ok ? 'Firebase ক্লাউড থেকে রিস্টোর সম্পন্ন হয়েছে ✓' : 'কোনো ক্লাউড ব্যাকআপ পাওয়া যায়নি।', isError: !ok);
  }

  Future<void> _driveSaveBackup() async {
    setState(() => _busy = true);
    try {
      final jsonStr = _service.exportBackupJson();
      final bytes = utf8.encode(jsonStr);
      final dateTag = DateFormatter.formatShortDate(DateTime.now()).replaceAll(' ', '_');
      final saved = await FilePicker.saveFile(
        dialogTitle: 'Google Drive বা ফোনে ব্যাকআপ সেভ করুন',
        fileName: 'Paribarik_Smart_Backup_$dateTag.json',
        type: FileType.custom,
        allowedExtensions: ['json'],
        bytes: bytes,
      );
      if (saved != null) {
        await _service.markBackupTimestamp();
        _toast('ব্যাকআপ ফাইল সফলভাবে সেভ হয়েছে ✓');
      }
    } catch (e) {
      _toast('সেভ করতে সমস্যা হয়েছে: $e', isError: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _driveRestoreBackup() async {
    setState(() => _busy = true);
    try {
      final res = await FilePicker.pickFiles(
        dialogTitle: 'Google Drive বা ফোন থেকে ব্যাকআপ ফাইল বেছে নিন',
        type: FileType.custom,
        allowedExtensions: ['json'],
      );
      if (res.isEmpty) return;
      final file = res.first;
      final raw = file.path != null ? await File(file.path!).readAsString() : '';
      final ok = raw.isNotEmpty && await _service.importBackupJson(raw);
      _toast(ok ? 'Google Drive / ফাইল থেকে সব ডেটা রিস্টোর হয়েছে ✓' : 'সঠিক ব্যাকআপ ফাইল নয়।', isError: !ok);
    } catch (e) {
      _toast('রিস্টোর ব্যর্থ হয়েছে: $e', isError: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final lastDt = _service.lastBackupIso != null ? DateTime.tryParse(_service.lastBackupIso!) : null;
    final lastStr = lastDt != null
        ? '${DateFormatter.formatShortDate(lastDt)} • ${TimeOfDay.fromDateTime(lastDt).format(context)}'
        : 'এখনো ব্যাকআপ নেওয়া হয়নি';

    return Scaffold(
      backgroundColor: const Color(0xFFF3F6FA),
      appBar: AppBar(
        title: const Padding(
          padding: EdgeInsets.only(right: 44),
          child: Text('Smart Backup & Restore', style: TextStyle(fontSize: 15.5)),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          // Summary Header Card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [Color(0xFF1A237E), Color(0xFF3949AB)], begin: Alignment.topLeft, end: Alignment.bottomRight),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.shield_rounded, color: Colors.white, size: 24),
                    SizedBox(width: 8),
                    Text('আপনার সব ডেটা নিরাপদ রাখুন', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15.5)),
                  ],
                ),
                const SizedBox(height: 6),
                Text('সর্বশেষ ব্যাকআপ: $lastStr', style: const TextStyle(color: Colors.white70, fontSize: 12)),
                const SizedBox(height: 12),
                Row(
                  children: [
                    _summaryPill('${_service.zones.length}টি জোন'),
                    const SizedBox(width: 8),
                    _summaryPill('${_service.tasks.length}টি কাজ'),
                    const SizedBox(width: 8),
                    _summaryPill('${_service.equipments.length}টি Equipment'),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // 1. Firebase Cloud Backup Card
          _backupCard(
            icon: Icons.cloud_done_rounded,
            color: const Color(0xFFE65100),
            title: 'Firebase ক্লাউড ব্যাকআপ (অটো-সিঙ্ক)',
            subtitle: 'আপনার পার্সোনাল ফায়ারবেস ক্লাউডে সব লোকেশন, রেডিয়াস, চেকলিস্ট, Equipment ও Handover ডেটা অটোমেটিক নিরাপদ থাকে।',
            primaryLabel: 'ফায়ারবেসে ব্যাকআপ',
            secondaryLabel: 'ফায়ারবেস থেকে রিস্টোর',
            onPrimary: _busy ? null : _firebaseBackup,
            onSecondary: _busy ? null : _firebaseRestore,
          ),
          const SizedBox(height: 12),

          // 2. Google Drive / File Backup Card
          _backupCard(
            icon: Icons.add_to_drive_rounded,
            color: const Color(0xFF1565C0),
            title: 'Google Drive / ফাইল ব্যাকআপ',
            subtitle: 'সরাসরি আপনার Google Drive বা ফোনের স্টোরেজে `.json` ব্যাকআপ ফাইল সেভ করুন এবং যেকোনো সময় Drive থেকে ১ ক্লিকে রিস্টোর করুন।',
            primaryLabel: 'Google Drive-এ সেভ',
            secondaryLabel: 'Drive থেকে রিস্টোর',
            onPrimary: _busy ? null : _driveSaveBackup,
            onSecondary: _busy ? null : _driveRestoreBackup,
          ),

          if (_busy) ...[
            const SizedBox(height: 18),
            const Center(child: CircularProgressIndicator()),
          ],
        ],
      ),
    );
  }

  Widget _summaryPill(String text) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(color: Colors.white.withOpacity(0.18), borderRadius: BorderRadius.circular(20)),
        child: Text(text, style: const TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.bold)),
      );

  Widget _backupCard({
    required IconData icon,
    required Color color,
    required String title,
    required String subtitle,
    required String primaryLabel,
    required String secondaryLabel,
    required VoidCallback? onPrimary,
    required VoidCallback? onSecondary,
  }) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.28)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(backgroundColor: color.withOpacity(0.12), child: Icon(icon, color: color, size: 22)),
              const SizedBox(width: 10),
              Expanded(child: Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14.5))),
            ],
          ),
          const SizedBox(height: 8),
          Text(subtitle, style: TextStyle(fontSize: 12, color: Colors.grey.shade700, height: 1.4)),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: onPrimary,
                  style: FilledButton.styleFrom(backgroundColor: color, padding: const EdgeInsets.symmetric(vertical: 11)),
                  icon: const Icon(Icons.upload_rounded, size: 17),
                  label: FittedBox(fit: BoxFit.scaleDown, child: Text(primaryLabel, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onSecondary,
                  style: OutlinedButton.styleFrom(foregroundColor: color, side: BorderSide(color: color), padding: const EdgeInsets.symmetric(vertical: 11)),
                  icon: const Icon(Icons.download_rounded, size: 17),
                  label: FittedBox(fit: BoxFit.scaleDown, child: Text(secondaryLabel, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
