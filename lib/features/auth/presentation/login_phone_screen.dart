import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../app/app_colors.dart';
import '../../../app/route_names.dart';
import '../../../core/errors/error_mapper.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/services/user_data_sync_service.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_logo.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../data/repositories/auth_repository.dart';
import 'widgets/auth_error_banner.dart';
import 'widgets/google_sign_in_button.dart';
import 'widgets/phone_input_field.dart';
import 'widgets/terms_agreement_checkbox.dart';

enum _AuthMethod { none, email, phone }

/// Clean Facebook/WhatsApp-style Sign In & Sign Up screen.
/// - Clean choice buttons: Google (1-tap Gmail) or Mobile Number (OTP) or Manual Gmail + Password.
/// - Dedicated bottom CTA to switch cleanly between "সাইন-ইন করুন" and "নতুন অ্যাকাউন্ট খুলুন (সাইন-আপ)".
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

  bool _isSignUpMode = false;
  _AuthMethod _selectedMethod = _AuthMethod.none;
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

  Future<void> _handleGoogleAuth() async {
    if (_isSignUpMode && !_termsAccepted) {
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

  Future<void> _handleEmailAuth() async {
    if (_isSignUpMode && !_termsAccepted) {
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

  Future<void> _handleSendOtp() async {
    if (!_formKey.currentState!.validate()) return;
    if (_isSignUpMode && !_termsAccepted) {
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

  Future<void> _showForgotPasswordDialog() async {
    final resetCtrl = TextEditingController(text: _emailController.text.trim());
    await showDialog(
      context: context,
      builder: (dCtx) => AlertDialog(
        title: Text(context.tr('পাসওয়ার্ড রিসেট', 'Reset Password')),
        content: TextField(
          controller: resetCtrl,
          keyboardType: TextInputType.emailAddress,
          decoration: InputDecoration(
            labelText: context.tr('আপনার ইমেইল ঠিকানা', 'Your Email Address'),
            hintText: 'example@gmail.com',
            border: const OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dCtx),
            child: Text(context.tr('বাতিল', 'Cancel')),
          ),
          FilledButton(
            onPressed: () async {
              try {
                await context.read<AuthRepository>().sendPasswordResetEmail(resetCtrl.text);
                if (dCtx.mounted) Navigator.pop(dCtx);
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(context.trRead(
                        'আপনার ইমেইলে পাসওয়ার্ড রিসেট লিংক পাঠানো হয়েছে। ইনবক্স চেক করুন।',
                        'Password reset link sent to your email. Check your inbox.',
                      )),
                      backgroundColor: AppColors.success,
                    ),
                  );
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(ErrorMapper.mapToMessage(e)),
                      backgroundColor: AppColors.error,
                    ),
                  );
                }
              }
            },
            child: Text(context.tr('লিংক পাঠান', 'Send Link')),
          ),
        ],
      ),
    );
  }

  void _toggleSignUpMode() {
    setState(() {
      _isSignUpMode = !_isSignUpMode;
      _selectedMethod = _AuthMethod.none;
      _errorMessage = null;
    });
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
    final isWide = MediaQuery.of(context).size.width > 600;

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: EdgeInsets.symmetric(
              horizontal: isWide ? 32 : 24,
              vertical: 24,
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Centered Facebook/WhatsApp-style Brand Logo & Title
                    Center(
                      child: GestureDetector(
                        onTap: _handleSecretLogoTap,
                        child: const AppLogo(size: 68),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      _isSignUpMode
                          ? context.tr('নতুন অ্যাকাউন্ট খুলুন', 'Create New Account')
                          : context.tr('সাইন-ইন করুন', 'Sign In'),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _isSignUpMode
                          ? context.tr(
                              'Google, জিমেইল অথবা মোবাইল নম্বর দিয়ে নতুন অ্যাকাউন্ট তৈরি করুন',
                              'Sign up with Google, Gmail, or your mobile number',
                            )
                          : context.tr(
                              'Google অথবা মোবাইল নম্বর বেছে নিয়ে আপনার অ্যাকাউন্টে প্রবেশ করুন',
                              'Choose Google or your mobile number to continue',
                            ),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 28),

                    if (_errorMessage != null) ...[
                      AuthErrorBanner(message: _errorMessage!),
                      const SizedBox(height: 14),
                    ],

                    // Choice 1: Google 1-Tap Sign In / Sign Up
                    GoogleSignInButton(
                      isLoading: authRepo.isGoogleLoading,
                      onPressed: _handleGoogleAuth,
                    ),
                    const SizedBox(height: 12),

                    // Choice 2: Mobile Number (OTP)
                    SizedBox(
                      height: 50,
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: _selectedMethod == _AuthMethod.phone
                              ? Colors.white
                              : AppColors.primary,
                          backgroundColor: _selectedMethod == _AuthMethod.phone
                              ? AppColors.primary
                              : Colors.white,
                          side: const BorderSide(color: AppColors.primary, width: 1.4),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        icon: const Icon(Icons.phone_android_rounded, size: 20),
                        label: Text(
                          _isSignUpMode
                              ? context.tr('মোবাইল নম্বর দিয়ে সাইন-আপ করুন', 'Sign up with Mobile Number')
                              : context.tr('মোবাইল নম্বর দিয়ে সাইন-ইন করুন', 'Sign in with Mobile Number'),
                          style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700),
                        ),
                        onPressed: () => setState(() {
                          _selectedMethod = _selectedMethod == _AuthMethod.phone
                              ? _AuthMethod.none
                              : _AuthMethod.phone;
                          _errorMessage = null;
                        }),
                      ),
                    ),
                    const SizedBox(height: 10),

                    // Choice 3: Manual Gmail + Password (if Gmail isn't on this phone)
                    TextButton.icon(
                      icon: Icon(
                        Icons.email_outlined,
                        size: 18,
                        color: _selectedMethod == _AuthMethod.email
                            ? AppColors.primary
                            : AppColors.textSecondary,
                      ),
                      label: Text(
                        _isSignUpMode
                            ? context.tr('জিমেইল ও পাসওয়ার্ড দিয়ে সাইন-আপ করুন', 'Sign up with Gmail & Password')
                            : context.tr('অন্য জিমেইল ও পাসওয়ার্ড দিয়ে সাইন-ইন করুন', 'Sign in with Gmail & Password'),
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: _selectedMethod == _AuthMethod.email
                              ? AppColors.primary
                              : AppColors.textSecondary,
                        ),
                      ),
                      onPressed: () => setState(() {
                        _selectedMethod = _selectedMethod == _AuthMethod.email
                            ? _AuthMethod.none
                            : _AuthMethod.email;
                        _errorMessage = null;
                      }),
                    ),

                    // Expanded Mobile OTP Form (only when user taps Mobile Number)
                    if (_selectedMethod == _AuthMethod.phone) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            PhoneInputField(controller: _phoneController),
                            const SizedBox(height: 12),
                            if (_isSignUpMode) ...[
                              TermsAgreementCheckbox(
                                value: _termsAccepted,
                                onChanged: (val) => setState(() => _termsAccepted = val ?? false),
                              ),
                              const SizedBox(height: 8),
                            ] else ...[
                              Align(
                                alignment: Alignment.centerRight,
                                child: TextButton(
                                  onPressed: _showForgotPasswordDialog,
                                  child: Text(
                                    context.tr('পাসওয়ার্ড ভুলে গেছেন?', 'Forgot Password?'),
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                            AppButton(
                              label: context.tr('ওটিপি (OTP) কোড পাঠান', 'Send OTP Code'),
                              isLoading: authRepo.isPhoneLoading,
                              onPressed: _handleSendOtp,
                            ),
                          ],
                        ),
                      ),
                    ],

                    // Expanded Gmail + Password Form (only when user taps Gmail & Password)
                    if (_selectedMethod == _AuthMethod.email) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (_isSignUpMode) ...[
                              AppTextField(
                                controller: _nameController,
                                label: context.tr('আপনার পূর্ণ নাম', 'Full Name'),
                                hint: context.tr('যেমন: মোঃ রফিকুল ইসলাম', 'e.g. Rafiqul Islam'),
                                prefix: const Icon(Icons.person_outline_rounded, size: 20),
                              ),
                              const SizedBox(height: 10),
                            ],
                            AppTextField(
                              controller: _emailController,
                              label: context.tr('জিমেইল / ইমেইল', 'Gmail / Email'),
                              hint: 'example@gmail.com',
                              keyboardType: TextInputType.emailAddress,
                              prefix: const Icon(Icons.email_outlined, size: 20),
                            ),
                            const SizedBox(height: 10),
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
                            ] else ...[
                              Align(
                                alignment: Alignment.centerRight,
                                child: TextButton(
                                  onPressed: _showForgotPasswordDialog,
                                  child: Text(
                                    context.tr('পাসওয়ার্ড ভুলে গেছেন?', 'Forgot Password?'),
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                            AppButton(
                              label: _isSignUpMode
                                  ? context.tr('সাইন-আপ সম্পন্ন করুন', 'Create Account')
                                  : context.tr('সাইন-ইন করুন', 'Sign In'),
                              isLoading: authRepo.isLoading &&
                                  !authRepo.isGoogleLoading &&
                                  !authRepo.isPhoneLoading,
                              onPressed: _handleEmailAuth,
                            ),
                          ],
                        ),
                      ),
                    ],

                    const SizedBox(height: 28),
                    const Divider(),
                    const SizedBox(height: 16),

                    // Facebook-style bottom CTA to switch between Sign In and Create New Account
                    Text(
                      _isSignUpMode
                          ? context.tr('আগে থেকেই আপনার অ্যাকাউন্ট আছে?', 'Already have an account?')
                          : context.tr('আপনি কি নতুন ইউজার?', 'New to ToLate?'),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      height: 46,
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.primary,
                          side: BorderSide(color: AppColors.primary.withValues(alpha: 0.6)),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: _toggleSignUpMode,
                        child: Text(
                          _isSignUpMode
                              ? context.tr('সাইন-ইন করুন', 'Sign In')
                              : context.tr('নতুন অ্যাকাউন্ট খুলুন (সাইন-আপ)', 'Create New Account (Sign Up)'),
                          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
                        ),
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
