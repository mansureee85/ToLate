import 'package:flutter/material.dart';
import '../../../../core/constants/brand_colors.dart';
import '../../../../core/constants/brand_constants.dart';
import '../../../../core/widgets/brand_logo_widget.dart';
import '../../../../app/routes/app_routes.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  final List<OnboardingData> _pages = [
    // Screen 1: Welcome
    const OnboardingData(
      isWelcomeLogo: true,
      title: 'Welcome to\n${BrandConstants.appName}',
      subtitle: BrandConstants.tagline,
      buttonText: 'Next',
    ),
    // Screen 2: Track Everything
    const OnboardingData(
      iconText: '📊',
      title: 'সব হিসাব এক জায়গায়',
      subtitle: 'আয়, ব্যয়, ব্যালেন্স, ঋণ, ক্রেডিট কার্ড —\nসবকিছু সহজে ট্র্যাক করুন।',
      buttonText: 'Next',
    ),
    // Screen 3: AI Powered
    const OnboardingData(
      iconText: '🤖',
      title: 'AI দিয়ে সহজ এন্ট্রি',
      subtitle: 'রিসিটের ছবি তুলুন, AI নিজেই সব তথ্য পড়ে নেবে।',
      buttonText: 'Next',
    ),
    // Screen 4: Family Sharing
    const OnboardingData(
      iconText: '👨‍👩‍👧‍👦',
      title: 'পরিবারের সবাই ব্যবহার করুন',
      subtitle: 'আপনি এবং আপনার পরিবার একসাথে হিসাব রাখুন।',
      buttonText: 'Get Started',
    ),
  ];

  void _onNext() {
    if (_currentPage < _pages.length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    } else {
      Navigator.of(context).pushReplacementNamed(AppRoutes.home);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: Alignment.topRight,
              child: TextButton(
                onPressed: () => Navigator.of(context).pushReplacementNamed(AppRoutes.home),
                child: const Text('Skip', style: TextStyle(color: BrandColors.textSecondary)),
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                itemCount: _pages.length,
                onPageChanged: (index) => setState(() => _currentPage = index),
                itemBuilder: (context, index) {
                  final data = _pages[index];
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 32),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (data.isWelcomeLogo)
                          const BrandLogoWidget(size: 110, showBackground: true)
                        else
                          Text(
                            data.iconText ?? '',
                            style: const TextStyle(fontSize: 72),
                          ),
                        const SizedBox(height: 32),
                        Text(
                          data.title,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: BrandColors.textPrimary,
                            height: 1.3,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          data.subtitle,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 15,
                            color: BrandColors.textSecondary,
                            height: 1.5,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            // Page Indicator Dots
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                _pages.length,
                (index) => Container(
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  width: _currentPage == index ? 20 : 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: _currentPage == index ? BrandColors.primary : BrandColors.divider,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 32),
            // Action Button
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: SizedBox(
                width: double.infinity,
                height: 48,
                child: FilledButton(
                  onPressed: _onNext,
                  style: FilledButton.styleFrom(
                    backgroundColor: BrandColors.primary,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: Text(
                    _pages[_currentPage].buttonText,
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

class OnboardingData {
  final bool isWelcomeLogo;
  final String? iconText;
  final String title;
  final String subtitle;
  final String buttonText;

  const OnboardingData({
    this.isWelcomeLogo = false,
    this.iconText,
    required this.title,
    required this.subtitle,
    required this.buttonText,
  });
}

