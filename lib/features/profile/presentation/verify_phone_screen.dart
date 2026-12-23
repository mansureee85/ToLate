import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../app/app_colors.dart';
import '../../../app/app_text_styles.dart';
import '../../../core/errors/error_mapper.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../data/repositories/auth_repository.dart';

/// Dedicated Phone OTP Verification Screen for already-logged-in users
/// (e.g. Google Sign-In users who want to verify their mobile number).
class VerifyPhoneScreen extends StatefulWidget {
  const VerifyPhoneScreen({super.key});

  @override
  State<VerifyPhoneScreen> createState() => _VerifyPhoneScreenState();
}

class _VerifyPhoneScreenState extends State<VerifyPhoneScreen> {
  final TextEditingController _phoneCtrl = TextEditingController();
  final TextEditingController _otpCtrl = TextEditingController();

  bool _otpSent = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    final existingPhone = context.read<AuthRepository>().currentUser?.phoneNumber;
    if (existingPhone != null && existingPhone.isNotEmpty) {
      _phoneCtrl.text = existingPhone;
    }
  }

  @override
  void dispose() {
    _phoneCtrl.dispose();
    _otpCtrl.dispose();
    super.dispose();
  }

  Future<void> _sendOtp() async {
    setState(() => _errorMessage = null);
    final authRepo = context.read<AuthRepository>();
    final cleanedPhone = _phoneCtrl.text.replaceAll(RegExp(r'[^0-9+]'), '');
    try {
      await authRepo.requestOtp(cleanedPhone);
      if (mounted) {
        setState(() => _otpSent = true);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(context.trRead(
              'আপনার মোবাইল নম্বরে ৬ ডিজিটের OTP কোড পাঠানো হয়েছে।',
              'A 6-digit OTP code has been sent to your mobile number.',
            )),
            backgroundColor: AppColors.primary,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        final raw = e.toString().toLowerCase();
        if (raw.contains('region') || raw.contains('operation-not-allowed') || raw.contains('operation is not allowed')) {
          setState(() => _errorMessage = context.trRead(
                'বাংলাদেশ (+880) রিজিয়নের জন্য Firebase Phone SMS এখনো চালু করা হয়নি। Firebase Console → Authentication → Settings → SMS Region Policy থেকে Bangladesh (+880) চালু করুন।',
                'Firebase Phone SMS is not enabled for Bangladesh (+880) yet. Enable Bangladesh (+880) in Firebase Console → Authentication → Settings → SMS Region Policy.',
              ));
        } else {
          setState(() => _errorMessage = ErrorMapper.mapToMessage(e));
        }
      }
    }
  }

  Future<void> _verifyOtp() async {
    setState(() => _errorMessage = null);
    final authRepo = context.read<AuthRepository>();
    try {
      await authRepo.verifyAndLinkPhoneOtp(_otpCtrl.text.trim());
      if (mounted) {
        final msg = context.trRead(
          'আপনার মোবাইল নম্বর সফলভাবে OTP যাচাই হয়েছে!',
          'Your mobile number has been verified via OTP!',
        );
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(msg),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _errorMessage = ErrorMapper.mapToMessage(e));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final authRepo = context.watch<AuthRepository>();

    return Scaffold(
      appBar: AppBar(title: Text(context.tr('ফোন নম্বর OTP ভেরিফিকেশন', 'Phone OTP Verification'))),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.primaryLight.withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.sms_outlined, color: AppColors.primary, size: 28),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        context.tr(
                          'আপনার বাংলাদেশি মোবাইল নম্বর OTP দিয়ে যাচাই করলে প্রোফাইলে "ফোন OTP যাচাইকৃত" ব্যাজ যুক্ত হবে।',
                          'Verifying your Bangladesh mobile number via OTP adds the "Phone OTP Verified" badge to your profile.',
                        ),
                        style: const TextStyle(fontSize: 13, color: AppColors.textPrimary),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              if (!_otpSent) ...[
                Text(context.tr('ধাপ ১: মোবাইল নম্বর লিখুন', 'Step 1: Enter Mobile Number'), style: AppTextStyles.headingSmall),
                const SizedBox(height: 12),
                AppTextField(
                  controller: _phoneCtrl,
                  label: context.tr('বাংলাদেশি মোবাইল নম্বর', 'Bangladesh Mobile Number'),
                  hint: '017XXXXXXXX',
                  keyboardType: TextInputType.phone,
                ),
                if (_errorMessage != null) ...[
                  const SizedBox(height: 10),
                  Text(_errorMessage!, style: const TextStyle(color: AppColors.error, fontSize: 13)),
                ],
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: AppButton(
                    label: context.tr('OTP কোড পাঠান', 'Send OTP Code'),
                    isLoading: authRepo.isPhoneLoading,
                    onPressed: authRepo.isPhoneLoading ? null : _sendOtp,
                  ),
                ),
              ] else ...[
                Text(context.tr('ধাপ ২: ৬ ডিজিটের OTP কোড দিন', 'Step 2: Enter 6-Digit OTP Code'), style: AppTextStyles.headingSmall),
                const SizedBox(height: 6),
                Text(
                  context.tr(
                    '${authRepo.pendingPhoneNumber ?? _phoneCtrl.text.trim()} নম্বরে পাঠানো কোডটি নিচে লিখুন:',
                    'Enter the code sent to ${authRepo.pendingPhoneNumber ?? _phoneCtrl.text.trim()}:',
                  ),
                  style: AppTextStyles.bodySmall,
                ),
                const SizedBox(height: 14),
                AppTextField(
                  controller: _otpCtrl,
                  label: context.tr('৬ ডিজিটের OTP কোড', '6-Digit OTP Code'),
                  hint: '123456',
                  keyboardType: TextInputType.number,
                ),
                if (_errorMessage != null) ...[
                  const SizedBox(height: 10),
                  Text(_errorMessage!, style: const TextStyle(color: AppColors.error, fontSize: 13)),
                ],
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: AppButton(
                    label: context.tr('যাচাই সম্পন্ন করুন', 'Complete Verification'),
                    isLoading: authRepo.isPhoneLoading,
                    onPressed: authRepo.isPhoneLoading ? null : _verifyOtp,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    TextButton(
                      onPressed: () => setState(() {
                        _otpSent = false;
                        _otpCtrl.clear();
                        _errorMessage = null;
                      }),
                      child: Text(context.tr('নম্বর পরিবর্তন করুন', 'Change Number')),
                    ),
                    TextButton(
                      onPressed: authRepo.canResendOtp ? _sendOtp : null,
                      child: Text(
                        authRepo.canResendOtp
                            ? context.tr('পুনরায় কোড পাঠান', 'Resend Code')
                            : context.tr(
                                'অপেক্ষা করুন (${authRepo.resendCooldownRemainingSeconds}s)',
                                'Wait (${authRepo.resendCooldownRemainingSeconds}s)',
                              ),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
