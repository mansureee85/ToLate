import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../app/app_colors.dart';
import '../../../app/route_names.dart';
import '../../../core/errors/error_mapper.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/services/settings_preferences_service.dart';
import '../../../core/services/user_data_sync_service.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_logo.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../data/repositories/auth_repository.dart';
import 'widgets/auth_error_banner.dart';
import 'widgets/google_sign_in_button.dart';
import 'widgets/terms_agreement_checkbox.dart';

/// Standard modern Sign-In & Sign-Up screen (Facebook / Instagram style).
/// - Sign-In: Email/Mobile input + Password input + Sign In button + Google logo & Sign Up side-by-side.
/// - Sign-Up: Full Name + Email/Mobile + Password + Sign Up button + Google logo + back to Sign In.
class LoginPhoneScreen extends StatefulWidget {
  const LoginPhoneScreen({super.key});

  @override
  State<LoginPhoneScreen> createState() => _LoginPhoneScreenState();
}

class _LoginPhoneScreenState extends State<LoginPhoneScreen> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _identifierController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  bool _isSignUpMode = false;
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

  bool _looksLikePhone(String input) {
    final cleaned = input.replaceAll(RegExp(r'[\s\-]'), '');
    if (cleaned.contains('@')) return false;
    return RegExp(r'^(\+?880|0)?1[3-9]\d{8}$').hasMatch(cleaned);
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
        if (_isSignUpMode ||
            authRepo.lastGoogleSignInWasNewUser ||
            user.roles.isEmpty ||
            user.displayName == null ||
            user.displayName == 'ইউজার') {
          context.go(RouteNames.roleSelection);
        } else {
          context.go(RouteNames.home);
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() => _errorMessage = ErrorMapper.mapToMessage(e));
      }
    }
  }

  Future<void> _handlePrimarySubmit() async {
    final identifier = _identifierController.text.trim();
    if (identifier.isEmpty) {
      setState(() => _errorMessage = context.trRead(
            'অনুগ্রহ করে আপনার জিমেইল অথবা মোবাইল নম্বর লিখুন।',
            'Please enter your Gmail or mobile number.',
          ));
      return;
    }

    if (_isSignUpMode && !_termsAccepted) {
      setState(() => _errorMessage = context.trRead(
            'অনুগ্রহ করে সেবা শর্তাবলীতে সম্মতি জানান।',
            'Please accept the Terms of Service.',
          ));
      return;
    }

    setState(() => _errorMessage = null);
    final authRepo = context.read<AuthRepository>();

    // Smart routing: BD mobile number -> OTP flow; Email -> Email & Password flow
    if (_looksLikePhone(identifier)) {
      try {
        await authRepo.requestOtp(identifier);
        if (mounted) {
          context.push(RouteNames.otpVerify);
        }
      } catch (e) {
        if (mounted) {
          setState(() => _errorMessage = ErrorMapper.mapToMessage(e));
        }
      }
      return;
    }

    // Silent Smart Admin Auto-Detection directly from normal Sign-In form
    // (No visible Admin button for regular users!)
    final lowerId = identifier.toLowerCase();
    final rawPass = _passwordController.text.trim();
    final isAdminAutoLogin = !_isSignUpMode &&
        (lowerId == 'admin@tolate.bd' ||
            (lowerId == 'mansureee85@gmail.com' &&
                (rawPass == '852026' || rawPass == 'ToLateSecure2026!')));
    if (isAdminAutoLogin) {
      try {
        final ok = await authRepo.adminEmailPasswordLogin(
          email: identifier,
          password: rawPass,
        );
        if (ok && mounted) {
          context.go(RouteNames.adminDashboard);
          return;
        }
      } catch (e) {
        if (mounted) {
          setState(() => _errorMessage = ErrorMapper.mapToMessage(e));
        }
        return;
      }
    }

    // Email + Password
    if (_passwordController.text.trim().length < 6) {
      setState(() => _errorMessage = context.trRead(
            'কমপক্ষে ৬ অক্ষরের পাসওয়ার্ড দিন।',
            'Password must be at least 6 characters.',
          ));
      return;
    }

    final isEn = context.isEnglish;
    try {
      final user = _isSignUpMode
          ? await authRepo.signUpWithEmail(
              displayName: _nameController.text,
              email: identifier,
              password: _passwordController.text,
              isEnglish: isEn,
            )
          : await authRepo.signInWithEmail(
              email: identifier,
              password: _passwordController.text,
              isEnglish: isEn,
            );
      if (!mounted) return;
      if (_isSignUpMode || !authRepo.isCurrentEmailVerified) {
        context.go(RouteNames.verifyEmail);
        return;
      }
      await UserDataSyncService.syncAfterLogin(context);
      if (!mounted) return;
      if (user.roles.isNotEmpty) {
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

  Future<void> _showForgotPasswordDialog() async {
    final initialEmail = _identifierController.text.contains('@')
        ? _identifierController.text.trim()
        : '';
    final resetCtrl = TextEditingController(text: initialEmail);
    await showDialog(
      context: context,
      builder: (dCtx) {
        bool sending = false;
        String? dialogErr;
        return StatefulBuilder(
          builder: (dCtx, setDState) {
            const accentTop = Color(0xFFEA580C); // Complementary Coral-Amber (matches ToLate pin)
            const accentBottom = Color(0xFFFB923C);
            return Dialog(
              insetPadding: const EdgeInsets.symmetric(horizontal: 22, vertical: 24),
              backgroundColor: dCtx.cardBg,
              elevation: 16,
              clipBehavior: Clip.antiAlias,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
                side: BorderSide(
                  color: dCtx.isDark ? dCtx.borderCol : Colors.white,
                  width: 1.5,
                ),
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Thin complementary top accent bar (pops sharply against green backdrop)
                    Container(
                      height: 5,
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          colors: [accentTop, accentBottom],
                        ),
                      ),
                    ),

                    // Clean High-Contrast Card Body
                    Padding(
                      padding: const EdgeInsets.fromLTRB(22, 22, 22, 22),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Center(
                            child: Container(
                              width: 58,
                              height: 58,
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [accentTop, accentBottom],
                                ),
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: accentTop.withValues(alpha: 0.32),
                                    blurRadius: 14,
                                    offset: const Offset(0, 5),
                                  ),
                                ],
                              ),
                              child: const Icon(
                                Icons.lock_reset_rounded,
                                color: Colors.white,
                                size: 28,
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),
                          Text(
                            dCtx.tr('পাসওয়ার্ড সেট / রিসেট', 'Set / Reset Password'),
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.w800,
                              color: dCtx.textPrimary,
                              letterSpacing: -0.2,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            dCtx.tr(
                              'আপনার জিমেইলের ইনবক্স বা স্প্যাম ফোল্ডারে নিরাপদ লিংক পাঠানো হবে',
                              'A secure link will be sent to your Inbox or Spam folder',
                            ),
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 12.5,
                              height: 1.4,
                              color: dCtx.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 18),
                          Text(
                            dCtx.tr('আপনার ইমেইল ঠিকানা', 'Your Email Address'),
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: dCtx.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 8),
                          TextField(
                            controller: resetCtrl,
                            keyboardType: TextInputType.emailAddress,
                            style: TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w600,
                              color: dCtx.textPrimary,
                            ),
                            decoration: InputDecoration(
                              hintText: 'example@gmail.com',
                              prefixIcon: const Icon(
                                Icons.alternate_email_rounded,
                                size: 20,
                                color: accentTop,
                              ),
                              filled: true,
                              fillColor: dCtx.subtleBg,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 15,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(13),
                                borderSide: BorderSide(color: dCtx.borderCol, width: 1.2),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(13),
                                borderSide: BorderSide(color: dCtx.borderCol, width: 1.2),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(13),
                                borderSide: const BorderSide(color: accentTop, width: 1.8),
                              ),
                            ),
                          ),
                          if (dialogErr != null) ...[
                            const SizedBox(height: 10),
                            Text(
                              dialogErr!,
                              style: const TextStyle(
                                color: AppColors.error,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                          const SizedBox(height: 20),
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton(
                                  style: OutlinedButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(vertical: 13),
                                    side: BorderSide(color: dCtx.borderCol),
                                    foregroundColor: dCtx.textSecondary,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                  onPressed: sending ? null : () => Navigator.pop(dCtx),
                                  child: Text(
                                    dCtx.tr('বাতিল', 'Cancel'),
                                    style: const TextStyle(fontWeight: FontWeight.w700),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                flex: 2,
                                child: AppButton(
                                  label: dCtx.tr('লিংক পাঠান', 'Send Link'),
                                  icon: Icons.send_rounded,
                                  color: accentTop,
                                  isLoading: sending,
                                  onPressed: () async {
                                    setDState(() {
                                      sending = true;
                                      dialogErr = null;
                                    });
                                    try {
                                      await context
                                          .read<AuthRepository>()
                                          .sendPasswordResetEmail(
                                            resetCtrl.text,
                                            isEnglish: dCtx.isEnglish,
                                          );
                                      if (dCtx.mounted) Navigator.pop(dCtx);
                                      if (mounted) {
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          SnackBar(
                                            content: Text(context.trRead(
                                              'লিংক পাঠানো হয়েছে! ইনবক্স বা স্প্যাম ফোল্ডার চেক করে পাসওয়ার্ড সেট করুন।',
                                              'Link sent! Check your Inbox or Spam folder to set your password.',
                                            )),
                                            backgroundColor: AppColors.success,
                                          ),
                                        );
                                      }
                                    } catch (e) {
                                      setDState(() {
                                        sending = false;
                                        dialogErr = ErrorMapper.mapToMessage(e);
                                      });
                                    }
                                  },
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
            );
          },
        );
      },
    );
  }

  String _localizeError(BuildContext context, String raw) {
    final isEn = context.isEnglish;
    const pairs = <(String bn, String en)>[
      (
        'অনুগ্রহ করে সেবা শর্তাবলীতে সম্মতি জানান।',
        'Please accept the Terms of Service.',
      ),
      (
        'অনুগ্রহ করে আপনার জিমেইল অথবা মোবাইল নম্বর লিখুন।',
        'Please enter your Gmail or mobile number.',
      ),
      (
        'কমপক্ষে ৬ অক্ষরের পাসওয়ার্ড দিন।',
        'Password must be at least 6 characters.',
      ),
      (
        'এটি গুগল দিয়ে খোলা অ্যাকাউন্ট — জিমেইলের পাসওয়ার্ড দিয়ে লগইন হবে না। ইমেইল ও পাসওয়ার্ডে ঢুকতে "পাসওয়ার্ড ভুলে গেছেন?"-এ জিমেইল দিন; ইনবক্স বা স্প্যামে যাওয়া লিংক থেকে পাসওয়ার্ড সেট করুন।',
        'This account uses Google Sign-In, so your Gmail password won\'t work here. Tap "Forgot Password?" below and set a password via the link sent to your Inbox or Spam.',
      ),
      (
        'ইমেইল বা পাসওয়ার্ড ভুল। নতুন ইউজার হলে "সাইন আপ" করুন।',
        'Incorrect email or password. New user? Tap "Sign Up".',
      ),
      (
        'সঠিক ইমেইল ও পাসওয়ার্ড দিন।',
        'Please enter a valid email and password.',
      ),
      (
        'এই ইমেইল দিয়ে আগেই অ্যাকাউন্ট খোলা আছে। অনুগ্রহ করে সাইন ইন করুন।',
        'An account already exists with this email. Please sign in.',
      ),
      (
        'পাসওয়ার্ডটি দুর্বল। কমপক্ষে ৬ অক্ষরের পাসওয়ার্ড দিন।',
        'Password is too weak. Use at least 6 characters.',
      ),
      (
        'ইমেইল ঠিকানাটি সঠিক নয়।',
        'Please enter a valid email address.',
      ),
      (
        'সাইন ইন ব্যর্থ হয়েছে। তথ্য যাচাই করে আবার চেষ্টা করুন।',
        'Sign in failed. Please check your details and try again.',
      ),
      (
        'সাইন আপ ব্যর্থ হয়েছে। আবার চেষ্টা করুন।',
        'Sign up failed. Please try again.',
      ),
    ];
    for (final (bn, en) in pairs) {
      if (raw == bn || raw == en) {
        return isEn ? en : bn;
      }
    }
    return raw;
  }

  void _switchMode(bool signUp) {
    setState(() {
      _isSignUpMode = signUp;
      _errorMessage = null;
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _identifierController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final authRepo = context.watch<AuthRepository>();
    final isWide = MediaQuery.of(context).size.width > 600;
    final topPadding = MediaQuery.of(context).padding.top;
    final isSubmitting = authRepo.isPhoneLoading ||
        (authRepo.isLoading && !authRepo.isGoogleLoading);

    return PopScope(
      canPop: !_isSignUpMode,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _isSignUpMode) {
          _switchMode(false);
        }
      },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: Scaffold(
      backgroundColor: context.scaffoldBg,
      body: SingleChildScrollView(
        child: Column(
          children: [
            // Brand Hero Header: Full on Sign-In, Compact 1-bar on Sign-Up so entire Sign-Up fits on 1 page!
            Container(
              width: double.infinity,
              padding: _isSignUpMode
                  ? EdgeInsets.fromLTRB(18, topPadding + 10, 18, 34)
                  : EdgeInsets.fromLTRB(20, topPadding + 10, 20, 48),
              decoration: BoxDecoration(
                gradient: context.brandGradient,
                borderRadius: const BorderRadius.vertical(
                  bottom: Radius.circular(30),
                ),
              ),
              child: _isSignUpMode
                  ? Row(
                      children: [
                        GestureDetector(
                          onTap: _handleSecretLogoTap,
                          child: Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: const AppLogo(size: 32, showShadow: false),
                          ),
                        ),
                        const SizedBox(width: 10),
                        const Text(
                          'ToLate',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.3,
                          ),
                        ),
                        const Spacer(),
                        _buildLanguagePill(context),
                      ],
                    )
                  : Column(
                      children: [
                        Align(
                          alignment: Alignment.centerRight,
                          child: _buildLanguagePill(context),
                        ),
                        const SizedBox(height: 8),
                        GestureDetector(
                          onTap: _handleSecretLogoTap,
                          child: Container(
                            padding: const EdgeInsets.all(9),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(20),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.18),
                                  blurRadius: 16,
                                  offset: const Offset(0, 6),
                                ),
                              ],
                            ),
                            child: const AppLogo(size: 52, showShadow: false),
                          ),
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'ToLate',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 26,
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
                            color: Colors.white.withValues(alpha: 0.9),
                            fontSize: 12.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
            ),

            // Overlapping Elevated White Auth Card
            Transform.translate(
              offset: Offset(0, _isSignUpMode ? -20 : -32),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: isWide ? 24 : 18),
                    child: Form(
                      key: _formKey,
                      child: Container(
                        padding: _isSignUpMode
                            ? const EdgeInsets.fromLTRB(18, 16, 18, 16)
                            : const EdgeInsets.fromLTRB(20, 22, 20, 22),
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
                            // Page Title
                            Row(
                              children: [
                                if (_isSignUpMode)
                                  IconButton(
                                    padding: EdgeInsets.zero,
                                    constraints: const BoxConstraints(),
                                    icon: const Icon(Icons.arrow_back_rounded, color: AppColors.textPrimary),
                                    onPressed: () => _switchMode(false),
                                  ),
                                if (_isSignUpMode) const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    _isSignUpMode
                                        ? context.tr('সাইন আপ', 'Sign Up')
                                        : context.tr('সাইন ইন', 'Sign In'),
                                    textAlign: _isSignUpMode ? TextAlign.start : TextAlign.center,
                                    style: TextStyle(
                                      fontSize: _isSignUpMode ? 20 : 22,
                                      fontWeight: FontWeight.w800,
                                      color: const Color(0xFF0F172A),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            SizedBox(height: _isSignUpMode ? 10 : 16),

                            if (_errorMessage != null) ...[
                              AuthErrorBanner(
                                message: _localizeError(context, _errorMessage!),
                              ),
                              SizedBox(height: _isSignUpMode ? 8 : 14),
                            ],

                            // Sign-Up Only: Full Name
                            if (_isSignUpMode) ...[
                              AppTextField(
                                controller: _nameController,
                                label: context.tr('আপনার নাম', 'Full Name'),
                                textInputAction: TextInputAction.next,
                                prefix: const Icon(Icons.person_outline_rounded, size: 20, color: Color(0xFF334155)),
                              ),
                              const SizedBox(height: 9),
                            ],

                            // Field 1: Gmail or Mobile Number (clean blank box)
                            AppTextField(
                              controller: _identifierController,
                              label: context.tr('জিমেইল অথবা মোবাইল নম্বর', 'Gmail or Mobile Number'),
                              keyboardType: TextInputType.emailAddress,
                              textInputAction: TextInputAction.next,
                              prefix: const Icon(Icons.alternate_email_rounded, size: 20, color: Color(0xFF334155)),
                            ),
                            SizedBox(height: _isSignUpMode ? 9 : 14),

                            // Field 2: Password (clean blank box)
                            AppTextField(
                              controller: _passwordController,
                              label: context.tr('পাসওয়ার্ড', 'Password'),
                              obscureText: _obscurePassword,
                              textInputAction: TextInputAction.done,
                              onFieldSubmitted: (_) {
                                if (!isSubmitting) _handlePrimarySubmit();
                              },
                              prefix: const Icon(Icons.lock_outline_rounded, size: 20, color: Color(0xFF334155)),
                              suffix: IconButton(
                                icon: Icon(
                                  _obscurePassword
                                      ? Icons.visibility_off_outlined
                                      : Icons.visibility_outlined,
                                  size: 20,
                                  color: const Color(0xFF475569),
                                ),
                                onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                              ),
                            ),

                            if (!_isSignUpMode) ...[
                              Align(
                                alignment: Alignment.centerRight,
                                child: TextButton(
                                  style: TextButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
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
                            ] else ...[
                              const SizedBox(height: 6),
                              TermsAgreementCheckbox(
                                value: _termsAccepted,
                                onChanged: (val) => setState(() => _termsAccepted = val ?? false),
                              ),
                            ],
                            SizedBox(height: _isSignUpMode ? 8 : 12),

                            // Primary Submit CTA
                            AppButton(
                              label: _isSignUpMode
                                  ? context.tr('সাইন আপ', 'Sign Up')
                                  : context.tr('সাইন ইন', 'Sign In'),
                              isLoading: isSubmitting,
                              onPressed: _handlePrimarySubmit,
                            ),

                            SizedBox(height: _isSignUpMode ? 12 : 18),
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
                            SizedBox(height: _isSignUpMode ? 10 : 16),

                            // Bottom Row: Google Logo + Sign Up / Sign In side by side (keeps Sign-Up on 1 page!)
                            Row(
                              children: [
                                Expanded(
                                  child: GoogleSignInButton(
                                    isLoading: authRepo.isGoogleLoading,
                                    label: 'Google',
                                    onPressed: _handleGoogleAuth,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: SizedBox(
                                    height: 52,
                                    child: OutlinedButton(
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: AppColors.primary,
                                        backgroundColor: AppColors.primaryLight.withValues(alpha: 0.35),
                                        side: const BorderSide(color: AppColors.primary, width: 1.3),
                                        padding: const EdgeInsets.symmetric(horizontal: 10),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(12),
                                        ),
                                      ),
                                      onPressed: () => _switchMode(!_isSignUpMode),
                                      child: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        child: Text(
                                          _isSignUpMode
                                              ? context.tr('সাইন ইন', 'Sign In')
                                              : context.tr('সাইন আপ', 'Sign Up'),
                                          style: const TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w800,
                                          ),
                                          maxLines: 1,
                                        ),
                                      ),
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
            ),
          ],
        ),
      ),
    ),
    ),
    );
  }

  Widget _buildLanguagePill(BuildContext ctx) {
    final isEn = ctx.isEnglish;
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.28),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          GestureDetector(
            onTap: () => ctx.read<SettingsPreferencesService>().setLanguage('bn'),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: !isEn ? Colors.white : Colors.transparent,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Text(
                'বাংলা',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  color: !isEn ? AppColors.primary : Colors.white,
                ),
              ),
            ),
          ),
          GestureDetector(
            onTap: () => ctx.read<SettingsPreferencesService>().setLanguage('en'),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: isEn ? Colors.white : Colors.transparent,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Text(
                'EN',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  color: isEn ? AppColors.primary : Colors.white,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
