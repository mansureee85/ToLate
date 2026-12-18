import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../../app/app_colors.dart';
import '../../../app/app_text_styles.dart';
import '../../../core/constants/property_enums.dart';
import '../../../core/services/ai_config_service.dart';
import '../../../core/widgets/app_button.dart';
import '../../../data/repositories/admin_repository.dart';
import '../../../data/repositories/auth_repository.dart';

/// Admin Panel page allowing Super Admins to set, test, or rotate the Gemini API Key anytime.
class AdminAiSettingsScreen extends StatefulWidget {
  const AdminAiSettingsScreen({super.key});

  @override
  State<AdminAiSettingsScreen> createState() => _AdminAiSettingsScreenState();
}

class _AdminAiSettingsScreenState extends State<AdminAiSettingsScreen> {
  final TextEditingController _apiKeyController = TextEditingController();
  late String _selectedModel;
  late bool _isVoiceEnabled;
  bool _obscureKey = true;
  bool _isTesting = false;
  bool _isSaving = false;
  ({bool success, String message})? _statusBanner;

  @override
  void initState() {
    super.initState();
    final aiConfig = context.read<AiConfigService>();
    _apiKeyController.text = aiConfig.apiKey;
    _selectedModel = aiConfig.selectedModel;
    _isVoiceEnabled = aiConfig.isVoiceEnabled;
  }

  @override
  void dispose() {
    _apiKeyController.dispose();
    super.dispose();
  }

  Future<void> _pasteFromClipboard() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    if (data?.text != null && data!.text!.trim().isNotEmpty) {
      setState(() {
        _apiKeyController.text = data.text!.trim();
        _statusBanner = null;
      });
    }
  }

  Future<void> _handleTestConnection() async {
    setState(() {
      _isTesting = true;
      _statusBanner = null;
    });

    final aiConfig = context.read<AiConfigService>();
    final result = await aiConfig.testConnection(
      candidateKey: _apiKeyController.text,
      candidateModel: _selectedModel,
    );

    if (mounted) {
      setState(() {
        _isTesting = false;
        _statusBanner = result;
      });
    }
  }

  Future<void> _handleSave() async {
    final authRepo = context.read<AuthRepository>();
    final adminRepo = context.read<AdminRepository>();
    final aiConfig = context.read<AiConfigService>();
    final currentAdmin = authRepo.currentUser;

    if (currentAdmin == null || currentAdmin.adminRole != AdminRole.superAdmin) {
      setState(() {
        _statusBanner = (
          success: false,
          message: 'শুধুমাত্র সুপার এডমিন (Super Admin) API Key পরিবর্তন করতে পারবেন।',
        );
      });
      return;
    }

    setState(() {
      _isSaving = true;
      _statusBanner = null;
    });

    try {
      await aiConfig.updateSettings(
        apiKey: _apiKeyController.text,
        model: _selectedModel,
        isVoiceEnabled: _isVoiceEnabled,
        updatedBy: currentAdmin.displayName ?? currentAdmin.id,
      );

      await adminRepo.logAction(
        admin: currentAdmin,
        action: 'UPDATE_GEMINI_AI_CONFIG',
        targetType: 'system_settings',
        targetId: 'ai_config',
        reason: 'অ্যাডমিন প্যানেল থেকে Gemini API কনফিগারেশন আপডেট করা হয়েছে',
        metadata: {
          'maskedKey': aiConfig.maskedApiKey,
          'model': _selectedModel,
          'isVoiceEnabled': _isVoiceEnabled,
        },
      );

      if (mounted) {
        setState(() {
          _statusBanner = (
            success: true,
            message: 'Gemini API কনফিগারেশন সফলভাবে সংরক্ষিত হয়েছে!',
          );
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _statusBanner = (
            success: false,
            message: 'সংরক্ষণ করতে ত্রুটি হয়েছে: $e',
          );
        });
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final aiConfig = context.watch<AiConfigService>();
    final authRepo = context.watch<AuthRepository>();
    final isSuperAdmin = authRepo.currentUser?.adminRole == AdminRole.superAdmin;

    return Scaffold(
      appBar: AppBar(
        title: const Text('AI ও ভয়েস API সেটিংস (Gemini Configuration)'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Current Status Card
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: aiConfig.isReadyForVoice
                        ? AppColors.primaryLight
                        : AppColors.accentLight,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: aiConfig.isReadyForVoice
                          ? AppColors.primary.withOpacity(0.3)
                          : AppColors.accent.withOpacity(0.35),
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          aiConfig.isReadyForVoice
                              ? Icons.auto_awesome_rounded
                              : Icons.key_off_rounded,
                          color: aiConfig.isReadyForVoice
                              ? AppColors.primary
                              : AppColors.accent,
                          size: 28,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              aiConfig.isReadyForVoice
                                  ? 'Gemini ভয়েস ইনপুট সক্রিয় রয়েছে'
                                  : 'Gemini API Key এখনো সেট করা হয়নি বা ভয়েস বন্ধ রয়েছে',
                              style: AppTextStyles.headingSmall.copyWith(
                                color: aiConfig.isReadyForVoice
                                    ? AppColors.primaryDark
                                    : AppColors.accent,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'বর্তমান চাবি: ${aiConfig.maskedApiKey}  •  মডেল: ${aiConfig.selectedModel}',
                              style: AppTextStyles.bodyMedium,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                if (!isSuperAdmin)
                  Container(
                    margin: const EdgeInsets.only(bottom: 20),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.warning.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.warning),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.lock_outline, color: AppColors.warning),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'নিরাপত্তা নীতি অনুযায়ী শুধুমাত্র Super Admin এই API Key পরিবর্তন করতে পারবেন।',
                            style: TextStyle(fontSize: 13),
                          ),
                        ),
                      ],
                    ),
                  ),

                // Main Configuration Card
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Google Gemini API কনফিগারেশন', style: AppTextStyles.headingMedium),
                      const SizedBox(height: 6),
                      Text(
                        'Google AI Studio (aistudio.google.com) থেকে প্রাপ্ত API Key নিচে দিন। এই চাবিটি কোডবেসে বা গিটহাবে কখনোই প্রকাশ পাবে না।',
                        style: AppTextStyles.bodyMedium,
                      ),
                      const SizedBox(height: 22),

                      // Enable/Disable Voice Switch
                      SwitchListTile.adaptive(
                        contentPadding: EdgeInsets.zero,
                        activeColor: AppColors.primary,
                        title: const Text(
                          'অ্যাপে AI ভয়েস ইনপুট চালু রাখুন',
                          style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
                        ),
                        subtitle: const Text(
                          'সার্চ, বিজ্ঞাপন পোস্ট, রিভিউ ও প্রোফাইলে মাইক্রোফোন বাটন সক্রিয় থাকবে',
                          style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                        ),
                        value: _isVoiceEnabled,
                        onChanged: isSuperAdmin
                            ? (val) => setState(() => _isVoiceEnabled = val)
                            : null,
                      ),
                      const Divider(height: 28),

                      // API Key Text Field
                      const Text(
                        'Gemini API Key',
                        style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                      ),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: _apiKeyController,
                        obscureText: _obscureKey,
                        enabled: isSuperAdmin,
                        decoration: InputDecoration(
                          hintText: 'AIzaSy...',
                          prefixIcon: const Icon(Icons.vpn_key_outlined),
                          suffixIcon: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                tooltip: _obscureKey ? 'দেখুন' : 'লুকান',
                                icon: Icon(
                                  _obscureKey
                                      ? Icons.visibility_outlined
                                      : Icons.visibility_off_outlined,
                                ),
                                onPressed: () => setState(() => _obscureKey = !_obscureKey),
                              ),
                              IconButton(
                                tooltip: 'ক্লিপবোর্ড থেকে পেস্ট করুন',
                                icon: const Icon(Icons.content_paste_rounded),
                                onPressed: isSuperAdmin ? _pasteFromClipboard : null,
                              ),
                              if (_apiKeyController.text.isNotEmpty)
                                IconButton(
                                  tooltip: 'মুছে ফেলুন',
                                  icon: const Icon(Icons.clear_rounded),
                                  onPressed: isSuperAdmin
                                      ? () => setState(() => _apiKeyController.clear())
                                      : null,
                                ),
                            ],
                          ),
                        ),
                        onChanged: (_) => setState(() {}),
                      ),
                      const SizedBox(height: 20),

                      // Model Dropdown
                      const Text(
                        'Gemini AI মডেল নির্বাচন করুন',
                        style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                      ),
                      const SizedBox(height: 8),
                      DropdownButtonFormField<String>(
                        isExpanded: true,
                        value: AiConfigService.supportedModels.any((m) => m.id == _selectedModel)
                            ? _selectedModel
                            : AiConfigService.defaultModel,
                        items: AiConfigService.supportedModels
                            .map(
                              (m) => DropdownMenuItem<String>(
                                value: m.id,
                                child: Text(
                                  m.labelBn,
                                  style: const TextStyle(fontSize: 13.5),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: isSuperAdmin
                            ? (val) {
                                if (val != null) {
                                  setState(() => _selectedModel = val);
                                }
                              }
                            : null,
                      ),

                      if (_statusBanner != null) ...[
                        const SizedBox(height: 20),
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: (_statusBanner!.success
                                    ? AppColors.success
                                    : AppColors.error)
                                .withOpacity(0.1),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: (_statusBanner!.success
                                      ? AppColors.success
                                      : AppColors.error)
                                  .withOpacity(0.4),
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                _statusBanner!.success
                                    ? Icons.check_circle_outline_rounded
                                    : Icons.error_outline_rounded,
                                color: _statusBanner!.success
                                    ? AppColors.success
                                    : AppColors.error,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  _statusBanner!.message,
                                  style: TextStyle(
                                    color: _statusBanner!.success
                                        ? AppColors.primaryDark
                                        : AppColors.error,
                                    fontWeight: FontWeight.w600,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],

                      const SizedBox(height: 28),
                      Wrap(
                        spacing: 14,
                        runSpacing: 12,
                        children: [
                          OutlinedButton.icon(
                            onPressed: _isTesting ? null : _handleTestConnection,
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(210, 48),
                            ),
                            icon: _isTesting
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(strokeWidth: 2),
                                  )
                                : const Icon(Icons.bolt_rounded),
                            label: Text(
                              _isTesting
                                  ? 'যাচাই করা হচ্ছে...'
                                  : 'কানেকশন টেস্ট করুন (Test Key)',
                            ),
                          ),
                          ConstrainedBox(
                            constraints: const BoxConstraints(minWidth: 230, maxWidth: 320),
                            child: AppButton(
                              label: 'সংরক্ষণ করুন (Save Key)',
                              icon: Icons.save_outlined,
                              isLoading: _isSaving,
                              onPressed: isSuperAdmin ? _handleSave : null,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
