import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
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
  String _messGender = 'boys'; // 'boys' = ছেলেদের মেস/হোস্টেল, 'girls' = মেয়েদের মেস/ছাত্রীনিবাস

  final List<Map<String, dynamic>> _roleOptions = [
    {
      'role': UserRole.tenant,
      'titleBn': 'ভাড়াটিয়া (ফ্যামিলি / বাসা)',
      'titleEn': 'Tenant / Family Renter',
      'descBn': 'আমি বাসা বা ফ্ল্যাট ভাড়া নিতে চাই এবং পারিবারিক খরচ হিসাব রাখতে চাই।',
      'descEn': 'I want to rent a house or flat and track family expenses.',
      'icon': Icons.home_rounded,
    },
    {
      'role': UserRole.messBoarder,
      'titleBn': 'মেস / হোস্টেল বর্ডার (স্টুডেন্ট)',
      'titleEn': 'Mess / Hostel Boarder (Student)',
      'descBn': 'আমি মেস বা হোস্টেলে থাকি এবং প্রতিদিনের মিল ও বাজারের হিসাব রাখতে চাই।',
      'descEn': 'I stay in a mess/hostel and want to manage daily meals & bazar.',
      'icon': Icons.restaurant_menu_rounded,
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
    final isMess = _selectedRoles.contains(UserRole.messBoarder);
    String? bioUpdate;
    if (isMess) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('tolate_mess_gender_pref', _messGender);
      final existingBio = (authRepo.currentUser?.bio ?? '').trim();
      if (existingBio.isEmpty) {
        bioUpdate = _messGender == 'girls'
            ? 'মেয়েদের মেস / ছাত্রীনিবাস'
            : 'ছেলেদের মেস / ছাত্র হোস্টেল';
      }
    }

    await authRepo.updateProfile(
      roles: _selectedRoles.toList(),
      bio: bioUpdate,
    );
    if (!mounted) return;

    // Smart role-based immediate setup routing!
    final isOwner = _selectedRoles.contains(UserRole.owner) ||
        _selectedRoles.contains(UserRole.landlord);
    final isTenantOrMess = _selectedRoles.contains(UserRole.tenant) ||
        _selectedRoles.contains(UserRole.messBoarder);
    final isSeller = _selectedRoles.contains(UserRole.seller);

    final router = GoRouter.of(context);
    if (isOwner) {
      router.go(RouteNames.home);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        router.push(RouteNames.buildingSetup);
      });
    } else if (isTenantOrMess) {
      router.go(RouteNames.home);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        router.push(RouteNames.currentResidence);
      });
    } else if (isSeller) {
      router.go(RouteNames.postProperty);
    } else {
      router.go(RouteNames.home);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEn = context.isEnglish;
    final screenWidth = MediaQuery.of(context).size.width;
    final isWide = screenWidth > 600;

    return Scaffold(
      backgroundColor: context.scaffoldBg,
      appBar: AppBar(
        title: Text(context.tr('আপনার পরিচয় নির্বাচন করুন', 'Select Your Role')),
        elevation: 0,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Center(
              child: Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: AppColors.primaryLight.withValues(alpha: 0.55),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.primary.withValues(alpha: 0.28)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    GestureDetector(
                      onTap: () => context.read<SettingsPreferencesService>().setLanguage('bn'),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: !isEn ? AppColors.primary : Colors.transparent,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Text(
                          'বাংলা',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                            color: !isEn ? Colors.white : AppColors.primary,
                          ),
                        ),
                      ),
                    ),
                    GestureDetector(
                      onTap: () => context.read<SettingsPreferencesService>().setLanguage('en'),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: isEn ? AppColors.primary : Colors.transparent,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Text(
                          'EN',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                            color: isEn ? Colors.white : AppColors.primary,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 540),
            child: Container(
              decoration: BoxDecoration(
                color: context.cardBg,
                borderRadius: BorderRadius.circular(isWide ? 16 : 0),
                border: isWide ? Border.all(color: context.borderCol, width: 1.2) : null,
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

                          return Column(
                            children: [
                              InkWell(
                                onTap: () {
                                  setState(() {
                                    if (isSelected) {
                                      if (_selectedRoles.length > 1) {
                                        _selectedRoles.remove(role);
                                      }
                                    } else {
                                      if (role == UserRole.messBoarder) {
                                        _selectedRoles.remove(UserRole.tenant);
                                      } else if (role == UserRole.tenant) {
                                        _selectedRoles.remove(UserRole.messBoarder);
                                      }
                                      _selectedRoles.add(role);
                                    }
                                  });
                                },
                                borderRadius: BorderRadius.circular(12),
                                child: Container(
                                  margin: EdgeInsets.only(
                                    bottom: (role == UserRole.messBoarder && isSelected) ? 6 : 12,
                                  ),
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? context.primaryTint
                                        : context.cardBg,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: isSelected
                                          ? Theme.of(context).colorScheme.primary
                                          : context.borderCol,
                                      width: isSelected ? 1.8 : 1.0,
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.all(10),
                                        decoration: BoxDecoration(
                                          color: isSelected
                                              ? Theme.of(context).colorScheme.primary
                                              : context.subtleBg,
                                          shape: BoxShape.circle,
                                        ),
                                        child: Icon(
                                          opt['icon'] as IconData,
                                          color: isSelected
                                              ? Colors.white
                                              : context.textSecondary,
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
                                                    ? Theme.of(context).colorScheme.primary
                                                    : context.textPrimary,
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              (isEn ? opt['descEn'] : opt['descBn']) as String,
                                              style: AppTextStyles.bodySmall.copyWith(
                                                color: context.textSecondary,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Checkbox(
                                        value: isSelected,
                                        activeColor: Theme.of(context).colorScheme.primary,
                                        onChanged: (val) {
                                          setState(() {
                                            if (val == true) {
                                              if (role == UserRole.messBoarder) {
                                                _selectedRoles.remove(UserRole.tenant);
                                              } else if (role == UserRole.tenant) {
                                                _selectedRoles.remove(UserRole.messBoarder);
                                              }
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
                              ),
                              // Boys vs Girls Hostel/Mess selector right under Mess Boarder
                              if (role == UserRole.messBoarder && isSelected)
                                Container(
                                  margin: const EdgeInsets.only(bottom: 12),
                                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                                  decoration: BoxDecoration(
                                    color: context.subtleBg,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .primary
                                          .withValues(alpha: 0.3),
                                    ),
                                  ),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        context.tr(
                                          'হোস্টেল / মেসের ধরন নির্বাচন করুন:',
                                          'Select Hostel / Mess Type:',
                                        ),
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                          color: context.textPrimary,
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      Row(
                                        children: [
                                          Expanded(
                                            child: ChoiceChip(
                                              label: Center(
                                                child: Text(
                                                  context.tr('👦 ছেলেদের হোস্টেল/মেস', '👦 Boys Hostel/Mess'),
                                                  style: TextStyle(
                                                    fontSize: 11.5,
                                                    fontWeight: FontWeight.w700,
                                                    color: _messGender == 'boys'
                                                        ? Colors.white
                                                        : context.textPrimary,
                                                  ),
                                                ),
                                              ),
                                              selected: _messGender == 'boys',
                                              selectedColor: Theme.of(context).colorScheme.primary,
                                              showCheckmark: false,
                                              onSelected: (_) => setState(() => _messGender = 'boys'),
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: ChoiceChip(
                                              label: Center(
                                                child: Text(
                                                  context.tr('👧 মেয়েদের হোস্টেল/মেস', '👧 Girls Hostel/Mess'),
                                                  style: TextStyle(
                                                    fontSize: 11.5,
                                                    fontWeight: FontWeight.w700,
                                                    color: _messGender == 'girls'
                                                        ? Colors.white
                                                        : context.textPrimary,
                                                  ),
                                                ),
                                              ),
                                              selected: _messGender == 'girls',
                                              selectedColor: const Color(0xFFDB2777),
                                              showCheckmark: false,
                                              onSelected: (_) => setState(() => _messGender = 'girls'),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                            ],
                          );
                        }),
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

