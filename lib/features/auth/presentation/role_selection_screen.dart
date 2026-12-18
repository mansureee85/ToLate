import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../app/app_colors.dart';
import '../../../app/app_text_styles.dart';
import '../../../app/route_names.dart';
import '../../../core/constants/property_enums.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/services/settings_preferences_service.dart';
import '../../../core/widgets/app_button.dart';
import '../../../data/repositories/auth_repository.dart';

class RoleSelectionScreen extends StatefulWidget {
  const RoleSelectionScreen({super.key});

  @override
  State<RoleSelectionScreen> createState() => _RoleSelectionScreenState();
}

class _RoleSelectionScreenState extends State<RoleSelectionScreen> {
  final Set<UserRole> _selectedRoles = {UserRole.tenant};
  bool _isMessBoarder = false;

  final List<Map<String, dynamic>> _roleOptions = [
    {
      'role': UserRole.tenant,
      'titleBn': 'ভাড়াটিয়া',
      'titleEn': 'Tenant / Renter',
      'descBn': 'আমি বাসা, ফ্ল্যাট, রুম কিংবা সাবলেট ভাড়া নিতে চাই।',
      'descEn': 'I want to rent a house, flat, mess seat, room, or sublet.',
      'icon': Icons.home_rounded,
    },
    {
      'role': UserRole.owner,
      'titleBn': 'বাড়ির মালিক / ল্যান্ডলর্ড',
      'titleEn': 'Landlord / Property Owner',
      'descBn': 'আমার নিজস্ব ফ্ল্যাট, বাড়ি বা বাণিজ্যিক স্পেস ভাড়া দিতে চাই।',
      'descEn': 'I want to rent out my own flat, house, mess, or commercial space.',
      'icon': Icons.domain_rounded,
    },
    {
      'role': UserRole.buyer,
      'titleBn': 'প্রপার্টি ক্রেতা',
      'titleEn': 'Property Buyer',
      'descBn': 'আমি জমি, ফ্ল্যাট বা বাণিজ্যিক প্রপার্টি কিনতে চাই।',
      'descEn': 'I want to buy land, flats, or commercial property.',
      'icon': Icons.shopping_bag_outlined,
    },
    {
      'role': UserRole.seller,
      'titleBn': 'প্রপার্টি বিক্রেতা',
      'titleEn': 'Property Seller',
      'descBn': 'আমি আমার জমি বা ফ্ল্যাট বিক্রির জন্য বিজ্ঞাপন দিতে চাই।',
      'descEn': 'I want to advertise my land or flat for sale.',
      'icon': Icons.sell_outlined,
    },
    {
      'role': UserRole.agent,
      'titleBn': 'অনুমোদিত এজেন্ট',
      'titleEn': 'Authorized Agent',
      'descBn': 'আমি পেশাদারভাবে মালিকদের পক্ষে প্রপার্টি পরিচালনা করি।',
      'descEn': 'I professionally manage properties on behalf of owners.',
      'icon': Icons.badge_outlined,
    },
  ];

  Future<void> _handleContinue() async {
    final authRepo = context.read<AuthRepository>();
    await authRepo.updateProfile(roles: _selectedRoles.toList());
    try {
      if (mounted) {
        await context.read<SettingsPreferencesService>().setMessMode(_isMessBoarder);
      }
    } catch (_) {}
    if (mounted) {
      context.go(RouteNames.home);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEn = context.isEnglish;
    final screenWidth = MediaQuery.of(context).size.width;
    final isWide = screenWidth > 600;

    return Scaffold(
      backgroundColor: isWide ? const Color(0xFFF3F4F6) : Colors.white,
      appBar: AppBar(
        title: Text(context.tr('আপনার পরিচয় নির্বাচন করুন', 'Select Your Role')),
        elevation: 0,
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 540),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(isWide ? 16 : 0),
                border: isWide ? Border.all(color: AppColors.border, width: 1.2) : null,
                boxShadow: isWide
                    ? [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.05),
                          blurRadius: 20,
                          offset: const Offset(0, 6),
                        ),
                      ]
                    : null,
              ),
              margin: EdgeInsets.all(isWide ? 24.0 : 0.0),
              child: Column(
                children: [
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.all(20),
                      children: [
                        Text(
                          context.tr('আপনি ToLate কীভাবে ব্যবহার করতে চান?', 'How will you use ToLate?'),
                          style: AppTextStyles.headingMedium,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          context.tr(
                            'একাধিক ভূমিকা নির্বাচন করতে পারেন। পরবর্তীতে সেটিংস থেকে পরিবর্তন করা যাবে।',
                            'You can select multiple roles and change them anytime in Settings.',
                          ),
                          style: AppTextStyles.bodyMedium,
                        ),
                        const SizedBox(height: 20),
                        ..._roleOptions.map((opt) {
                          final role = opt['role'] as UserRole;
                          final isSelected = _selectedRoles.contains(role);

                          return InkWell(
                            onTap: () {
                              setState(() {
                                if (isSelected) {
                                  if (_selectedRoles.length > 1) {
                                    _selectedRoles.remove(role);
                                  }
                                } else {
                                  _selectedRoles.add(role);
                                }
                              });
                            },
                            borderRadius: BorderRadius.circular(12),
                            child: Container(
                              margin: const EdgeInsets.only(bottom: 12),
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? AppColors.primaryLight.withOpacity(0.4)
                                    : AppColors.surface,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: isSelected ? AppColors.primary : AppColors.border,
                                  width: isSelected ? 1.8 : 1.0,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(10),
                                    decoration: BoxDecoration(
                                      color: isSelected
                                          ? AppColors.primary
                                          : AppColors.surfaceVariant,
                                      shape: BoxShape.circle,
                                    ),
                                    child: Icon(
                                      opt['icon'] as IconData,
                                      color: isSelected
                                          ? Colors.white
                                          : AppColors.textSecondary,
                                      size: 24,
                                    ),
                                  ),
                                  const SizedBox(width: 14),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          (isEn ? opt['titleEn'] : opt['titleBn']) as String,
                                          style: TextStyle(
                                            fontSize: 15,
                                            fontWeight: FontWeight.bold,
                                            color: isSelected
                                                ? AppColors.primary
                                                : AppColors.textPrimary,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          (isEn ? opt['descEn'] : opt['descBn']) as String,
                                          style: AppTextStyles.bodySmall.copyWith(
                                            color: AppColors.textSecondary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Checkbox(
                                    value: isSelected,
                                    activeColor: AppColors.primary,
                                    onChanged: (val) {
                                      setState(() {
                                        if (val == true) {
                                          _selectedRoles.add(role);
                                        } else if (_selectedRoles.length > 1) {
                                          _selectedRoles.remove(role);
                                        }
                                      });
                                    },
                                  ),
                                ],
                              ),
                            ),
                          );
                        }),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: _isMessBoarder
                                ? AppColors.primaryLight.withValues(alpha: 0.45)
                                : AppColors.surfaceVariant,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: _isMessBoarder ? AppColors.primary : AppColors.border,
                            ),
                          ),
                          child: SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            activeColor: AppColors.primary,
                            value: _isMessBoarder,
                            onChanged: (v) => setState(() => _isMessBoarder = v),
                            title: Text(
                              context.tr(
                                'আমি মেস / হোস্টেলে থাকি (বর্ডার / স্টুডেন্ট)',
                                'I live in a Mess / Hostel (Student / Boarder)',
                              ),
                              style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
                            ),
                            subtitle: Text(
                              _isMessBoarder
                                  ? context.tr(
                                      'নিচের বার-এ "মিল হিসাব" (মেস মিল ম্যানেজার) দেখাবে।',
                                      'Bottom bar will show "Mess Meal" manager.',
                                    )
                                  : context.tr(
                                      'সাধারণ ফ্যামিলি হলে নিচের বার-এ "খরচ হিসাব" (পারিবারিক খরচ) দেখাবে।',
                                      'Family users will see "Expenses" (Family Finance) in the bottom bar.',
                                    ),
                              style: AppTextStyles.bodySmall,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(20.0),
                    child: SizedBox(
                      width: double.infinity,
                      child: AppButton(
                        label: context.tr('প্রবেশ করুন', 'Complete Setup'),
                        onPressed: _handleContinue,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

