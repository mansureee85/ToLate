import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../app/app_colors.dart';
import '../../../app/app_text_styles.dart';
import '../../../app/route_names.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/services/settings_preferences_service.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_logo.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  final List<Map<String, dynamic>> _pages = [
    {
      'icon': Icons.travel_explore_rounded,
      'titleBn': 'সহজ প্রশ্নোত্তরে বাসা ও প্রপার্টি খুঁজুন',
      'titleEn': 'Smart Question-Based Property Discovery',
      'descBn': 'বিভাগ, জেলা, থানা এবং এরিয়া সিলেক্ট করে আপনার বাজেটের মধ্যে পছন্দের ফ্ল্যাট, রুম কিংবা সাবলেট খুঁজে নিন।',
      'descEn': 'Filter properties across Bangladesh by location, floor, size, and real verified details.',
    },
    {
      'icon': Icons.video_camera_back_rounded,
      'titleBn': 'আসল ছবি ও ভিডিও ওয়াকথ্রু',
      'titleEn': 'Authentic Photos & Video Walkthroughs',
      'descBn': 'প্রপার্টি ভিজিটের আগেই দেখে নিন ফ্ল্যাট ও ভবনের ভেতরের আসল অবস্থা।',
      'descEn': 'Inspect real property visuals and building facilities before scheduling a viewing.',
    },
    {
      'icon': Icons.verified_user_rounded,
      'titleBn': 'স্বচ্ছ রিভিউ ও নিরাপত্তা',
      'titleEn': 'Transparent Tenant Reviews & Safety',
      'descBn': 'সরাসরি সাবেক ভাড়াটিয়াদের অভিজ্ঞতা জানুন। কোনো ভুয়া রেটিং বা তথ্য ছাড়া নিরাপদ সিদ্ধান্ত নিন।',
      'descEn': 'Read genuine tenant ratings on landlord behavior, flat condition, and neighborhood environment.',
    },
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isEn = context.isEnglish;
    final primary = Theme.of(context).colorScheme.primary;
    final isLastPage = _currentPage == _pages.length - 1;

    return Scaffold(
      backgroundColor: context.scaffoldBg,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const AppLogo(size: 30, showShadow: false),
            const SizedBox(width: 8),
            Text(
              'ToLate',
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w900,
                color: primary,
                letterSpacing: -0.2,
              ),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 14),
            child: Center(
              child: Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: context.primaryTint,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: primary.withValues(alpha: 0.28),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    GestureDetector(
                      onTap: () => context
                          .read<SettingsPreferencesService>()
                          .setLanguage('bn'),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: !isEn ? primary : Colors.transparent,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Text(
                          'বাংলা',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                            color: !isEn ? Colors.white : primary,
                          ),
                        ),
                      ),
                    ),
                    GestureDetector(
                      onTap: () => context
                          .read<SettingsPreferencesService>()
                          .setLanguage('en'),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: isEn ? primary : Colors.transparent,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Text(
                          'EN',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                            color: isEn ? Colors.white : primary,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Column(
              children: [
                Expanded(
                  child: PageView.builder(
                    controller: _pageController,
                    itemCount: _pages.length,
                    onPageChanged: (index) => setState(() => _currentPage = index),
                    itemBuilder: (context, index) {
                      final page = _pages[index];
                      return Center(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                padding: const EdgeInsets.all(26),
                                decoration: BoxDecoration(
                                  color: context.primaryTint,
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  page['icon'] as IconData,
                                  size: 64,
                                  color: primary,
                                ),
                              ),
                              const SizedBox(height: 28),
                              Text(
                                (isEn ? page['titleEn'] : page['titleBn']) as String,
                                textAlign: TextAlign.center,
                                style: AppTextStyles.headingLarge.copyWith(
                                  color: context.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                (isEn ? page['descEn'] : page['descBn']) as String,
                                textAlign: TextAlign.center,
                                style: AppTextStyles.bodyLarge.copyWith(
                                  color: context.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
                // Dots indicator
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(
                    _pages.length,
                    (index) => AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      width: _currentPage == index ? 24 : 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: _currentPage == index
                            ? primary
                            : context.borderCol,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 28),
                // Thumb-zone bottom action bar: Skip beside Next (or full Get Started on last page)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16),
                  child: isLastPage
                      ? SizedBox(
                          width: double.infinity,
                          child: AppButton(
                            label: context.tr('শুরু করুন', 'Get Started'),
                            icon: Icons.arrow_forward_rounded,
                            onPressed: () => context.go(RouteNames.loginPhone),
                          ),
                        )
                      : Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                style: OutlinedButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(vertical: 14),
                                  foregroundColor: context.textSecondary,
                                  side: BorderSide(color: context.borderCol, width: 1.2),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                onPressed: () => context.go(RouteNames.loginPhone),
                                child: Text(
                                  context.tr('এড়িয়ে যান', 'Skip'),
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              flex: 2,
                              child: AppButton(
                                label: context.tr('পরবর্তী', 'Next'),
                                icon: Icons.arrow_forward_rounded,
                                onPressed: () {
                                  _pageController.nextPage(
                                    duration: const Duration(milliseconds: 300),
                                    curve: Curves.easeInOut,
                                  );
                                },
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
    );
  }
}

