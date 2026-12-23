import 'package:flutter/material.dart';
import '../../../../core/config/app_config_notifier.dart';
import '../../../../core/constants/brand_colors.dart';
import '../../domain/entities/audit_entry.dart';
import '../../data/repositories/admin_config_repository.dart';
import '../../data/repositories/admin_audit_repository.dart';
import '../widgets/admin_guard.dart';
import '../widgets/save_changes_bar.dart';

class AdminContentScreen extends StatefulWidget {
  const AdminContentScreen({super.key});

  @override
  State<AdminContentScreen> createState() => _AdminContentScreenState();
}

class _AdminContentScreenState extends State<AdminContentScreen> {
  final _repo = AdminConfigRepository();
  final _auditRepo = AdminAuditRepository();

  late TextEditingController _aboutController;
  late TextEditingController _developerNameController;
  late TextEditingController _contactEmailController;
  late TextEditingController _emptyExpensesController;
  late TextEditingController _emptyIncomeController;
  late TextEditingController _errorNetworkController;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final content = AppConfigNotifier.instance.value.content;
    _aboutController = TextEditingController(text: content.aboutDescription);
    _developerNameController = TextEditingController(text: content.developerName);
    _contactEmailController = TextEditingController(text: content.contactEmail);
    _emptyExpensesController = TextEditingController(text: content.emptyStateExpenses);
    _emptyIncomeController = TextEditingController(text: content.emptyStateIncome);
    _errorNetworkController = TextEditingController(text: content.errorNetwork);
  }

  @override
  void dispose() {
    _aboutController.dispose();
    _developerNameController.dispose();
    _contactEmailController.dispose();
    _emptyExpensesController.dispose();
    _emptyIncomeController.dispose();
    _errorNetworkController.dispose();
    super.dispose();
  }

  Future<void> _saveChanges() async {
    setState(() => _isSaving = true);
    final oldContent = AppConfigNotifier.instance.value.content;
    final newContent = oldContent.copyWith(
      aboutDescription: _aboutController.text.trim(),
      developerName: _developerNameController.text.trim(),
      contactEmail: _contactEmailController.text.trim(),
      emptyStateExpenses: _emptyExpensesController.text.trim(),
      emptyStateIncome: _emptyIncomeController.text.trim(),
      errorNetwork: _errorNetworkController.text.trim(),
      version: oldContent.version + 1,
    );

    await _repo.saveContent(newContent);

    final audit = AuditEntry(
      id: 'audit_${DateTime.now().millisecondsSinceEpoch}',
      action: 'updateContent',
      category: 'content',
      fieldChanged: 'App Content & Texts',
      oldValue: oldContent.toMap(),
      newValue: newContent.toMap(),
      performedBy: 'admin_mansur',
      performedByName: 'Mansur Rahman',
      performedByRole: 'superAdmin',
      timestamp: DateTime.now(),
    );
    await _auditRepo.logAction(audit);

    setState(() => _isSaving = false);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Content texts updated successfully!')),
      );
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AdminGuard(
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Content & Texts'),
          backgroundColor: BrandColors.primary,
          foregroundColor: Colors.white,
        ),
        body: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  TextFormField(
                    controller: _aboutController,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'About Description',
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _developerNameController,
                    decoration: const InputDecoration(
                      labelText: 'Developer Name',
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _contactEmailController,
                    decoration: const InputDecoration(
                      labelText: 'Contact Email',
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _emptyExpensesController,
                    decoration: const InputDecoration(
                      labelText: 'Empty Expenses Message',
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _emptyIncomeController,
                    decoration: const InputDecoration(
                      labelText: 'Empty Income Message',
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _errorNetworkController,
                    decoration: const InputDecoration(
                      labelText: 'Network Error Message',
                    ),
                  ),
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
}

