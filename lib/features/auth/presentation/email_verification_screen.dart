import 'dart:async';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../app/app_colors.dart';
import '../../../app/route_names.dart';
import '../../../core/errors/error_mapper.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/services/user_data_sync_service.dart';
import '../../../core/widgets/app_button.dart';
import '../../../data/repositories/auth_repository.dart';

/// Real Firebase Gmail Verification screen.
/// Automatically re-checks when the user returns from Gmail after tapping the verification link.
class EmailVerificationScreen extends StatefulWidget {
  const EmailVerificationScreen({super.key});

  @override
  State<EmailVerificationScreen> createState() => _EmailVerificationScreenState();
}

class _EmailVerificationScreenState extends State<EmailVerificationScreen>
    with WidgetsBindingObserver {
  bool _checking = false;
  bool _resending = false;
  int _cooldownSeconds = 60;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _startCooldown();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _checkVerified(silentIfNotVerified: true);
    }
  }

  void _startCooldown() {
    _timer?.cancel();
    setState(() => _cooldownSeconds = 60);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (_cooldownSeconds <= 1) {
        t.cancel();
        setState(() => _cooldownSeconds = 0);
      } else {
        setState(() => _cooldownSeconds--);
      }
    });
  }

  Future<void> _checkVerified({bool silentIfNotVerified = false}) async {
    if (_checking) return;
    setState(() => _checking = true);
    final authRepo = context.read<AuthRepository>();
    final verified = await authRepo.checkEmailVerified();
    if (!mounted) return;
    setState(() => _checking = false);

    if (verified) {
      await UserDataSyncService.syncAfterLogin(context);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(context.trRead(
            'জিমেইল সফলভাবে ভেরিফাই হয়েছে!',
            'Email verified successfully!',
          )),
          backgroundColor: AppColors.success,
        ),
      );
      final user = authRepo.currentUser;
      if (user != null && user.roles.isNotEmpty && user.displayName != 'ইউজার') {
        context.go(RouteNames.roleSelection);
      } else {
        context.go(RouteNames.roleSelection);
      }
    } else if (!silentIfNotVerified) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(context.trRead(
            'এখনো ভেরিফাই হয়নি। আপনার জিমেইল ইনবক্স বা Spam ফোল্ডার চেক করে লিংকে ক্লিক করুন।',
            'Not verified yet. Please check your Gmail inbox or Spam folder and tap the link.',
          )),
          backgroundColor: AppColors.accent,
        ),
      );
    }
  }

  Future<void> _resendEmail() async {
    if (_resending || _cooldownSeconds > 0) return;
    setState(() => _resending = true);
    try {
      await context.read<AuthRepository>().resendEmailVerification();
      if (!mounted) return;
      _startCooldown();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(context.trRead(
            'ভেরিফিকেশন ইমেইল আবার পাঠানো হয়েছে। ইনবক্স/Spam চেক করুন।',
            'Verification email resent. Please check Inbox/Spam.',
          )),
          backgroundColor: AppColors.success,
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(ErrorMapper.mapToMessage(e)),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _resending = false);
    }
  }

  Future<void> _changeEmail() async {
    await context.read<AuthRepository>().logout();
    if (mounted) context.go(RouteNames.loginPhone);
  }

  @override
  Widget build(BuildContext context) {
    final email = context.watch<AuthRepository>().currentUser?.email ?? '';

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _changeEmail();
      },
      child: Scaffold(
        backgroundColor: const Color(0xFFF3F6F9),
        appBar: AppBar(
          title: Text(context.tr('জিমেইল ভেরিফিকেশন', 'Email Verification')),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_rounded),
            onPressed: _changeEmail,
          ),
        ),
        body: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(22),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF0F172A).withValues(alpha: 0.08),
                      blurRadius: 20,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 72,
                        height: 72,
                        decoration: BoxDecoration(
                          color: AppColors.primaryLight,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Icon(
                          Icons.mark_email_unread_rounded,
                          size: 38,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      context.tr('আপনার জিমেইল যাচাই করুন', 'Verify Your Gmail'),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (email.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: const Color(0xFFCBD5E1)),
                        ),
                        child: Text(
                          email,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    const SizedBox(height: 12),
                    Text(
                      context.tr(
                        'আপনার দেওয়া জিমেইলে একটি ভেরিফিকেশন লিংক পাঠানো হয়েছে। Gmail অ্যাপে গিয়ে লিংকে ক্লিক করুন (ইনবক্সে না পেলে Spam ফোল্ডার দেখুন), তারপর নিচের বাটনে চাপুন।',
                        'We sent a verification link to your Gmail. Open Gmail and tap the link (check Spam if not in Inbox), then tap the button below.',
                      ),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 13,
                        height: 1.5,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 20),
                    AppButton(
                      label: context.tr('ভেরিফাই সম্পন্ন করেছি', 'I Have Verified'),
                      isLoading: _checking,
                      onPressed: () => _checkVerified(),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      height: 46,
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.primary,
                          side: const BorderSide(color: AppColors.primary),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: _cooldownSeconds > 0 || _resending ? null : _resendEmail,
                        child: Text(
                          _cooldownSeconds > 0
                              ? context.tr(
                                  'আবার পাঠান ($_cooldownSeconds সে.)',
                                  'Resend Email (${_cooldownSeconds}s)',
                                )
                              : context.tr('পুনরায় ভেরিফিকেশন ইমেইল পাঠান', 'Resend Verification Email'),
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: _changeEmail,
                      child: Text(
                        context.tr('ভুল জিমেইল? পরিবর্তন করুন', 'Wrong email? Change it'),
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondary,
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
