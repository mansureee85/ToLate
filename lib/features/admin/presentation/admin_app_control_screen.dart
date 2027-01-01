import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../app/app_colors.dart';
import '../../../app/app_text_styles.dart';
import '../../../app/route_names.dart';
import '../../../core/media/app_image_helper.dart';
import '../../../core/media/media_picker.dart';
import '../../../core/services/admin_app_config_service.dart';
import '../../../core/services/cloudinary_service.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_logo.dart';
import '../../../core/widgets/app_text_field.dart';

/// Complete Paribarik-Khoroch-style Admin App Control Center:
/// Live Theme Colors, Dark Mode, App Name, Tagline, Custom Logo (Cloudinary),
/// Feature Flags, Global Announcement & quick link to Gemini API Key Manager.
class AdminAppControlScreen extends StatefulWidget {
  const AdminAppControlScreen({super.key});

  @override
  State<AdminAppControlScreen> createState() => _AdminAppControlScreenState();
}

class _AdminAppControlScreenState extends State<AdminAppControlScreen> {
  late TextEditingController _nameCtrl;
  late TextEditingController _taglineCtrl;
  late TextEditingController _noticeCtrl;
  int _selectedColor = 0xFF006A4E;
  bool _darkMode = false;
  bool _enableResidencePrompt = true;
  bool _enableNewMemberAlerts = true;
  String? _logoUrl;
  bool _uploadingLogo = false;
  bool _saving = false;

  final MediaPicker _mediaPicker = getPlatformMediaPicker();

  static const List<Map<String, dynamic>> _themePresets = [
    {'name': 'এম্যারাল্ড (ডিফল্ট)', 'color': 0xFF006A4E},
    {'name': 'টিল গ্রিন', 'color': 0xFF0F766E},
    {'name': 'রয়েল ব্লু', 'color': 0xFF1D4ED8},
    {'name': 'ইন্ডিগো', 'color': 0xFF4338CA},
    {'name': 'ডিপ পার্পল', 'color': 0xFF6D28D9},
    {'name': 'ক্রিমসন রেড', 'color': 0xFFBE123C},
    {'name': 'কমলা (অরেঞ্জ)', 'color': 0xFFC2410C},
    {'name': 'ডার্ক স্লেট', 'color': 0xFF1E293B},
  ];

  @override
  void initState() {
    super.initState();
    final cfg = context.read<AdminAppConfigService>();
    _nameCtrl = TextEditingController(text: cfg.appName);
    _taglineCtrl = TextEditingController(text: cfg.appTagline);
    _noticeCtrl = TextEditingController(text: cfg.announcementText);
    _selectedColor = cfg.primaryColorValue;
    _darkMode = cfg.enableDarkMode;
    _enableResidencePrompt = cfg.enableResidencePrompt;
    _enableNewMemberAlerts = cfg.enableNewMemberAlerts;
    _logoUrl = cfg.customLogoUrl;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _taglineCtrl.dispose();
    _noticeCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickAndUploadLogo() async {
    setState(() => _uploadingLogo = true);
    try {
      final picked = await _mediaPicker.pickImage(
        source: MediaSourceType.gallery,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 85,
      );
      if (picked == null || !mounted) return;
      final url = await CloudinaryService.uploadImageBytes(
        bytes: picked.bytes,
        folder: 'tolate/branding',
        fileName: 'app_logo_${DateTime.now().millisecondsSinceEpoch}.png',
      );
      if (url != null && mounted) {
        setState(() => _logoUrl = url);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('নতুন লোগো Cloudinary-তে আপলোড হয়েছে! সেভ করুন।'),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('লোগো আপলোড ব্যর্থ: $e'), backgroundColor: AppColors.error),
        );
      }
    } finally {
      if (mounted) setState(() => _uploadingLogo = false);
    }
  }

  Future<void> _saveAll() async {
    setState(() => _saving = true);
    try {
      await context.read<AdminAppConfigService>().updateConfig(
            appName: _nameCtrl.text,
            appTagline: _taglineCtrl.text,
            customLogoUrl: _logoUrl,
            clearCustomLogo: _logoUrl == null,
            primaryColorValue: _selectedColor,
            enableDarkMode: _darkMode,
            announcementText: _noticeCtrl.text,
            enableResidencePrompt: _enableResidencePrompt,
            enableNewMemberAlerts: _enableNewMemberAlerts,
          );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('অ্যাপ থিম, নাম, লোগো ও সেটিংস সফলভাবে আপডেট হয়েছে!'),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _resetDefaults() async {
    await context.read<AdminAppConfigService>().resetDefaults();
    if (!mounted) return;
    final cfg = context.read<AdminAppConfigService>();
    setState(() {
      _nameCtrl.text = cfg.appName;
      _taglineCtrl.text = cfg.appTagline;
      _noticeCtrl.text = cfg.announcementText;
      _selectedColor = cfg.primaryColorValue;
      _darkMode = cfg.enableDarkMode;
      _enableResidencePrompt = cfg.enableResidencePrompt;
      _enableNewMemberAlerts = cfg.enableNewMemberAlerts;
      _logoUrl = cfg.customLogoUrl;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('ডিফল্ট থিম ও ব্র্যান্ডিং ফিরিয়ে আনা হয়েছে।')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final logoProvider = AppImageHelper.provider(_logoUrl);

    return Scaffold(
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('অ্যাপ থিম, নাম, লোগো ও কন্ট্রোল', style: AppTextStyles.headingMedium),
            const SizedBox(height: 4),
            const Text(
              'এখান থেকে অ্যাপের নাম, লোগো, থিম রঙ, ডার্ক মোড ও ফিচারগুলো লাইভ পরিবর্তন করুন।',
              style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 16),

            // 1. Branding & Logo
            Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('ব্র্যান্ডিং ও অ্যাপ লোগো', style: AppTextStyles.headingSmall),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Container(
                          width: 64,
                          height: 64,
                          decoration: BoxDecoration(
                            color: Color(_selectedColor).withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: AppColors.border),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: logoProvider != null
                              ? Image(image: logoProvider, fit: BoxFit.cover)
                              : const Center(child: AppLogo(size: 48, showShadow: false)),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              ElevatedButton.icon(
                                onPressed: _uploadingLogo ? null : _pickAndUploadLogo,
                                icon: _uploadingLogo
                                    ? const SizedBox(
                                        width: 16,
                                        height: 16,
                                        child: CircularProgressIndicator(strokeWidth: 2),
                                      )
                                    : const Icon(Icons.upload_rounded, size: 18),
                                label: const Text('নতুন লোগো আপলোড'),
                              ),
                              if (_logoUrl != null)
                                TextButton(
                                  onPressed: () => setState(() => _logoUrl = null),
                                  child: const Text(
                                    'ডিফল্ট লোগো ব্যবহার করুন',
                                    style: TextStyle(fontSize: 12, color: AppColors.error),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    AppTextField(
                      controller: _nameCtrl,
                      label: 'অ্যাপের নাম',
                    ),
                    const SizedBox(height: 12),
                    AppTextField(
                      controller: _taglineCtrl,
                      label: 'অ্যাপ ট্যাগলাইন / স্লোগান',
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),

            // 2. Theme & Colors
            Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('থিম রঙ ও ডার্ক মোড', style: AppTextStyles.headingSmall),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: _themePresets.map((preset) {
                        final cVal = preset['color'] as int;
                        final isSelected = _selectedColor == cVal;
                        return GestureDetector(
                          onTap: () {
                            setState(() => _selectedColor = cVal);
                            context
                                .read<AdminAppConfigService>()
                                .updateConfig(primaryColorValue: cVal);
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? Color(cVal).withValues(alpha: 0.18)
                                  : Theme.of(context).colorScheme.surfaceContainerHighest,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: isSelected ? Color(cVal) : AppColors.border,
                                width: isSelected ? 2 : 1,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                CircleAvatar(
                                  radius: 10,
                                  backgroundColor: Color(cVal),
                                  child: isSelected
                                      ? const Icon(Icons.check, size: 13, color: Colors.white)
                                      : null,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  preset['name'] as String,
                                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                                ),
                              ],
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const Divider(height: 24),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('ডার্ক মোড চালু করুন', style: TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: const Text('অ্যাপের থিম ডার্ক মোডে পরিবর্তন হবে', style: TextStyle(fontSize: 12)),
                      value: _darkMode,
                      onChanged: (v) {
                        setState(() => _darkMode = v);
                        context
                            .read<AdminAppConfigService>()
                            .updateConfig(enableDarkMode: v);
                      },
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),

            // 3. Feature Flags & Global Notice
            Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('ফিচার কন্ট্রোল ও নোটিশ', style: AppTextStyles.headingSmall),
                    const SizedBox(height: 10),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('বাসার তথ্য রিমাইন্ডার পপআপ', style: TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: const Text('নতুন ইউজার হোমে এলে বাসার তথ্য দেওয়ার ফ্লোটিং কার্ড দেখাবে', style: TextStyle(fontSize: 12)),
                      value: _enableResidencePrompt,
                      onChanged: (v) {
                        setState(() => _enableResidencePrompt = v);
                        context
                            .read<AdminAppConfigService>()
                            .updateConfig(enableResidencePrompt: v);
                      },
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('নতুন ইউজার জয়েন নোটিফিকেশন', style: TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: const Text('নতুন কেউ সাইন আপ করলে সবার কাছে নোটিফিকেশন যাবে', style: TextStyle(fontSize: 12)),
                      value: _enableNewMemberAlerts,
                      onChanged: (v) {
                        setState(() => _enableNewMemberAlerts = v);
                        context
                            .read<AdminAppConfigService>()
                            .updateConfig(enableNewMemberAlerts: v);
                      },
                    ),
                    const SizedBox(height: 8),
                    AppTextField(
                      controller: _noticeCtrl,
                      label: 'গ্লোবাল ঘোষণা / নোটিশ (ঐচ্ছিক)',
                      maxLines: 2,
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        icon: const Icon(Icons.vpn_key_rounded, size: 18),
                        label: const Text('Gemini AI ও API Key পরিবর্তন করুন'),
                        onPressed: () => context.push(RouteNames.adminAiSettings),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),

            AppButton(
              label: 'সব পরিবর্তন সেভ ও পাবলিশ করুন',
              isLoading: _saving,
              onPressed: _saveAll,
            ),
            const SizedBox(height: 8),
            TextButton.icon(
              icon: const Icon(Icons.restore_rounded, size: 18, color: AppColors.error),
              label: const Text(
                'ডিফল্ট সেটিংসে রিসেট করুন',
                style: TextStyle(color: AppColors.error, fontWeight: FontWeight.w700),
              ),
              onPressed: _resetDefaults,
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}
