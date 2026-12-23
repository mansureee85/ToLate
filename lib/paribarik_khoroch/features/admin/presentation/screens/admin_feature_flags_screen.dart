import 'package:flutter/material.dart';
import '../../../../core/config/app_config_notifier.dart';
import '../../../../core/constants/brand_colors.dart';
import '../../domain/entities/app_config.dart';
import '../../domain/entities/audit_entry.dart';
import '../../data/repositories/admin_config_repository.dart';
import '../../data/repositories/admin_audit_repository.dart';
import '../widgets/admin_guard.dart';
import '../widgets/save_changes_bar.dart';

class AdminFeatureFlagsScreen extends StatefulWidget {
  const AdminFeatureFlagsScreen({super.key});

  @override
  State<AdminFeatureFlagsScreen> createState() => _AdminFeatureFlagsScreenState();
}

class _AdminFeatureFlagsScreenState extends State<AdminFeatureFlagsScreen> {
  final _repo = AdminConfigRepository();
  final _auditRepo = AdminAuditRepository();

  late FeatureFlags _flags;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _flags = AppConfigNotifier.instance.value.featureFlags;
  }

  Future<void> _saveChanges() async {
    setState(() => _isSaving = true);
    final oldFlags = AppConfigNotifier.instance.value.featureFlags;
    final newFlags = _flags.copyWith(version: oldFlags.version + 1);

    await _repo.saveFeatureFlags(newFlags);

    final audit = AuditEntry(
      id: 'audit_${DateTime.now().millisecondsSinceEpoch}',
      action: 'updateFeatureFlag',
      category: 'featureFlags',
      fieldChanged: 'Feature Flags Toggles',
      oldValue: oldFlags.toMap(),
      newValue: newFlags.toMap(),
      performedBy: 'admin_mansur',
      performedByName: 'Mansur Rahman',
      performedByRole: 'superAdmin',
      timestamp: DateTime.now(),
    );
    await _auditRepo.logAction(audit);

    setState(() => _isSaving = false);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Feature flags updated!')),
      );
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AdminGuard(
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Feature Flags'),
          backgroundColor: BrandColors.primary,
          foregroundColor: Colors.white,
        ),
        body: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  _buildToggle('AI Receipt Reading', 'Camera OCR receipt auto-detection', _flags.aiReceiptReading, (v) => setState(() => _flags = _flags.copyWith(aiReceiptReading: v))),
                  _buildToggle('Smart Voice Entry', 'Natural speech expense parser', _flags.voiceEntry, (v) => setState(() => _flags = _flags.copyWith(voiceEntry: v))),
                  _buildToggle('Charts & Graphs', 'Monthly visual financial breakdowns', _flags.charts, (v) => setState(() => _flags = _flags.copyWith(charts: v))),
                  _buildToggle('PDF Export', 'Export monthly reports in PDF format', _flags.pdfExport, (v) => setState(() => _flags = _flags.copyWith(pdfExport: v))),
                  _buildToggle('Excel Export', 'Export monthly spreadsheet .xlsx format', _flags.excelExport, (v) => setState(() => _flags = _flags.copyWith(excelExport: v))),
                  _buildToggle('Notification Alerts', 'Loan and bill due reminders', _flags.notifications, (v) => setState(() => _flags = _flags.copyWith(notifications: v))),
                  _buildToggle('Office Module', 'Office expense & reimbursement tracking', _flags.officeModule, (v) => setState(() => _flags = _flags.copyWith(officeModule: v))),
                  _buildToggle('Credit Card Module', 'BRAC & Meghna credit card accounts', _flags.creditCardModule, (v) => setState(() => _flags = _flags.copyWith(creditCardModule: v))),
                  _buildToggle('Loan & Debts Module', 'Institutional loans & personal debts', _flags.loanModule, (v) => setState(() => _flags = _flags.copyWith(loanModule: v))),
                  _buildToggle('Meal Module', 'Family daily lunch / dinner records', _flags.mealModule, (v) => setState(() => _flags = _flags.copyWith(mealModule: v))),
                  _buildToggle('Transport Module', 'Daily travel & fuel log', _flags.transportModule, (v) => setState(() => _flags = _flags.copyWith(transportModule: v))),
                  _buildToggle('Cloud Backup & Restore', 'Multi-phone cloud syncing and snapshots', _flags.backupRestore, (v) => setState(() => _flags = _flags.copyWith(backupRestore: v))),
                ],
              ),
            ),
            SaveChangesBar(
              onSave: _saveChanges,
              isSaving: _isSaving,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildToggle(String title, String subtitle, bool value, ValueChanged<bool> onChanged) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: const BorderSide(color: BrandColors.divider),
      ),
      child: SwitchListTile(
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
        subtitle: Text(subtitle, style: const TextStyle(fontSize: 11, color: BrandColors.textSecondary)),
        value: value,
        activeThumbColor: BrandColors.primary,
        onChanged: onChanged,
      ),
    );
  }
}

