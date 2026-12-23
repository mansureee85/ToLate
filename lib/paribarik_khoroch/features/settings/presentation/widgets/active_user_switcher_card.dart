import 'package:flutter/material.dart';
import '../../../../app/constants/app_constants.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../shared/controllers/finance_provider.dart';
import '../../../permissions/data/models/user_role_model.dart';
import 'admin_pin_dialog.dart';

class ActiveUserSwitcherCard extends StatelessWidget {
  final FinanceProvider finance;

  const ActiveUserSwitcherCard({super.key, required this.finance});

  @override
  Widget build(BuildContext context) {
    final activeUser = finance.settings.activeUser;
    final isSarmin = UserRoleModel.forUser(activeUser).isSarmin;

    if (isSarmin) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              CircleAvatar(
                backgroundColor: Colors.pink.shade50,
                child: const Icon(Icons.person, color: Colors.pink),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('পারিবারিক সদস্য (Family Member)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                    SizedBox(height: 2),
                    Text('পারিবারিক ব্যবহারকারী (Family Access)', style: TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.lock_outline, color: Colors.deepPurple, size: 20),
                tooltip: 'Switch to Admin (Requires PIN)',
                onPressed: () => AdminPinDialog.show(context, finance),
              ),
            ],
          ),
        ),
      );
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Active App User', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.textSecondary)),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(color: Colors.deepPurple.shade50, borderRadius: BorderRadius.circular(6)),
                  child: const Text('Super Admin', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.deepPurple)),
                ),
              ],
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              initialValue: activeUser,
              decoration: const InputDecoration(labelText: 'Logged In / Entering As'),
              items: const [
                DropdownMenuItem(value: AppConstants.userMansur, child: Text(AppConstants.userMansur)),
                DropdownMenuItem(value: AppConstants.userSarmin, child: Text(AppConstants.userSarmin)),
              ],
              onChanged: (val) {
                if (val != null) {
                  finance.updateSettings(finance.settings.copyWith(activeUser: val));
                }
              },
            ),
          ],
        ),
      ),
    );
  }
}

