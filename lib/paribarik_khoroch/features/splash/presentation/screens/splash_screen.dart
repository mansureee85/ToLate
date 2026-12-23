import 'dart:async';
import 'package:flutter/material.dart';
import '../../../../core/constants/brand_colors.dart';
import '../../../../core/constants/brand_constants.dart';
import '../../../../core/widgets/brand_logo_widget.dart';
import '../../../../app/routes/app_routes.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(const Duration(seconds: 2), () {
      if (mounted) {
        Navigator.of(context).pushReplacementNamed(AppRoutes.home);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: BrandColors.primary, // Deep Indigo #3F51B5 per Section 6.2
      body: SafeArea(
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Spacer(flex: 2),

              // Logo (120x120 centered per Section 6.2 & Step 5)
              Image.asset(
                'assets/branding/splash_logo.png',
                width: 120,
                height: 120,
                errorBuilder: (ctx, err, stack) => const BrandLogoWidget(size: 120),
              ),

              const SizedBox(height: 24),

              // App Name: White, 32px, bold
              const Text(
                BrandConstants.appName,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.5,
                ),
              ),

              const SizedBox(height: 6),

              // Bangla Name: White with 70% opacity, 18px, medium
              Text(
                BrandConstants.appNameBangla,
                style: TextStyle(
                  color: Colors.white.withOpacity(0.70),
                  fontSize: 18,
                  fontWeight: FontWeight.w500,
                ),
              ),

              const SizedBox(height: 16),

              // Tagline: White with 60% opacity, 14px, regular
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32),
                child: Text(
                  BrandConstants.tagline,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.60),
                    fontSize: 14,
                    fontWeight: FontWeight.normal,
                    height: 1.4,
                  ),
                ),
              ),

              const Spacer(flex: 2),

              // Loading Indicator: Small circular indicator in White
              const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.2,
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                ),
              ),

              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }
}

