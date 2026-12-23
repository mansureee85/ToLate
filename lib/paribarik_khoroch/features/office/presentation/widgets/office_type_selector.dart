import 'package:flutter/material.dart';
import '../../../../core/constants/brand_colors.dart';
import '../../../transport/presentation/screens/add_transport_screen.dart';
import '../../data/models/office_expense_type.dart';
import '../screens/office_farming_screen.dart';
import '../screens/office_meal_bazar_entry_screen.dart';

class OfficeTypeSelector extends StatelessWidget {
  final OfficeExpenseType? selectedType;
  final ValueChanged<OfficeExpenseType> onTypeSelected;

  const OfficeTypeSelector({
    super.key,
    this.selectedType,
    required this.onTypeSelected,
  });

  static Future<OfficeExpenseType?> showAsDialog(BuildContext context) {
    return showModalBottomSheet<OfficeExpenseType>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: BrandColors.primary.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(Icons.business, color: BrandColors.primary),
                  ),
                  const SizedBox(width: 12),
                  const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('অফিস খরচের ধরন (Office Type)', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                      Text('সঠিক খাত বেছে নিন', style: TextStyle(fontSize: 12, color: BrandColors.textSecondary)),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 14),
              ...OfficeExpenseType.values.map((type) => _optionCard(
                    title: type.displayName,
                    subtitle: type.subtitle,
                    icon: type == OfficeExpenseType.reimbursable
                        ? Icons.receipt_long
                        : (type == OfficeExpenseType.meal ? Icons.restaurant : Icons.coffee),
                    color: type == OfficeExpenseType.reimbursable
                        ? BrandColors.primary
                        : (type == OfficeExpenseType.meal ? Colors.orange.shade700 : Colors.brown),
                    onTap: () {
                      Navigator.pop(ctx, type);
                      if (type == OfficeExpenseType.meal) {
                        Navigator.push(context, MaterialPageRoute(builder: (_) => const OfficeMealBazarEntryScreen()));
                      }
                    },
                  )),
              _optionCard(
                title: 'Office Transport (অফিস যাতায়াত)',
                subtitle: 'ট্রেন, বাস, অটো বা অফিস ট্যুর ভাড়া',
                icon: Icons.directions_transit,
                color: Colors.teal.shade700,
                onTap: () {
                  Navigator.pop(ctx);
                  Navigator.push(context, MaterialPageRoute(builder: (_) => const AddTransportScreen()));
                },
              ),
              _optionCard(
                title: 'Office Farming (অফিস কৃষি / বাগান)',
                subtitle: 'আলু, পেঁয়াজ, বীজ, সার, মজুরি বা ফলন',
                icon: Icons.eco,
                color: Colors.green.shade700,
                onTap: () {
                  Navigator.pop(ctx);
                  Navigator.push(context, MaterialPageRoute(builder: (_) => const OfficeFarmingScreen()));
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  static Widget _optionCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: BrandColors.divider),
      ),
      child: ListTile(
        dense: true,
        leading: CircleAvatar(backgroundColor: color.withOpacity(0.12), child: Icon(icon, color: color, size: 19)),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5)),
        subtitle: Text(subtitle, style: const TextStyle(fontSize: 11, color: BrandColors.textSecondary)),
        trailing: const Icon(Icons.arrow_forward_ios, size: 13, color: Colors.grey),
        onTap: onTap,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Office Expense Type *',
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: BrandColors.textSecondary),
        ),
        const SizedBox(height: 6),
        InkWell(
          onTap: () async {
            final type = await showAsDialog(context);
            if (type != null) {
              onTypeSelected(type);
            }
          },
          borderRadius: BorderRadius.circular(10),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: BrandColors.divider),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  selectedType?.displayName ?? 'Select Office Expense Type',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: selectedType != null ? FontWeight.w600 : FontWeight.normal,
                    color: selectedType != null ? BrandColors.textPrimary : BrandColors.textTertiary,
                  ),
                ),
                const Icon(Icons.arrow_drop_down, color: Colors.grey),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

