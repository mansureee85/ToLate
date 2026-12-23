import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../core/services/cloud_sync_service.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../shared/controllers/finance_provider.dart';
import '../widgets/backup/data_backup_card.dart';
import '../widgets/backup/fresh_start_reset_card.dart';
import '../widgets/backup/multi_phone_sync_card.dart';
import '../widgets/backup/restore_data_card.dart';

class BackupRestoreScreen extends StatefulWidget {
  const BackupRestoreScreen({super.key});

  @override
  State<BackupRestoreScreen> createState() => _BackupRestoreScreenState();
}

class _BackupRestoreScreenState extends State<BackupRestoreScreen> {
  final _restoreJsonController = TextEditingController();
  final _familyCodeController = TextEditingController(text: CloudSyncService.instance.familyCode);
  bool _isBackingUp = false;

  @override
  void dispose() {
    _restoreJsonController.dispose();
    _familyCodeController.dispose();
    super.dispose();
  }

  String _formatBackupTime(String? iso) {
    if (iso == null || iso.isEmpty) return 'কোনো ব্যাকআপ নেওয়া হয়নি (No backup yet)';
    try {
      final dt = DateTime.parse(iso);
      return DateFormatter.formatDateTime(dt);
    } catch (_) {
      return iso;
    }
  }

  void _handleManualExport() async {
    setState(() => _isBackingUp = true);
    final finance = context.read<FinanceProvider>();
    final jsonStr = await finance.exportBackupJson();
    setState(() => _isBackingUp = false);

    if (mounted) {
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Backup JSON Exported'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Your complete financial data snapshot (accounts, cards, loans, transactions, routes) has been backed up:'),
              const SizedBox(height: 12),
              Container(
                height: 140,
                padding: const EdgeInsets.all(8),
                color: Colors.grey.shade100,
                child: SingleChildScrollView(
                  child: Text(jsonStr, style: const TextStyle(fontSize: 10, fontFamily: 'monospace')),
                ),
              ),
            ],
          ),
          actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close'))],
        ),
      );
    }
  }

  void _handleRestore() async {
    final text = _restoreJsonController.text.trim();
    if (text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please paste backup JSON content first!')));
      return;
    }

    final confirmed = await ConfirmDialog.show(
      context: context,
      title: 'Warning: Overwrite Data?',
      message: 'Restoring from backup will replace all current financial ledger entries. This action cannot be undone. Are you sure?',
      confirmLabel: 'Restore and Overwrite',
      isDestructive: true,
    );

    if (confirmed && mounted) {
      try {
        final finance = context.read<FinanceProvider>();
        await finance.restoreFromJson(text);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('System restored successfully from backup!')));
          _restoreJsonController.clear();
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed to parse and restore backup: $e')));
        }
      }
    }
  }

  void _handleClearAll() async {
    final confirmed = await ConfirmDialog.show(
      context: context,
      title: 'Warning: Reset All Data? / সব মুছে নতুন শুরু?',
      message: 'This will permanently remove all transactions, loans, debts, and receivables, and reset balances to ৳0. Are you sure you want a fresh start?',
      confirmLabel: 'Yes, Reset All',
      isDestructive: true,
    );

    if (confirmed && mounted) {
      final finance = context.read<FinanceProvider>();
      await finance.clearAllData();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('All data cleared successfully! You have a completely clean slate.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final finance = context.watch<FinanceProvider>();
    final lastBackup = finance.settings.lastBackupDate;

    return Scaffold(
      appBar: AppBar(title: const Text('Backup & Cloud Sync')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            MultiPhoneSyncCard(controller: _familyCodeController),
            const SizedBox(height: 16),
            DataBackupCard(
              formattedBackupTime: _formatBackupTime(lastBackup),
              isBackingUp: _isBackingUp,
              onBackup: _handleManualExport,
            ),
            const SizedBox(height: 20),
            RestoreDataCard(controller: _restoreJsonController, onRestore: _handleRestore),
            const SizedBox(height: 20),
            FreshStartResetCard(onReset: _handleClearAll),
          ],
        ),
      ),
    );
  }
}
