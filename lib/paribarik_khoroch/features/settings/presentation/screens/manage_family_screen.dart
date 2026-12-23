import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../shared/controllers/finance_provider.dart';
import '../../../../shared/models/family_member_model.dart';

class ManageFamilyScreen extends StatelessWidget {
  const ManageFamilyScreen({super.key});

  void _showAddMemberDialog(BuildContext context) {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add Family Member'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(labelText: 'Member Name'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            onPressed: () async {
              final name = controller.text.trim();
              if (name.isNotEmpty) {
                final finance = context.read<FinanceProvider>();
                await finance.addFamilyMember(
                  FamilyMemberModel(id: const Uuid().v4(), name: name),
                );
                if (ctx.mounted) Navigator.pop(ctx);
              }
            },
            child: const Text('Add Member'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final finance = context.watch<FinanceProvider>();
    final members = finance.familyMembers;

    return Scaffold(
      appBar: AppBar(title: const Text('Family Members (Section 10)')),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddMemberDialog(context),
        child: const Icon(Icons.add),
      ),
      body: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: members.length,
        itemBuilder: (context, index) {
          final m = members[index];
          return Card(
            margin: const EdgeInsets.symmetric(vertical: 4),
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: AppColors.primary.withOpacity(0.1),
                child: const Icon(Icons.person, color: AppColors.primary),
              ),
              title: Text(m.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
              subtitle: Text(m.isDefault ? 'Default Family Member' : 'Custom Member', style: const TextStyle(fontSize: 11)),
              trailing: m.isDefault
                  ? const Chip(label: Text('Core', style: TextStyle(fontSize: 10)))
                  : null,
            ),
          );
        },
      ),
    );
  }
}

