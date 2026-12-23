import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/constants/brand_colors.dart';
import '../../../../core/constants/brand_constants.dart';
import '../../../../core/widgets/brand_logo_widget.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: BrandColors.surface,
      appBar: AppBar(
        title: const Text('About'),
        backgroundColor: Colors.white,
        foregroundColor: BrandColors.textPrimary,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const SizedBox(height: 12),
            // Logo (Section 8.1 & Section 4)
            const Center(
              child: BrandLogoWidget(
                size: 90,
                showBackground: true,
              ),
            ),
            const SizedBox(height: 16),

            // App Name
            const Text(
              BrandConstants.appName,
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: BrandColors.textPrimary,
              ),
            ),
            const SizedBox(height: 4),

            // Bangla Name
            const Text(
              BrandConstants.appNameBangla,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: BrandColors.primary,
              ),
            ),
            const SizedBox(height: 8),

            // Version
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Text(
                'Version ${BrandConstants.version} (Build ${BrandConstants.buildNumber})',
                style: TextStyle(
                  fontSize: 12,
                  color: BrandColors.textSecondary,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),

            const SizedBox(height: 24),
            const Divider(color: BrandColors.divider),
            const SizedBox(height: 16),

            // Long Tagline (Section 8.1 & 17)
            const Text(
              BrandConstants.taglineLong,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                height: 1.5,
                color: BrandColors.textPrimary,
                fontWeight: FontWeight.w500,
              ),
            ),

            const SizedBox(height: 16),
            const Divider(color: BrandColors.divider),
            const SizedBox(height: 16),

            // Developed by
            const Text(
              'Developed by',
              style: TextStyle(
                fontSize: 12,
                color: BrandColors.textSecondary,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              BrandConstants.developerName,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: BrandColors.textPrimary,
              ),
            ),

            const SizedBox(height: 16),

            // Contact
            const Text(
              'Contact',
              style: TextStyle(
                fontSize: 12,
                color: BrandColors.textSecondary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              BrandConstants.contactEmail,
              style: const TextStyle(
                fontSize: 14,
                color: BrandColors.primary,
                fontWeight: FontWeight.w500,
              ),
            ),

            const SizedBox(height: 24),
            const Divider(color: BrandColors.divider),
            const SizedBox(height: 16),

            // Action Buttons (Section 8.1 & 18, 19, 11)
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => _showPolicyDialog(
                      context,
                      title: 'Privacy Policy',
                      content: BrandConstants.privacyPolicy,
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: BrandColors.primary,
                      side: const BorderSide(color: BrandColors.divider),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    child: const Text('Privacy Policy', style: TextStyle(fontSize: 12)),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => _showPolicyDialog(
                      context,
                      title: 'Terms of Service',
                      content: BrandConstants.termsOfService,
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: BrandColors.primary,
                      side: const BorderSide(color: BrandColors.divider),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    child: const Text('Terms of Service', style: TextStyle(fontSize: 12)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),

            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () => _shareApp(context),
                icon: const Icon(Icons.share, size: 16),
                label: const Text('Share the App'),
                style: FilledButton.styleFrom(
                  backgroundColor: BrandColors.primary,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
              ),
            ),

            const SizedBox(height: 28),

            // Copyright
            Text(
              '© ${BrandConstants.copyrightYear} ${BrandConstants.appName}\nAll rights reserved.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 12,
                color: BrandColors.textSecondary,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  void _showPolicyDialog(BuildContext context, {required String title, required String content}) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        content: SingleChildScrollView(
          child: Text(
            content,
            style: const TextStyle(fontSize: 13, height: 1.5, color: BrandColors.textPrimary),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _shareApp(BuildContext context) {
    Clipboard.setData(const ClipboardData(text: BrandConstants.shareMessage));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Share text copied to clipboard! / শেয়ার মেসেজ কপি হয়েছে!'),
        duration: Duration(seconds: 3),
      ),
    );
  }
}

