import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../app/app_colors.dart';
import '../../../app/route_names.dart';
import '../../../core/errors/error_mapper.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/services/user_data_sync_service.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../data/repositories/auth_repository.dart';
import 'widgets/auth_divider.dart';
import 'widgets/auth_error_banner.dart';
import 'widgets/auth_header.dart';
import 'widgets/google_sign_in_button.dart';
import 'widgets/phone_input_field.dart';
import 'widgets/terms_agreement_checkbox.dart';

/// Play Store-standard Authentication screen with clear Sign In vs Sign Up tabs,
/// supporting Email + Password, Google Sign-In, and optional Phone OTP.
class LoginPhoneScreen extends StatefulWidget {
  const LoginPhoneScreen({super.key});

  @override
  State<LoginPhoneScreen> createState() => _LoginPhoneScreenState();
}

class _LoginPhoneScreenState extends State<LoginPhoneScreen> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  bool _isSignUpMode = false; // false = Sign In (লগইন), true = Sign Up (নতুন অ্যাকাউন্ট)
  bool _showPhoneOtpSection = false;
  bool _obscurePassword = true;
  bool _termsAccepted = true;
  String? _errorMessage;
  int _secretAdminTapCount = 0;
  DateTime? _lastSecretTapTime;

  void _handleSecretLogoTap() {
    final now = DateTime.now();
    if (_lastSecretTapTime == null ||
        now.difference(_lastSecretTapTime!) > const Duration(seconds: 2)) {
      _secretAdminTapCount = 1;
    } else {
      _secretAdminTapCount++;
    }
    _lastSecretTapTime = now;

    if (_secretAdminTapCount >= 5) {
      _secretAdminTapCount = 0;
      context.push(RouteNames.adminLogin);
    }
  }

  Future<void> _handleEmailAuth() async {
    if (!_termsAccepted) {
      setState(() => _errorMessage = context.trRead(
            'অনুগ্রহ করে সেবা শর্তাবলীতে সম্মতি জানান।',
            'Please accept the Terms of Service.',
          ));
      return;
    }

    setState(() => _errorMessage = null);
    final authRepo = context.read<AuthRepository>();

    try {
      final user = _isSignUpMode
          ? await authRepo.signUpWithEmail(
              displayName: _nameController.text,
              email: _emailController.text,
              password: _passwordController.text,
            )
          : await authRepo.signInWithEmail(
              email: _emailController.text,
              password: _passwordController.text,
            );
      if (!mounted) return;
      await UserDataSyncService.syncAfterLogin(context);
      if (!mounted) return;
      if (_isSignUpMode) {
        context.go(RouteNames.roleSelection);
      } else if (user.roles.isNotEmpty) {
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

  Future<void> _handleGoogleSignIn() async {
    if (!_termsAccepted) {
      setState(() => _errorMessage = context.trRead(
            'অনুগ্রহ করে সেবা শর্তাবলীতে সম্মতি জানান।',
            'Please accept the Terms of Service.',
          ));
      return;
    }

    setState(() => _errorMessage = null);
    final authRepo = context.read<AuthRepository>();

    try {
      final user = await authRepo.signInWithGoogle();
      if (user != null && mounted) {
        await UserDataSyncService.syncAfterLogin(context);
        if (!mounted) return;
        if (!_isSignUpMode &&
            user.roles.isNotEmpty &&
            user.displayName != null &&
            user.displayName != 'ইউজার') {
          context.go(RouteNames.home);
        } else {
          context.go(RouteNames.roleSelection);
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() => _errorMessage = ErrorMapper.mapToMessage(e));
      }
    }
  }

  Future<void> _handleSendOtp() async {
    if (!_formKey.currentState!.validate()) return;
    if (!_termsAccepted) {
      setState(() => _errorMessage = context.trRead(
            'অনুগ্রহ করে সেবা শর্তাবলীতে সম্মতি জানান।',
            'Please accept the Terms of Service.',
          ));
      return;
    }

    setState(() => _errorMessage = null);
    final authRepo = context.read<AuthRepository>();

    try {
      await authRepo.requestOtp(_phoneController.text.trim());
      if (mounted) {
        context.push(RouteNames.otpVerify);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _errorMessage = ErrorMapper.mapToMessage(e));
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final authRepo = context.watch<AuthRepository>();
    final screenWidth = MediaQuery.of(context).size.width;
    final isWide = screenWidth > 600;

    return Scaffold(
      backgroundColor: isWide ? const Color(0xFFF3F4F6) : Colors.white,
      appBar: AppBar(
        title: Text(
          _isSignUpMode
              ? context.tr('নতুন অ্যাকাউন্ট (সাইন আপ)', 'Create Account (Sign Up)')
              : context.tr('সাইন ইন (লগইন)', 'Sign In'),
        ),
        elevation: 0,
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: EdgeInsets.symmetric(
              horizontal: isWide ? 24.0 : 20.0,
              vertical: isWide ? 32.0 : 12.0,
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
                            color: Colors.black.withValues(alpha: 0.05),
                            blurRadius: 20,
                            offset: const Offset(0, 6),
                          ),
                        ]
                      : null,
                ),
                padding: EdgeInsets.all(isWide ? 32.0 : 4.0),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      GestureDetector(
                        onTap: _handleSecretLogoTap,
                        child: const AuthHeader(),
                      ),
                      const SizedBox(height: 18),

                      // Standard Sign In vs Sign Up Segmented Switcher
                      Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: _AuthModeTab(
                                label: context.tr('সাইন ইন (লগইন)', 'Sign In'),
                                selected: !_isSignUpMode,
                                onTap: () => setState(() {
                                  _isSignUpMode = false;
                                  _errorMessage = null;
                                }),
                              ),
                            ),
                            Expanded(
                              child: _AuthModeTab(
                                label: context.tr('সাইন আপ (নতুন)', 'Sign Up'),
                                selected: _isSignUpMode,
                                onTap: () => setState(() {
                                  _isSignUpMode = true;
                                  _errorMessage = null;
                                }),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),

                      // Google One-Tap Sign In / Sign Up
                      GoogleSignInButton(
                        isLoading: authRepo.isGoogleLoading,
                        onPressed: _handleGoogleSignIn,
                      ),
                      const SizedBox(height: 16),

                      const AuthDivider(),
                      const SizedBox(height: 16),

                      // Email & Password Section (works across all phones for free!)
                      if (_isSignUpMode) ...[
                        AppTextField(
                          controller: _nameController,
                          label: context.tr('আপনার পূর্ণ নাম', 'Full Name'),
                          hint: context.tr('যেমন: মোঃ রফিকুল ইসলাম', 'e.g. Rafiqul Islam'),
                          prefix: const Icon(Icons.person_outline_rounded, size: 20),
                        ),
                        const SizedBox(height: 12),
                      ],
                      AppTextField(
                        controller: _emailController,
                        label: context.tr('ইমেইল ঠিকানা', 'Email Address'),
                        hint: 'example@gmail.com',
                        keyboardType: TextInputType.emailAddress,
                        prefix: const Icon(Icons.email_outlined, size: 20),
                      ),
                      const SizedBox(height: 12),
                      AppTextField(
                        controller: _passwordController,
                        label: context.tr('পাসওয়ার্ড', 'Password'),
                        hint: context.tr('কমপক্ষে ৬ অক্ষর', 'At least 6 characters'),
                        obscureText: _obscurePassword,
                        prefix: const Icon(Icons.lock_outline_rounded, size: 20),
                        suffix: IconButton(
                          icon: Icon(
                            _obscurePassword ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                            size: 20,
                            color: AppColors.textMuted,
                          ),
                          onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                        ),
                      ),
                      const SizedBox(height: 12),

                      if (_isSignUpMode) ...[
                        TermsAgreementCheckbox(
                          value: _termsAccepted,
                          onChanged: (val) => setState(() => _termsAccepted = val ?? false),
                        ),
                        const SizedBox(height: 8),
                      ],

                      if (_errorMessage != null) ...[
                        AuthErrorBanner(message: _errorMessage!),
                        const SizedBox(height: 12),
                      ],

                      AppButton(
                        label: _isSignUpMode
                            ? context.tr('নতুন অ্যাকাউন্ট খুলুন', 'Create Account')
                            : context.tr('সাইন ইন করুন', 'Sign In'),
                        isLoading: authRepo.isLoading && !authRepo.isGoogleLoading && !authRepo.isPhoneLoading,
                        onPressed: _handleEmailAuth,
                      ),
                      const SizedBox(height: 12),

                      // Toggle prompt between Sign In and Sign Up
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            _isSignUpMode
                                ? context.tr('আগেই অ্যাকাউন্ট আছে? ', 'Already have an account? ')
                                : context.tr('অ্যাকাউন্ট নেই? ', "Don't have an account? "),
                            style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
                          ),
                          GestureDetector(
                            onTap: () => setState(() {
                              _isSignUpMode = !_isSignUpMode;
                              _errorMessage = null;
                            }),
                            child: Text(
                              _isSignUpMode
                                  ? context.tr('সাইন ইন করুন', 'Sign In')
                                  : context.tr('সাইন আপ করুন', 'Sign Up'),
                              style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w800,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 14),
                      // Optional Mobile OTP Section
                      TextButton.icon(
                        icon: Icon(
                          _showPhoneOtpSection ? Icons.expand_less : Icons.sms_outlined,
                          size: 18,
                          color: AppColors.textSecondary,
                        ),
                        label: Text(
                          context.tr('অথবা মোবাইল নম্বর (OTP) দিয়ে প্রবেশ করুন', 'Or continue with Mobile OTP'),
                          style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
                        ),
                        onPressed: () => setState(() => _showPhoneOtpSection = !_showPhoneOtpSection),
                      ),
                      if (_showPhoneOtpSection) ...[
                        const SizedBox(height: 8),
                        PhoneInputField(controller: _phoneController),
                        const SizedBox(height: 12),
                        AppButton(
                          label: context.tr('ওটিপি কোড পাঠান', 'Send OTP Code'),
                          isOutlined: true,
                          isLoading: authRepo.isPhoneLoading,
                          onPressed: _handleSendOtp,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AuthModeTab extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _AuthModeTab({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: selected ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(9),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.06),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
            color: selected ? AppColors.primary : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}
