import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../app/app_colors.dart';
import '../../../app/route_names.dart';
import '../../../core/constants/property_enums.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/services/settings_preferences_service.dart';
import '../../../core/services/voice_learning_service.dart';
import '../../../core/widgets/app_confirm_dialog.dart';
import '../../../data/repositories/auth_repository.dart';
import '../../../paribarik_khoroch/features/smart_location/presentation/screens/smart_backup_screen.dart';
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

  static const String _playStoreUrl =
      'https://play.google.com/store/apps/details?id=com.tolate.marketplace.tolate';

  static const String _appShareMessage = '''🏠 *ToLate — বাংলাদেশের স্মার্ট বাসা ভাড়া ও বসবাসের অ্যাপ!*

বাসা, ফ্ল্যাট, মেস বা সাবলেট খোঁজা এখন আর ঝামেলা নয় — সবকিছু এক অ্যাপেই:

✅ *বাংলা ভয়েস সার্চ ও পোস্ট:* মুখে বললেই এলাকা, বাজেট ও রুম অনুযায়ী বাসা খুঁজে পাবেন বা বিজ্ঞাপন দিতে পারবেন!
✅ *যাচাইকৃত ভাড়াটিয়া রিভিউ:* আসল ভাড়াটিয়ারাই বাসা ও মালিকের রিভিউ দিতে পারবেন — ভুয়া রিভিউয়ের ঝামেলা নেই।
✅ *সরাসরি চ্যাট ও ইনবক্স:* মালিক ও বর্তমান ভাড়াটিয়ার সাথে সরাসরি চ্যাট করে বাসার আসল অবস্থা জানুন।
✅ *বাসা চাই ও সাবলেট:* পছন্দের এলাকা ও বাজেট লিখে "বাসা চাই" পোস্ট দিন।
✅ *এলাকার সব সার্ভিস একসাথে:* বাসা বদলের পিকআপ ভ্যান ও টিম, কিন্ডারগার্টেন স্কুল আলোচনা ও WiFi/ISP স্পিড রেটিং!
✅ *স্মার্ট খরচ ও মেস মিল ম্যানেজার:* ফ্যামিলিদের জন্য ভয়েস AI খরচ হিসাব ও PDF রিপোর্ট, আর ছাত্রদের জন্য সম্পূর্ণ মেস মিল ম্যানেজার!

📲 এখনই Google Play Store থেকে ডাউনলোড করুন:
$_playStoreUrl''';

  void _showLearnedVoiceRulesSheet(BuildContext context) {
    VoiceLearningService.instance.init();
    showModalBottomSheet(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: context.cardBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => AnimatedBuilder(
        animation: VoiceLearningService.instance,
        builder: (ctx, _) {
          final rules = VoiceLearningService.instance.rules;
          return DraggableScrollableSheet(
            expand: false,
            initialChildSize: 0.68,
            maxChildSize: 0.9,
            minChildSize: 0.45,
            builder: (_, scrollCtrl) => Column(
              children: [
                const SizedBox(height: 10),
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 12, 8),
                  child: Row(
                    children: [
                      const Icon(Icons.psychology_alt_rounded, color: AppColors.primary),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          ctx.tr('AI ভয়েস লার্নিং মেমোরি (${rules.length})', 'AI Voice Memory (${rules.length})'),
                          style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800),
                        ),
                      ),
                      if (rules.isNotEmpty)
                        TextButton(
                          onPressed: () async {
                            await VoiceLearningService.instance.clearAllRules();
                          },
                          child: Text(
                            ctx.tr('সব মুছুন', 'Clear All'),
                            style: const TextStyle(color: AppColors.error, fontWeight: FontWeight.w700),
                          ),
                        ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                Expanded(
                  child: rules.isEmpty
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Text(
                              ctx.tr(
                                'ভয়েস দিয়ে তথ্য দেওয়ার পর আপনি কোনো ভুল সংশোধন করে সেভ করলেই এআই সেটি এখানে স্বয়ংক্রিয়ভাবে শিখে রাখবে এবং পরের বার নিজেই সঠিকটা বসিয়ে দেবে।',
                                'Whenever you edit an AI-filled voice entry before saving, ToLate automatically learns it here and applies it next time.',
                              ),
                              textAlign: TextAlign.center,
                              style: const TextStyle(fontSize: 13, color: AppColors.textSecondary, height: 1.5),
                            ),
                          ),
                        )
                      : ListView.separated(
                          controller: scrollCtrl,
                          padding: const EdgeInsets.all(14),
                          itemCount: rules.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 8),
                          itemBuilder: (_, idx) {
                            final r = rules[idx];
                            return Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: ctx.subtleBg,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: ctx.borderCol),
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          '🎙️ "${r.triggerPhrase}"',
                                          style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          '${r.field} → ${r.correctedValue}',
                                          style: const TextStyle(
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w800,
                                            color: AppColors.primary,
                                          ),
                                        ),
                                        if (r.aiGuessedValue != null && r.aiGuessedValue!.isNotEmpty)
                                          Text(
                                            'আগে ভুল ছিল: ${r.aiGuessedValue} • ব্যবহৃত: ${r.hitCount} বার',
                                            style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                                          ),
                                      ],
                                    ),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.delete_outline_rounded, color: AppColors.error, size: 20),
                                    onPressed: () => VoiceLearningService.instance.deleteRule(r.id),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  void _showShareAppSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      useRootNavigator: true,
      backgroundColor: context.cardBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  const Icon(Icons.share_rounded, color: AppColors.primary),
                  const SizedBox(width: 8),
                  Text(
                    ctx.tr('বন্ধুদের সাথে ToLate শেয়ার করুন', 'Share ToLate with Friends'),
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: ctx.subtleBg,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: ctx.borderCol),
                ),
                child: const Text(
                  '🏠 ToLate — বাংলা ভয়েস সার্চ, যাচাইকৃত রিভিউ, সরাসরি চ্যাট, বাসা বদল ভ্যান, WiFi/স্কুল রেটিং এবং AI খরচ ও মেস মিল হিসাব এক অ্যাপেই!',
                  style: TextStyle(fontSize: 12.5, height: 1.4),
                ),
              ),
              const SizedBox(height: 14),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF25D366),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                icon: const Icon(Icons.chat_rounded, size: 19),
                label: Text(
                  ctx.tr('WhatsApp-এ শেয়ার করুন', 'Share on WhatsApp'),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                onPressed: () async {
                  Navigator.pop(ctx);
                  final uri = Uri.parse(
                    'https://wa.me/?text=${Uri.encodeComponent(_appShareMessage)}',
                  );
                  await launchUrl(uri, mode: LaunchMode.externalApplication);
                },
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  side: const BorderSide(color: AppColors.primary),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                icon: const Icon(Icons.copy_rounded, size: 18),
                label: Text(
                  ctx.tr('শেয়ার মেসেজ ও লিংক কপি করুন', 'Copy Share Message & Link'),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                onPressed: () {
                  Clipboard.setData(const ClipboardData(text: _appShareMessage));
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        context.trRead(
                          'অ্যাপ শেয়ার মেসেজ ও Play Store লিংক কপি হয়েছে!',
                          'App share message & Play Store link copied!',
                        ),
                      ),
                      backgroundColor: AppColors.success,
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showRoleSwitcherSheet(BuildContext context, AuthRepository authRepo) {
    final user = authRepo.currentUser;
    if (user == null) return;
    final selected = <UserRole>{...user.roles};

    showModalBottomSheet(
      context: context,
      backgroundColor: context.cardBg,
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

  void _showSetOrChangePasswordDialog(
    BuildContext context,
    AuthRepository authRepo,
  ) {
    final hasPass = authRepo.hasPasswordProvider;
    final oldPassCtrl = TextEditingController();
    final newPassCtrl = TextEditingController();
    final confirmPassCtrl = TextEditingController();
    bool obscure = true;
    bool saving = false;
    String? errorMsg;

    showDialog(
      context: context,
      builder: (dCtx) => StatefulBuilder(
        builder: (dCtx, setDState) => AlertDialog(
          title: Text(
            hasPass
                ? dCtx.tr('পাসওয়ার্ড পরিবর্তন করুন', 'Change Password')
                : dCtx.tr('নতুন পাসওয়ার্ড সেট করুন', 'Set Account Password'),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  hasPass
                      ? dCtx.tr(
                          'আপনার বর্তমান ও নতুন পাসওয়ার্ড দিন।',
                          'Enter your current and new password.',
                        )
                      : dCtx.tr(
                          'নতুন পাসওয়ার্ড সেট করলে পরবর্তীতে ইমেইল ও পাসওয়ার্ড দিয়েও লগইন করতে পারবেন।',
                          'Set a password so you can also sign in with your email and password.',
                        ),
                  style: TextStyle(fontSize: 12.5, color: dCtx.textSecondary),
                ),
                const SizedBox(height: 12),
                if (errorMsg != null) ...[
                  Text(
                    errorMsg!,
                    style: const TextStyle(
                      color: AppColors.error,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
                if (hasPass) ...[
                  TextField(
                    controller: oldPassCtrl,
                    obscureText: obscure,
                    decoration: InputDecoration(
                      labelText: dCtx.tr('বর্তমান পাসওয়ার্ড', 'Current Password'),
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
                TextField(
                  controller: newPassCtrl,
                  obscureText: obscure,
                  decoration: InputDecoration(
                    labelText: dCtx.tr('নতুন পাসওয়ার্ড (কমপক্ষে ৬ অক্ষর)', 'New Password (min 6 chars)'),
                    suffixIcon: IconButton(
                      icon: Icon(
                        obscure ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                        size: 19,
                      ),
                      onPressed: () => setDState(() => obscure = !obscure),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: confirmPassCtrl,
                  obscureText: obscure,
                  decoration: InputDecoration(
                    labelText: dCtx.tr('পুনরায় নতুন পাসওয়ার্ড দিন', 'Confirm New Password'),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: saving ? null : () => Navigator.pop(dCtx),
              child: Text(dCtx.tr('বাতিল', 'Cancel')),
            ),
            FilledButton(
              onPressed: saving
                  ? null
                  : () async {
                      if (newPassCtrl.text.trim().length < 6) {
                        setDState(() => errorMsg = dCtx.trRead(
                              'পাসওয়ার্ড কমপক্ষে ৬ অক্ষরের হতে হবে।',
                              'Password must be at least 6 characters.',
                            ));
                        return;
                      }
                      if (newPassCtrl.text.trim() != confirmPassCtrl.text.trim()) {
                        setDState(() => errorMsg = dCtx.trRead(
                              'নতুন পাসওয়ার্ড দুটি মিলছে না।',
                              'Passwords do not match.',
                            ));
                        return;
                      }
                      setDState(() {
                        saving = true;
                        errorMsg = null;
                      });
                      try {
                        final msg = await authRepo.setOrChangePassword(
                          currentPassword: hasPass ? oldPassCtrl.text : null,
                          newPassword: newPassCtrl.text,
                          isEnglish: dCtx.isEnglish,
                        );
                        if (dCtx.mounted) Navigator.pop(dCtx);
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(msg),
                              backgroundColor: AppColors.success,
                            ),
                          );
                        }
                      } catch (e) {
                        setDState(() {
                          saving = false;
                          errorMsg = e.toString().replaceFirst('Exception: ', '');
                        });
                      }
                    },
              child: saving
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : Text(dCtx.tr('সংরক্ষণ করুন', 'Save')),
            ),
          ],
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
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 780),
          child: ListView(
        children: [
          const SizedBox(height: 8),
          if (authRepo.isAppOwnerEmail)
            ListTile(
              leading: const Icon(Icons.admin_panel_settings_rounded, color: AppColors.primary),
              title: Text(context.tr('অ্যাডমিন প্যানেল (Admin Panel)', 'Admin Panel')),
              subtitle: Text(
                context.tr(
                  'বিজ্ঞাপন, ইউজার, রিপোর্ট ও AI সেটিংস নিয়ন্ত্রণ করুন',
                  'Manage listings, users, reports & AI settings',
                ),
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.push(RouteNames.adminLogin),
            ),
          ListTile(
            leading: const Icon(Icons.language_rounded, color: AppColors.primary),
            title: Text(context.tr('ভাষা (Language)', 'Language')),
            subtitle: Text(settingsPrefs.languageDisplayName),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => showLanguageSelectorSheet(context),
          ),
          SwitchListTile(
            secondary: Icon(
              settingsPrefs.isDarkMode
                  ? Icons.dark_mode_rounded
                  : Icons.light_mode_outlined,
              color: AppColors.primary,
            ),
            activeThumbColor: AppColors.primary,
            title: Text(context.tr('ডার্ক মোড (Dark Mode)', 'Dark Mode')),
            subtitle: Text(
              settingsPrefs.isDarkMode
                  ? context.tr('ডার্ক থিম চালু আছে', 'Dark theme is active')
                  : context.tr('চোখের আরামের জন্য ডার্ক থিম চালু করুন', 'Enable dark theme for eye comfort'),
            ),
            value: settingsPrefs.isDarkMode,
            onChanged: (v) => settingsPrefs.setDarkMode(v),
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
            leading: const Icon(Icons.psychology_alt_rounded, color: AppColors.primary),
            title: Text(context.tr('AI ভয়েস লার্নিং মেমোরি', 'AI Voice Learning Memory')),
            subtitle: Text(
              context.tr(
                'ভয়েস সংশোধন থেকে এআই যা শিখেছে তা দেখুন ও পরিচালনা করুন',
                'View & manage rules AI learned from your voice corrections',
              ),
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _showLearnedVoiceRulesSheet(context),
          ),
          ListTile(
            leading: const Icon(Icons.lock_reset_rounded, color: AppColors.primary),
            title: Text(
              authRepo.hasPasswordProvider
                  ? context.tr('পাসওয়ার্ড পরিবর্তন করুন', 'Change Password')
                  : context.tr('পাসওয়ার্ড সেট করুন', 'Set Password'),
            ),
            subtitle: Text(
              authRepo.hasPasswordProvider
                  ? context.tr(
                      'আপনার অ্যাকাউন্টের পাসওয়ার্ড আপডেট করুন',
                      'Update your account sign-in password',
                    )
                  : context.tr(
                      'ইমেইল ও পাসওয়ার্ড দিয়ে লগইন করার জন্য পাসওয়ার্ড সেট করুন',
                      'Set a password to sign in with email & password',
                    ),
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _showSetOrChangePasswordDialog(context, authRepo),
          ),
          ListTile(
            leading: const Icon(Icons.cloud_upload_outlined, color: AppColors.primary),
            title: Text(
              context.tr(
                'ব্যাকআপ ও রিস্টোর (Cloud + Google Drive)',
                'Backup & Restore (Cloud + Google Drive)',
              ),
            ),
            subtitle: Text(
              context.tr(
                'ক্লাউড ও গুগল ড্রাইভে আপনার ডাটা নিরাপদে ব্যাকআপ ও রিস্টোর করুন',
                'Back up & restore your data safely to Cloud & Google Drive',
              ),
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const SmartBackupScreen()),
              );
            },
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
            leading: const Icon(Icons.share_rounded, color: AppColors.primary),
            title: Text(context.tr('অ্যাপ শেয়ার করুন (Share App)', 'Share App')),
            subtitle: Text(
              context.tr(
                'WhatsApp গ্রুপ ও বন্ধুদের সাথে Play Store লিংক শেয়ার করুন',
                'Share Play Store link on WhatsApp & with friends',
              ),
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _showShareAppSheet(context),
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
        ),
      ),
    );
  }
}
