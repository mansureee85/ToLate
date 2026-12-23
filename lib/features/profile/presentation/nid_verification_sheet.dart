import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../app/app_colors.dart';
import '../../../app/app_text_styles.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/media/media_picker.dart';
import '../../../core/services/ai_config_service.dart';
import '../../../core/services/gemini_nid_verification_service.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_labeled_field.dart';
import '../../../data/repositories/auth_repository.dart';

/// Bottom sheet for instant Gemini Vision NID verification.
class NidVerificationSheet extends StatefulWidget {
  const NidVerificationSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const NidVerificationSheet(),
    );
  }

  @override
  State<NidVerificationSheet> createState() => _NidVerificationSheetState();
}

class _NidVerificationSheetState extends State<NidVerificationSheet> {
  final TextEditingController _nidCtrl = TextEditingController();
  final MediaPicker _mediaPicker = getPlatformMediaPicker();

  Uint8List? _nidImageBytes;
  String _nidMimeType = 'image/jpeg';
  bool _isVerifying = false;
  String? _statusMessage;
  bool _isError = false;

  @override
  void dispose() {
    _nidCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickNidImage(MediaSourceType source) async {
    try {
      final picked = await _mediaPicker.pickImage(
        source: source,
        maxWidth: 1400,
        maxHeight: 1000,
        imageQuality: 85,
      );
      if (picked != null && mounted) {
        setState(() {
          _nidImageBytes = picked.bytes;
          _nidMimeType = picked.mimeType;
          _statusMessage = null;
          _isError = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _statusMessage = context.trRead(
            'ছবি বাছাই করতে সমস্যা হয়েছে: $e',
            'Failed to pick photo: $e',
          );
          _isError = true;
        });
      }
    }
  }

  Future<void> _verifyWithGemini() async {
    final nidText = _nidCtrl.text.trim();
    if (_nidImageBytes == null) {
      setState(() {
        _statusMessage = context.trRead(
          'অনুগ্রহ করে আপনার NID কার্ডের সামনের অংশের স্পষ্ট ছবি দিন।',
          'Please attach a clear photo of the front of your NID card.',
        );
        _isError = true;
      });
      return;
    }

    final aiConfig = context.read<AiConfigService>();
    final authRepo = context.read<AuthRepository>();
    final user = authRepo.currentUser;

    setState(() {
      _isVerifying = true;
      _statusMessage = null;
      _isError = false;
    });

    final result = await GeminiNidVerificationService.verifyNidCard(
      aiConfig: aiConfig,
      imageBytes: _nidImageBytes!,
      mimeType: _nidMimeType,
      enteredNidNumber: nidText,
      profileDisplayName: user?.displayName,
    );

    if (!mounted) return;

    if (result.isVerified) {
      final verifiedNumber = (result.extractedNidNumber ?? nidText).trim();
      await authRepo.markNidVerified(nidNumber: verifiedNumber);
      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(result.messageBn),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } else {
      setState(() {
        _isVerifying = false;
        _statusMessage = result.messageBn;
        _isError = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(
        20,
        16,
        20,
        MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.verified_user_rounded, color: AppColors.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    context.tr('তাৎক্ষণিক NID ভেরিফিকেশন', 'Instant NID Verification'),
                    style: AppTextStyles.headingSmall,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.primaryLight.withValues(alpha: 0.45),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  const Icon(Icons.lock_outline_rounded, size: 18, color: AppColors.primary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      context.tr(
                        'গোপনীয়তা সুরক্ষিত: আপনার NID ছবি কোথাও সংরক্ষণ করা হবে না—শুধু তাৎক্ষণিক যাচাই করে প্রোফাইলে ভেরিফাইড ব্যাজ দেওয়া হবে।',
                        'Privacy protected: Your NID image is never saved anywhere—it is only verified instantly to grant your verified badge.',
                      ),
                      style: const TextStyle(fontSize: 11.5, color: AppColors.textPrimary),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            AppLabeledField(
              label: context.tr(
                'NID নম্বর (ঐচ্ছিক — ছবি থেকেই অটো পড়া হবে)',
                'NID Number (Optional — auto-read from photo)',
              ),
              child: TextField(
                controller: _nidCtrl,
                keyboardType: TextInputType.number,
                decoration: AppLabeledField.decoration(
                  hint: context.tr('খালি রাখলেও চলবে, বা ১০/১৩/১৭ ডিজিট লিখুন', 'Leave blank or enter 10/13/17 digits'),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              context.tr('NID কার্ডের সামনের অংশের স্পষ্ট ছবি:', 'Clear photo of NID card front:'),
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
            ),
            const SizedBox(height: 8),
            if (_nidImageBytes != null) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.memory(
                  _nidImageBytes!,
                  height: 160,
                  width: double.infinity,
                  fit: BoxFit.cover,
                ),
              ),
              const SizedBox(height: 8),
            ],
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.camera_alt_outlined, size: 18),
                    label: Text(context.tr('ক্যামেরা', 'Camera')),
                    onPressed: _isVerifying
                        ? null
                        : () => _pickNidImage(MediaSourceType.camera),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.photo_library_outlined, size: 18),
                    label: Text(context.tr('গ্যালারি', 'Gallery')),
                    onPressed: _isVerifying
                        ? null
                        : () => _pickNidImage(MediaSourceType.gallery),
                  ),
                ),
              ],
            ),
            if (_statusMessage != null) ...[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: _isError ? Colors.red.shade50 : AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  _statusMessage!,
                  style: TextStyle(
                    fontSize: 12.5,
                    color: _isError ? AppColors.error : AppColors.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: AppButton(
                label: _isVerifying
                    ? context.tr('যাচাই করা হচ্ছে...', 'Verifying...')
                    : context.tr('NID যাচাই করুন', 'Verify NID'),
                isLoading: _isVerifying,
                onPressed: _isVerifying ? null : _verifyWithGemini,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
