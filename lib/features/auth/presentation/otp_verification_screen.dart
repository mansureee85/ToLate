import 'dart:async';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../app/app_colors.dart';
import '../../../app/app_text_styles.dart';
import '../../../app/route_names.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/errors/error_mapper.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/services/user_data_sync_service.dart';
import '../../../core/validation/phone_validator.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../data/repositories/auth_repository.dart';
import 'widgets/auth_error_banner.dart';

class OtpVerificationScreen extends StatefulWidget {
  const OtpVerificationScreen({super.key});

  @override
  State<OtpVerificationScreen> createState() => _OtpVerificationScreenState();
}

class _OtpVerificationScreenState extends State<OtpVerificationScreen> {
  final TextEditingController _otpController = TextEditingController();
  Timer? _countdownTimer;
  int _secondsRemaining = AppConstants.otpResendCooldownSeconds;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _startCooldown();
  }

  void _startCooldown() {
    _countdownTimer?.cancel();
    setState(() => _secondsRemaining = AppConstants.otpResendCooldownSeconds);
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_secondsRemaining > 0) {
        setState(() => _secondsRemaining--);
      } else {
        timer.cancel();
      }
    });
  }

  Future<void> _handleVerify() async {
    final code = _otpController.text.trim();
    if (code.length != AppConstants.otpLength) {
      setState(() => _errorMessage = context.trRead(
            '৬ ডিজিটের সঠিক ওটিপি (OTP) কোড দিন।',
            'Please enter a valid 6-digit OTP code.',
          ));
      return;
    }

    setState(() => _errorMessage = null);
    final authRepo = context.read<AuthRepository>();

    try {
      final user = await authRepo.verifyOtp(code);
      if (!mounted) return;
      await UserDataSyncService.syncAfterLogin(context);
      if (!mounted) return;
      if (user.displayName != null &&
          user.displayName!.trim().isNotEmpty &&
          user.displayName != 'ইউজার' &&
          user.roles.isNotEmpty) {
        context.go(RouteNames.home);
      } else {
        context.go(RouteNames.roleSelection);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _errorMessage = ErrorMapper.mapToMessage(e));
      }
    }
  }

  Future<void> _handleResend() async {
    final authRepo = context.read<AuthRepository>();
    if (_secondsRemaining > 0 || authRepo.pendingPhoneNumber == null) return;

    try {
      await authRepo.requestOtp(authRepo.pendingPhoneNumber!);
      _startCooldown();
    } catch (e) {
      if (mounted) {
        setState(() => _errorMessage = ErrorMapper.mapToMessage(e));
      }
    }
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _otpController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final authRepo = context.watch<AuthRepository>();
    final phone = authRepo.pendingPhoneNumber ?? '';
    final screenWidth = MediaQuery.of(context).size.width;
    final isWide = screenWidth > 600;

    return Scaffold(
      backgroundColor: isWide ? const Color(0xFFF3F4F6) : Colors.white,
      appBar: AppBar(
        title: Text(context.tr('ওটিপি ভেরিফিকেশন', 'OTP Verification')),
        elevation: 0,
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: EdgeInsets.symmetric(
              horizontal: isWide ? 24.0 : 20.0,
              vertical: isWide ? 36.0 : 16.0,
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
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
                padding: EdgeInsets.all(isWide ? 32.0 : 8.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.primaryLight,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.mark_email_read_outlined, color: AppColors.primary, size: 26),
                          const SizedBox(width: 8),
                          Text(
                            context.tr('নিরাপদ ওটিপি যাচাইকরণ', 'Secure OTP Verification'),
                            style: const TextStyle(
                              color: AppColors.primary,
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      context.tr('ভেরিফিকেশন কোড লিখুন', 'Enter Verification Code'),
                      style: AppTextStyles.headingMedium,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      context.tr(
                        '${PhoneValidator.formatForDisplay(phone)} নম্বরে প্রেরিত ৬ ডিজিটের কোডটি লিখুন।',
                        'Enter the 6-digit code sent to ${PhoneValidator.formatForDisplay(phone)}.',
                      ),
                      style: AppTextStyles.bodyMedium,
                    ),
                    const SizedBox(height: 24),
                    AppTextField(
                      controller: _otpController,
                      label: context.tr('ওটিপি কোড (OTP)', 'OTP Code'),
                      hint: context.tr('৬ ডিজিটের কোড লিখুন', 'Enter 6-digit code'),
                      keyboardType: TextInputType.number,
                    ),
                    if (_errorMessage != null) ...[
                      const SizedBox(height: 14),
                      AuthErrorBanner(message: _errorMessage!),
                    ],
                    const SizedBox(height: 24),
                    AppButton(
                      label: context.tr('যাচাই করুন', 'Verify & Continue'),
                      isLoading: authRepo.isLoading,
                      onPressed: _handleVerify,
                    ),
                    const SizedBox(height: 20),
                    Center(
                      child: _secondsRemaining > 0
                          ? Text(
                              context.tr(
                                'পুনরায় কোড পাঠাতে অপেক্ষা করুন: $_secondsRemaining সেকেন্ড',
                                'Resend code in $_secondsRemaining seconds',
                              ),
                              style: AppTextStyles.bodySmall,
                            )
                          : TextButton(
                              onPressed: _handleResend,
                              child: Text(context.tr('কোড পাননি? পুনরায় কোড পাঠান', 'Didn\'t receive code? Resend')),
                            ),
                    ),
                    const SizedBox(height: 24),
                    // Legal transparency disclaimer
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceVariant,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.info_outline, size: 18, color: AppColors.textMuted),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              context.tr(
                                'তথ্য সতর্কতা: ওটিপি ভেরিফিকেশন কেবল ফোন নম্বরের নিয়ন্ত্রণ প্রমাণ করে, এটি জাতীয় পরিচয় বা প্রপার্টি মালিকানার কোনো আইনগত নিশ্চয়তা দেয় না।',
                                'Note: OTP verification only confirms control of your phone number and does not guarantee legal property ownership.',
                              ),
                              style: AppTextStyles.bodySmall.copyWith(color: AppColors.textSecondary),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
