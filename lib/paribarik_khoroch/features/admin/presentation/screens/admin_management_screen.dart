import 'package:flutter/material.dart';
import '../../../../core/constants/brand_colors.dart';
import '../../domain/entities/admin_role.dart';
import '../../domain/entities/audit_entry.dart';
import '../../data/repositories/admin_config_repository.dart';
import '../../data/repositories/admin_audit_repository.dart';
import '../widgets/admin_guard.dart';

class AdminManagementScreen extends StatefulWidget {
  const AdminManagementScreen({super.key});

  @override
  State<AdminManagementScreen> createState() => _AdminManagementScreenState();
}

class _AdminManagementScreenState extends State<AdminManagementScreen> {
  final _repo = AdminConfigRepository();
  final _auditRepo = AdminAuditRepository();
  List<AdminUser> _admins = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadAdmins();
  }

  Future<void> _loadAdmins() async {
    setState(() => _isLoading = true);
    final list = await _repo.getAdmins();
    setState(() {
      _admins = list;
      _isLoading = false;
    });
  }

  void _showAddAdminSheet() {
    final emailController = TextEditingController();
    final nameController = TextEditingController();
    var selectedRole = AdminRoleType.admin;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('Add New Admin', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
              const SizedBox(height: 16),
              TextField(
                controller: nameController,
                decoration: const InputDecoration(labelText: 'Display Name (e.g. Sarmin Khatun)'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: emailController,
                decoration: const InputDecoration(labelText: 'Email Address'),
              ),
              const SizedBox(height: 16),
              const Text('Role Permission', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
              RadioListTile<AdminRoleType>(
                title: const Text('Admin (Branding, Theme, Content)'),
                value: AdminRoleType.admin,
                groupValue: selectedRole,
                onChanged: (val) => setSheetState(() => selectedRole = val!),
              ),
              RadioListTile<AdminRoleType>(
                title: const Text('Super Admin (Full Control)'),
                value: AdminRoleType.superAdmin,
                groupValue: selectedRole,
                onChanged: (val) => setSheetState(() => selectedRole = val!),
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () async {
                  final email = emailController.text.trim();
                  final name = nameController.text.trim();
                  if (email.isEmpty || name.isEmpty) return;

                  final newAdmin = AdminUser(
                    userId: 'admin_${DateTime.now().millisecondsSinceEpoch}',
                    email: email,
                    displayName: name,
                    role: selectedRole,
                    addedAt: DateTime.now(),
                    addedBy: 'Mansur Rahman',
                    isActive: true,
                  );

                  await _repo.addAdmin(newAdmin);
                  await _auditRepo.logAction(AuditEntry(
                    id: 'audit_${DateTime.now().millisecondsSinceEpoch}',
                    action: 'addAdmin',
                    category: 'adminManagement',
                    fieldChanged: 'Admin Users',
                    oldValue: null,
                    newValue: newAdmin.toMap(),
                    performedBy: 'admin_mansur',
                    performedByName: 'Mansur Rahman',
                    performedByRole: 'superAdmin',
                    timestamp: DateTime.now(),
                  ));

                  if (ctx.mounted) {
                    Navigator.pop(ctx);
                  }
                  _loadAdmins();
                },
                style: FilledButton.styleFrom(backgroundColor: BrandColors.primary),
                child: const Text('Add Admin'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _removeAdmin(AdminUser admin) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Remove ${admin.displayName}?'),
        content: const Text('Are you sure you want to remove this admin?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: BrandColors.danger),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      await _repo.removeAdmin(admin.userId);
      await _auditRepo.logAction(AuditEntry(
        id: 'audit_${DateTime.now().millisecondsSinceEpoch}',
        action: 'removeAdmin',
        category: 'adminManagement',
        fieldChanged: 'Admin Users',
        oldValue: admin.toMap(),
        newValue: null,
        performedBy: 'admin_mansur',
        performedByName: 'Mansur Rahman',
        performedByRole: 'superAdmin',
        timestamp: DateTime.now(),
      ));
      _loadAdmins();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString().replaceAll('Exception: ', ''))),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AdminGuard(
      requireSuperAdmin: true,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Admin Management'),
          backgroundColor: BrandColors.primary,
          foregroundColor: Colors.white,
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: _showAddAdminSheet,
          backgroundColor: BrandColors.primary,
          icon: const Icon(Icons.person_add, color: Colors.white),
          label: const Text('Add Admin', style: TextStyle(color: Colors.white)),
        ),
        body: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: _admins.length,
                itemBuilder: (ctx, i) {
                  final a = _admins[i];
                  return Card(
                    margin: const EdgeInsets.only(bottom: 10),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: const BorderSide(color: BrandColors.divider),
                    ),
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: a.isSuperAdmin ? BrandColors.primary : BrandColors.accent,
                        child: Icon(a.isSuperAdmin ? Icons.star : Icons.person, color: Colors.white),
                      ),
                      title: Text(a.displayName, style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Text('${a.email}\nRole: ${a.isSuperAdmin ? "Super Admin" : "Admin"}'),
                      isThreeLine: true,
                      trailing: IconButton(
                        icon: const Icon(Icons.delete_outline, color: BrandColors.danger),
                        onPressed: () => _removeAdmin(a),
                      ),
                    ),
                  );
                },
              ),
      ),
    );
  }
}

