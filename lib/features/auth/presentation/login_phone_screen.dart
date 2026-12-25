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
    final topPadding = MediaQuery.of(context).padding.top;

    return Scaffold(
      backgroundColor: const Color(0xFFF3F6F9),
      body: SingleChildScrollView(
        child: Column(
          children: [
            // Premium Emerald Curved Brand Hero Header
            Container(
              width: double.infinity,
              padding: EdgeInsets.fromLTRB(24, topPadding + 28, 24, 58),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Color(0xFF064E3B),
                    Color(0xFF0D7A5F),
                    Color(0xFF149E7A),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.vertical(
                  bottom: Radius.circular(36),
                ),
              ),
              child: Column(
                children: [
                  GestureDetector(
                    onTap: _handleSecretLogoTap,
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(22),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.18),
                            blurRadius: 18,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: const AppLogo(size: 56, showShadow: false),
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'ToLate',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 28,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.4,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    context.tr(
                      'বাসা ভাড়া, মেস ও পারিবারিক হিসাব — এক অ্যাপে',
                      'Rent, Mess & Family Finance — All in One App',
                    ),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.88),
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),

            // Overlapping Elevated White Auth Card
            Transform.translate(
              offset: const Offset(0, -34),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: isWide ? 24 : 18),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Container(
                            padding: const EdgeInsets.fromLTRB(20, 22, 20, 22),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(24),
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(0xFF0F172A).withValues(alpha: 0.08),
                                  blurRadius: 24,
                                  offset: const Offset(0, 10),
                                ),
                              ],
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                // Clean Segmented Pill Toggle: Sign In | Sign Up
                                Container(
                                  padding: const EdgeInsets.all(4),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF1F5F9),
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: GestureDetector(
                                          onTap: () {
                                            if (_isSignUpMode) _toggleSignUpMode();
                                          },
                                          child: AnimatedContainer(
                                            duration: const Duration(milliseconds: 200),
                                            padding: const EdgeInsets.symmetric(vertical: 10),
                                            decoration: BoxDecoration(
                                              color: !_isSignUpMode ? Colors.white : Colors.transparent,
                                              borderRadius: BorderRadius.circular(10),
                                              boxShadow: !_isSignUpMode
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
                                              context.tr('সাইন-ইন করুন', 'Sign In'),
                                              textAlign: TextAlign.center,
                                              style: TextStyle(
                                                fontSize: 14,
                                                fontWeight: FontWeight.w800,
                                                color: !_isSignUpMode
                                                    ? AppColors.primary
                                                    : AppColors.textSecondary,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                      Expanded(
                                        child: GestureDetector(
                                          onTap: () {
                                            if (!_isSignUpMode) _toggleSignUpMode();
                                          },
                                          child: AnimatedContainer(
                                            duration: const Duration(milliseconds: 200),
                                            padding: const EdgeInsets.symmetric(vertical: 10),
                                            decoration: BoxDecoration(
                                              color: _isSignUpMode ? Colors.white : Colors.transparent,
                                              borderRadius: BorderRadius.circular(10),
                                              boxShadow: _isSignUpMode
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
                                              context.tr('নতুন অ্যাকাউন্ট', 'Sign Up'),
                                              textAlign: TextAlign.center,
                                              style: TextStyle(
                                                fontSize: 14,
                                                fontWeight: FontWeight.w800,
                                                color: _isSignUpMode
                                                    ? AppColors.primary
                                                    : AppColors.textSecondary,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 18),

                                Text(
                                  _isSignUpMode
                                      ? context.tr(
                                          'পছন্দের মাধ্যম বেছে নিয়ে নতুন অ্যাকাউন্ট খুলুন',
                                          'Choose a method to create your account',
                                        )
                                      : context.tr(
                                          'আপনার পছন্দের মাধ্যম বেছে নিয়ে প্রবেশ করুন',
                                          'Choose your preferred sign-in method',
                                        ),
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                                const SizedBox(height: 18),

                                if (_errorMessage != null) ...[
                                  AuthErrorBanner(message: _errorMessage!),
                                  const SizedBox(height: 14),
                                ],

                                // Option 1: Official Google 1-Tap Sign In / Sign Up
                                GoogleSignInButton(
                                  isLoading: authRepo.isGoogleLoading,
                                  label: _isSignUpMode
                                      ? context.tr('Google দিয়ে সাইন-আপ করুন', 'Sign up with Google')
                                      : context.tr('Google দিয়ে সাইন-ইন করুন', 'Sign in with Google'),
                                  onPressed: _handleGoogleAuth,
                                ),
                                const SizedBox(height: 12),

                                // Option 2: Primary Solid Mobile Number (OTP) Button
                                SizedBox(
                                  height: 52,
                                  child: ElevatedButton.icon(
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: AppColors.primary,
                                      foregroundColor: Colors.white,
                                      elevation: _selectedMethod == _AuthMethod.phone ? 0 : 2,
                                      shadowColor: AppColors.primary.withValues(alpha: 0.35),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(14),
                                      ),
                                    ),
                                    icon: const Icon(Icons.phone_android_rounded, size: 20),
                                    label: Text(
                                      _isSignUpMode
                                          ? context.tr('মোবাইল নম্বর দিয়ে সাইন-আপ', 'Sign up with Mobile')
                                          : context.tr('মোবাইল নম্বর দিয়ে সাইন-ইন', 'Sign in with Mobile'),
                                      style: const TextStyle(
                                        fontSize: 14.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    onPressed: () => setState(() {
                                      _selectedMethod = _selectedMethod == _AuthMethod.phone
                                          ? _AuthMethod.none
                                          : _AuthMethod.phone;
                                      _errorMessage = null;
                                    }),
                                  ),
                                ),

                                // Smoothly expanded Mobile OTP Form
                                AnimatedSize(
                                  duration: const Duration(milliseconds: 220),
                                  curve: Curves.easeInOut,
                                  child: _selectedMethod == _AuthMethod.phone
                                      ? Container(
                                          margin: const EdgeInsets.only(top: 14),
                                          padding: const EdgeInsets.all(14),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFF8FAFC),
                                            borderRadius: BorderRadius.circular(14),
                                            border: Border.all(
                                              color: AppColors.primary.withValues(alpha: 0.25),
                                            ),
                                          ),
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.stretch,
                                            children: [
                                              PhoneInputField(controller: _phoneController),
                                              const SizedBox(height: 12),
                                              if (_isSignUpMode) ...[
                                                TermsAgreementCheckbox(
                                                  value: _termsAccepted,
                                                  onChanged: (val) =>
                                                      setState(() => _termsAccepted = val ?? false),
                                                ),
                                                const SizedBox(height: 8),
                                              ],
                                              AppButton(
                                                label: context.tr('ওটিপি (OTP) কোড পাঠান', 'Send OTP Code'),
                                                isLoading: authRepo.isPhoneLoading,
                                                onPressed: _handleSendOtp,
                                              ),
                                            ],
                                          ),
                                        )
                                      : const SizedBox.shrink(),
                                ),

                                const SizedBox(height: 16),
                                Row(
                                  children: [
                                    Expanded(child: Divider(color: Colors.grey.shade300)),
                                    Padding(
                                      padding: const EdgeInsets.symmetric(horizontal: 12),
                                      child: Text(
                                        context.tr('অথবা', 'OR'),
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: Colors.grey.shade500,
                                        ),
                                      ),
                                    ),
                                    Expanded(child: Divider(color: Colors.grey.shade300)),
                                  ],
                                ),
                                const SizedBox(height: 14),

                                // Option 3: Clean Single-Line Gmail & Password Pill Button
                                SizedBox(
                                  height: 48,
                                  child: OutlinedButton.icon(
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: _selectedMethod == _AuthMethod.email
                                          ? AppColors.primary
                                          : AppColors.textPrimary,
                                      backgroundColor: _selectedMethod == _AuthMethod.email
                                          ? AppColors.primaryLight.withValues(alpha: 0.5)
                                          : const Color(0xFFF8FAFC),
                                      side: BorderSide(
                                        color: _selectedMethod == _AuthMethod.email
                                            ? AppColors.primary
                                            : Colors.grey.shade300,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(14),
                                      ),
                                    ),
                                    icon: const Icon(Icons.email_outlined, size: 19),
                                    label: Text(
                                      _isSignUpMode
                                          ? context.tr('জিমেইল ও পাসওয়ার্ড দিয়ে খুলুন', 'Sign up with Email')
                                          : context.tr('জিমেইল ও পাসওয়ার্ড দিয়ে প্রবেশ', 'Sign in with Email'),
                                      style: const TextStyle(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    onPressed: () => setState(() {
                                      _selectedMethod = _selectedMethod == _AuthMethod.email
                                          ? _AuthMethod.none
                                          : _AuthMethod.email;
                                      _errorMessage = null;
                                    }),
                                  ),
                                ),

                                // Smoothly expanded Gmail + Password Form
                                AnimatedSize(
                                  duration: const Duration(milliseconds: 220),
                                  curve: Curves.easeInOut,
                                  child: _selectedMethod == _AuthMethod.email
                                      ? Container(
                                          margin: const EdgeInsets.only(top: 14),
                                          padding: const EdgeInsets.all(14),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFF8FAFC),
                                            borderRadius: BorderRadius.circular(14),
                                            border: Border.all(
                                              color: AppColors.primary.withValues(alpha: 0.25),
                                            ),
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
                                                    _obscurePassword
                                                        ? Icons.visibility_off_outlined
                                                        : Icons.visibility_outlined,
                                                    size: 20,
                                                    color: AppColors.textMuted,
                                                  ),
                                                  onPressed: () => setState(
                                                    () => _obscurePassword = !_obscurePassword,
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(height: 10),
                                              if (_isSignUpMode) ...[
                                                TermsAgreementCheckbox(
                                                  value: _termsAccepted,
                                                  onChanged: (val) =>
                                                      setState(() => _termsAccepted = val ?? false),
                                                ),
                                                const SizedBox(height: 8),
                                              ] else ...[
                                                Align(
                                                  alignment: Alignment.centerRight,
                                                  child: TextButton(
                                                    style: TextButton.styleFrom(
                                                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                                      minimumSize: Size.zero,
                                                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                                    ),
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
                                                const SizedBox(height: 8),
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
                                        )
                                      : const SizedBox.shrink(),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 18),

                          // Feature Highlights Strip (Warm, trustworthy, fills viewport naturally)
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                            children: [
                              _trustChip(Icons.verified_user_outlined, context.tr('নিরাপদ লগইন', 'Secure')),
                              _trustChip(Icons.cloud_done_outlined, context.tr('ক্লাউড সিঙ্ক', 'Cloud Sync')),
                              _trustChip(Icons.home_work_outlined, context.tr('৬৪ জেলা কভারেজ', '64 Districts')),
                            ],
                          ),
                          const SizedBox(height: 14),

                          // Clean Bottom Switch Link
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                _isSignUpMode
                                    ? context.tr('আগে থেকেই অ্যাকাউন্ট আছে?', 'Already have an account?')
                                    : context.tr('নতুন ইউজার?', 'New to ToLate?'),
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                              TextButton(
                                onPressed: _toggleSignUpMode,
                                child: Text(
                                  _isSignUpMode
                                      ? context.tr('সাইন-ইন করুন', 'Sign In')
                                      : context.tr('নতুন অ্যাকাউন্ট খুলুন', 'Create Account'),
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.primary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _trustChip(IconData icon, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 15, color: AppColors.primary),
        const SizedBox(width: 4),
        Text(
          label,
          style: const TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }
}
