import 'package:flutter/material.dart';
import '../../../../core/constants/brand_colors.dart';
import '../../domain/entities/audit_entry.dart';
import '../../data/repositories/admin_audit_repository.dart';
import '../../data/repositories/admin_config_repository.dart';
import '../widgets/admin_guard.dart';

class AdminAuditLogScreen extends StatefulWidget {
  const AdminAuditLogScreen({super.key});

  @override
  State<AdminAuditLogScreen> createState() => _AdminAuditLogScreenState();
}

class _AdminAuditLogScreenState extends State<AdminAuditLogScreen> {
  final _auditRepo = AdminAuditRepository();
  final _configRepo = AdminConfigRepository();
  String _selectedFilter = 'All';
  List<AuditEntry> _logs = [];
  bool _isLoading = true;

  final List<String> _filters = [
    'All',
    'branding',
    'theme',
    'content',
    'featureFlags',
    'adminManagement',
  ];

  @override
  void initState() {
    super.initState();
    _loadLogs();
  }

  Future<void> _loadLogs() async {
    setState(() => _isLoading = true);
    final list = await _auditRepo.fetchLogs(category: _selectedFilter);
    setState(() {
      _logs = list;
      _isLoading = false;
    });
  }

  void _showEntryDetails(AuditEntry entry) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Audit Entry: ${entry.action}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
            const SizedBox(height: 12),
            Text('Category: ${entry.category}'),
            Text('Field Changed: ${entry.fieldChanged}'),
            Text('Performed By: ${entry.performedByName} (${entry.performedByRole})'),
            Text('Date: ${entry.timestamp.toString().substring(0, 16)}'),
            const SizedBox(height: 16),
            if (entry.oldValue != null) ...[
              FilledButton.icon(
                onPressed: () async {
                  Navigator.pop(ctx);
                  await _rollbackEntry(entry);
                },
                icon: const Icon(Icons.undo),
                label: const Text('Rollback to Previous'),
                style: FilledButton.styleFrom(backgroundColor: BrandColors.primary),
              ),
              const SizedBox(height: 8),
            ],
            OutlinedButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Close'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _rollbackEntry(AuditEntry entry) async {
    final oldVal = entry.oldValue;
    if (oldVal == null) return;

    if (entry.category == 'branding' && oldVal is Map<String, dynamic>) {
      // rollback branding
      await _configRepo.saveBranding(oldVal as dynamic);
    } else if (entry.category == 'theme' && oldVal is Map<String, dynamic>) {
      await _configRepo.saveTheme(oldVal as dynamic);
    }

    // Log rollback action
    await _auditRepo.logAction(AuditEntry(
      id: 'audit_${DateTime.now().millisecondsSinceEpoch}',
      action: 'rollback',
      category: entry.category,
      fieldChanged: 'Rollback ${entry.fieldChanged}',
      oldValue: entry.newValue,
      newValue: entry.oldValue,
      performedBy: 'admin_mansur',
      performedByName: 'Mansur Rahman',
      performedByRole: 'superAdmin',
      timestamp: DateTime.now(),
    ));

    _loadLogs();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Configuration rolled back successfully!')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return AdminGuard(
      requireSuperAdmin: true,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Audit Log & History'),
          backgroundColor: BrandColors.primary,
          foregroundColor: Colors.white,
        ),
        body: Column(
          children: [
            // Filter chips
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Row(
                children: _filters.map((f) {
                  final isSelected = _selectedFilter == f;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(f),
                      selected: isSelected,
                      selectedColor: BrandColors.primary,
                      labelStyle: TextStyle(color: isSelected ? Colors.white : Colors.black87),
                      onSelected: (_) {
                        setState(() => _selectedFilter = f);
                        _loadLogs();
                      },
                    ),
                  );
                }).toList(),
              ),
            ),
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : _logs.isEmpty
                      ? const Center(child: Text('No audit entries found.'))
                      : ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: _logs.length,
                          itemBuilder: (ctx, i) {
                            final log = _logs[i];
                            return Card(
                              margin: const EdgeInsets.only(bottom: 10),
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                                side: const BorderSide(color: BrandColors.divider),
                              ),
                              child: ListTile(
                                leading: CircleAvatar(
                                  backgroundColor: BrandColors.primary.withOpacity(0.12),
                                  child: const Icon(Icons.history, color: BrandColors.primary, size: 20),
                                ),
                                title: Text(
                                  log.action,
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                                ),
                                subtitle: Text(
                                  '${log.fieldChanged}\nBy ${log.performedByName} • ${log.timestamp.toString().substring(0, 16)}',
                                  style: const TextStyle(fontSize: 12),
                                ),
                                isThreeLine: true,
                                trailing: const Icon(Icons.chevron_right, size: 18),
                                onTap: () => _showEntryDetails(log),
                              ),
                            );
                          },
                        ),
            ),
          ],
        ),
      ),
    );
  }
}

