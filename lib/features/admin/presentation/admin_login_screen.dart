import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../app/app_colors.dart';
import '../../../app/app_text_styles.dart';
import '../../../app/route_names.dart';
import '../../../core/errors/error_mapper.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_logo.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../data/repositories/auth_repository.dart';

class AdminLoginScreen extends StatefulWidget {
  const AdminLoginScreen({super.key});

  @override
  State<AdminLoginScreen> createState() => _AdminLoginScreenState();
}

class _AdminLoginScreenState extends State<AdminLoginScreen> {
  final TextEditingController _pinController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _keyController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _useFullCredentials = true;
  bool _obscurePin = true;
  bool _isLoading = false;
  String? _errorMessage;

  Future<void> _handleAdminLogin() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final authRepo = context.read<AuthRepository>();
      final bool success;
      if (_useFullCredentials) {
        success = await authRepo.adminEmailPasswordLogin(
          email: _emailController.text.trim(),
          password: _passwordController.text.trim(),
        );
      } else {
        success = await authRepo.adminQuickPinLogin(_pinController.text.trim());
      }

      if (success && mounted) {
        context.go(RouteNames.adminDashboard);
      }
    } catch (e) {
      setState(() => _errorMessage = ErrorMapper.mapToMessage(e));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    _pinController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _keyController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go(RouteNames.loginPhone);
            }
          },
        ),
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Card(
              color: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Form(
                  key: _formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          const AppLogo(size: 46, showShadow: false),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('ToLate Admin Panel', style: AppTextStyles.headingSmall),
                                const Text(
                                  'সুরক্ষিত প্রশাসনিক ব্যবস্থাপনা পোর্টাল',
                                  style: TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 22),
                      if (!_useFullCredentials) ...[
                        AppTextField(
                          controller: _pinController,
                          label: 'এডমিন পিন (৬ সংখ্যার পিন দিন)',
                          keyboardType: TextInputType.number,
                          obscureText: _obscurePin,
                          prefix: const Icon(Icons.lock_rounded, size: 20, color: Color(0xFF334155)),
                          suffix: IconButton(
                            icon: Icon(
                              _obscurePin ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                              size: 20,
                            ),
                            onPressed: () => setState(() => _obscurePin = !_obscurePin),
                          ),
                        ),
                      ] else ...[
                        AppTextField(
                          controller: _emailController,
                          label: 'অ্যাডমিন জিমেইল',
                          keyboardType: TextInputType.emailAddress,
                          prefix: const Icon(Icons.alternate_email_rounded, size: 20, color: Color(0xFF334155)),
                        ),
                        const SizedBox(height: 12),
                        AppTextField(
                          controller: _passwordController,
                          label: 'পাসওয়ার্ড (অথবা ৬ সংখ্যার পিন)',
                          obscureText: _obscurePin,
                          prefix: const Icon(Icons.lock_outline_rounded, size: 20, color: Color(0xFF334155)),
                          suffix: IconButton(
                            icon: Icon(
                              _obscurePin ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                              size: 20,
                            ),
                            onPressed: () => setState(() => _obscurePin = !_obscurePin),
                          ),
                        ),
                      ],
                      if (_errorMessage != null) ...[
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppColors.error.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            _errorMessage!,
                            style: const TextStyle(color: AppColors.error, fontSize: 13),
                          ),
                        ),
                      ],
                      const SizedBox(height: 20),
                      AppButton(
                        label: 'এডমিন প্যানেলে প্রবেশ করুন',
                        isLoading: _isLoading,
                        onPressed: _handleAdminLogin,
                      ),
                      const SizedBox(height: 8),
                      TextButton(
                        onPressed: () => setState(() {
                          _useFullCredentials = !_useFullCredentials;
                          _errorMessage = null;
                        }),
                        child: Text(
                          _useFullCredentials
                              ? '৬ সংখ্যার পিন দিয়ে সহজ লগইন'
                              : 'ইমেইল ও পাসওয়ার্ড দিয়ে লগইন',
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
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
      ),
    );
  }
}

