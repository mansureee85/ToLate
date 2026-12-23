import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../app/app_colors.dart';
import '../../../app/route_names.dart';
import '../../../core/constants/property_enums.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/services/settings_preferences_service.dart';
import '../../../core/widgets/app_confirm_dialog.dart';
import '../../../data/repositories/auth_repository.dart';
import 'widgets/settings_sheets.dart';

class SettingsPrivacyScreen extends StatefulWidget {
  const SettingsPrivacyScreen({super.key});

  @override
  State<SettingsPrivacyScreen> createState() => _SettingsPrivacyScreenState();
}

class _SettingsPrivacyScreenState extends State<SettingsPrivacyScreen> {
  int _versionTapCount = 0;
  DateTime? _lastVersionTap;

  void _handleVersionTap() {
    final now = DateTime.now();
    if (_lastVersionTap == null ||
        now.difference(_lastVersionTap!) > const Duration(seconds: 2)) {
      _versionTapCount = 1;
    } else {
      _versionTapCount++;
    }
    _lastVersionTap = now;
    if (_versionTapCount >= 5) {
      _versionTapCount = 0;
      context.push(RouteNames.adminLogin);
    }
  }

  void _showRoleSwitcherSheet(BuildContext context, AuthRepository authRepo) {
    final user = authRepo.currentUser;
    if (user == null) return;
    final selected = <UserRole>{...user.roles};

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  ctx.tr('অ্যাকাউন্টের ধরন / ভূমিকা পরিবর্তন', 'Change Account Role'),
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 6),
                Text(
                  ctx.tr(
                    'মেস বর্ডার থেকে ভাড়াটিয়া বা বাড়ির মালিক হলে এখান থেকে পরিবর্তন করতে পারবেন।',
                    'Switch your role anytime (e.g., from Mess Boarder to Tenant or Owner).',
                  ),
                  style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: const [
                    UserRole.tenant,
                    UserRole.messBoarder,
                    UserRole.owner,
                    UserRole.buyer,
                    UserRole.seller,
                    UserRole.agent,
                  ].map((role) {
                    final isSelected = selected.contains(role);
                    return FilterChip(
                      selected: isSelected,
                      selectedColor: AppColors.primaryLight,
                      checkmarkColor: AppColors.primary,
                      label: Text(ctx.isEnglish ? role.labelEn : role.labelBn),
                      onSelected: (val) {
                        setSheetState(() {
                          if (val) {
                            selected.add(role);
                          } else if (selected.length > 1) {
                            selected.remove(role);
                          }
                        });
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: 18),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  onPressed: () async {
                    await authRepo.updateProfile(roles: selected.toList());
                    if (ctx.mounted) {
                      Navigator.pop(ctx);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(context.trRead('ভূমিকা আপডেট হয়েছে!', 'Role updated!')),
                          backgroundColor: AppColors.success,
                        ),
                      );
                    }
                  },
                  child: Text(ctx.tr('সংরক্ষণ করুন', 'Save Role')),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authRepo = context.watch<AuthRepository>();
    final settingsPrefs = context.watch<SettingsPreferencesService>();
    final activeNotifs = settingsPrefs.activeNotificationCount;

    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('সেটিংস ও নিরাপত্তা', 'Settings & Security')),
      ),
      body: ListView(
        children: [
          const SizedBox(height: 8),
          ListTile(
            leading: const Icon(Icons.language_rounded, color: AppColors.primary),
            title: Text(context.tr('ভাষা (Language)', 'Language')),
            subtitle: Text(settingsPrefs.languageDisplayName),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => showLanguageSelectorSheet(context),
          ),
          ListTile(
            leading: const Icon(Icons.notifications_outlined, color: AppColors.primary),
            title: Text(context.tr('নোটিফিকেশন পছন্দ', 'Notification Preferences')),
            subtitle: Text(
              activeNotifs == 0
                  ? context.tr('সব নোটিফিকেশন বন্ধ আছে', 'All notifications are muted')
                  : context.tr(
                      '$activeNotifsটি নোটিফিকেশন ক্যাটাগরি চালু আছে',
                      '$activeNotifs notification categories enabled',
                    ),
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => showNotificationPreferencesSheet(context),
          ),
          ListTile(
            leading: const Icon(Icons.security_rounded, color: AppColors.primary),
            title: Text(context.tr('গোপনীয়তা ও ডেটা সুরক্ষা', 'Privacy & Data Security')),
            subtitle: Text(
              context.tr(
                'ফোন, চ্যাট, কল ও WhatsApp নিয়ন্ত্রণ করুন',
                'Control phone, chat, calls & WhatsApp visibility',
              ),
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => showPrivacyControlsSheet(context),
          ),
          ListTile(
            leading: const Icon(Icons.badge_outlined, color: AppColors.primary),
            title: Text(context.tr('ভূমিকা / অ্যাকাউন্টের ধরন', 'Account Role')),
            subtitle: Text(
              authRepo.currentUser?.roles
                      .map((r) => context.isEnglish ? r.labelEn : r.labelBn)
                      .join(', ') ??
                  context.tr('ভাড়াটিয়া / মালিক / মেস বর্ডার', 'Tenant / Owner / Mess Boarder'),
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _showRoleSwitcherSheet(context, authRepo),
          ),
          ListTile(
            leading: const Icon(Icons.card_giftcard_rounded, color: AppColors.accent),
            title: Text(context.tr('রেফার ও ফ্রি বুস্ট', 'Refer & Free Boost')),
            subtitle: Text(
              context.tr(
                'বন্ধুদের আমন্ত্রণ জানিয়ে ফ্রি প্রমোশন নিন',
                'Invite friends & unlock free listing boosts',
              ),
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push(RouteNames.referral),
          ),
          ListTile(
            leading: const Icon(Icons.help_outline_rounded, color: AppColors.primary),
            title: Text(context.tr('সাহায্য ও সাপোর্ট', 'Help & Support')),
            subtitle: Text(
              context.tr('প্রশ্নোত্তর (FAQ) ও সরাসরি সাপোর্ট', 'FAQs & direct support'),
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => showHelpSupportSheet(context),
          ),
          ListTile(
            leading: const Icon(Icons.description_outlined, color: AppColors.primary),
            title: Text(
              context.tr(
                'সেবা শর্তাবলী ও নীতিমালা (Terms & Privacy)',
                'Terms of Service & Privacy Policy',
              ),
            ),
            subtitle: Text(
              context.tr(
                'ব্যবহারের শর্ত ও ডেটা সুরক্ষা নীতিমালা',
                'Usage terms & data protection policy',
              ),
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => showTermsAndPrivacySheet(context),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.logout_rounded, color: AppColors.error),
            title: Text(
              context.tr('লগআউট (Log Out)', 'Log Out'),
              style: const TextStyle(color: AppColors.error, fontWeight: FontWeight.bold),
            ),
            onTap: () async {
              final confirm = await AppConfirmDialog.show(
                context,
                title: context.trRead('লগআউট নিশ্চিতকরণ', 'Confirm Log Out'),
                message: context.trRead(
                  'আপনি কি নিশ্চিত যে আপনার সেশনটি বন্ধ করতে চান?',
                  'Are you sure you want to log out of your account?',
                ),
                confirmLabel: context.trRead('লগআউট', 'Log Out'),
                isDestructive: true,
              );
              if (confirm && context.mounted) {
                await authRepo.logout();
                if (context.mounted) {
                  context.go(RouteNames.loginPhone);
                }
              }
            },
          ),
          ListTile(
            leading: const Icon(Icons.delete_forever_outlined, color: AppColors.textMuted),
            title: Text(
              context.tr('অ্যাকাউন্ট মুছে ফেলার অনুরোধ', 'Request Account Deletion'),
              style: const TextStyle(color: AppColors.textMuted, fontSize: 13),
            ),
            onTap: () async {
              final confirmed = await AppConfirmDialog.show(
                context,
                title: context.trRead('অ্যাকাউন্ট ডিলিট অনুরোধ', 'Account Deletion Request'),
                message: context.trRead(
                  'আপনার অ্যাকাউন্ট ও প্রপার্টি তথ্য অপসারণের অনুরোধ গৃহীত হবে এবং ৩ দিনের মধ্যে যাচাই করে মুছে ফেলা হবে।',
                  'Your account and listing removal request will be processed within 3 business days.',
                ),
                confirmLabel: context.trRead('অনুরোধ পাঠান', 'Submit Request'),
                isDestructive: true,
              );
              if (confirmed && context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      context.trRead(
                        'আপনার অ্যাকাউন্ট অপসারণের অনুরোধ গৃহীত হয়েছে।',
                        'Your account deletion request has been submitted.',
                      ),
                    ),
                  ),
                );
              }
            },
          ),
          const SizedBox(height: 24),
          Center(
            child: GestureDetector(
              onTap: _handleVersionTap,
              child: const Padding(
                padding: EdgeInsets.all(12),
                child: Text(
                  'ToLate Bangladesh • v1.0.0',
                  style: TextStyle(color: AppColors.textMuted, fontSize: 12),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
