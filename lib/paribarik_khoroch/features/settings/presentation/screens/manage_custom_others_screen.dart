import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../shared/controllers/finance_provider.dart';

class ManageCustomOthersScreen extends StatelessWidget {
  const ManageCustomOthersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final finance = context.watch<FinanceProvider>();
    final settings = finance.settings;

    return Scaffold(
      appBar: AppBar(title: const Text('Saved Custom "Other" Values')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.primary.withOpacity(0.06),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Text(
              'Section 15 Rule: Whenever you choose "Other" anywhere in the app and type a custom value, it automatically saves here for instant reuse in future dropdowns.',
              style: TextStyle(fontSize: 12),
            ),
          ),
          const SizedBox(height: 16),
          _buildSection('Custom Categories', settings.customCategories),
          _buildSection('Custom Items', settings.customItems),
          _buildSection('Custom Units', settings.customUnits),
          _buildSection('Custom Payment Sources', settings.customPaymentSources),
          _buildSection('Custom Payment Methods', settings.customPaymentMethods),
          _buildSection('Custom Income Sources', settings.customIncomeSources),
        ],
      ),
    );
  }

  Widget _buildSection(String title, List<String> items) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.primary)),
        const SizedBox(height: 6),
        if (items.isEmpty)
          const Padding(
            padding: EdgeInsets.only(bottom: 12),
            child: Text('No custom values saved yet.', style: TextStyle(fontSize: 12, color: Colors.grey)),
          )
        else
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Wrap(
              spacing: 8,
              runSpacing: 4,
              children: items.map((i) => Chip(label: Text(i, style: const TextStyle(fontSize: 12)))).toList(),
            ),
          ),
      ],
    );
  }
}

