import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../../../../core/widgets/brand_logo_widget.dart';
import '../utils/color_hex_converter.dart';

class SplashPreviewCard extends StatelessWidget {
  final String appName;
  final String appNameBangla;
  final String tagline;
  final String bgColorHex;
  final bool showTagline;
  final String? logoPath;
  final String? logoUrl;

  const SplashPreviewCard({
    super.key,
    required this.appName,
    required this.appNameBangla,
    required this.tagline,
    required this.bgColorHex,
    required this.showTagline,
    this.logoPath,
    this.logoUrl,
  });

  Widget _buildLogo() {
    if (!kIsWeb && logoPath != null && logoPath!.isNotEmpty && File(logoPath!).existsSync()) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Image.file(
          File(logoPath!),
          width: 48,
          height: 48,
          fit: BoxFit.contain,
          errorBuilder: (context, error, stackTrace) => const BrandLogoWidget(size: 44),
        ),
      );
    }
    if (logoUrl != null && logoUrl!.isNotEmpty && logoUrl!.startsWith('http')) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Image.network(
          logoUrl!,
          width: 48,
          height: 48,
          fit: BoxFit.contain,
          errorBuilder: (context, error, stackTrace) => const BrandLogoWidget(size: 44),
        ),
      );
    }
    return const BrandLogoWidget(size: 44);
  }

  @override
  Widget build(BuildContext context) {
    final bgColor = ColorHexConverter.fromHex(bgColorHex);

    return Container(
      width: double.infinity,
      height: 180,
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _buildLogo(),
            const SizedBox(height: 8),
            Text(
              appName,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              appNameBangla,
              style: TextStyle(
                color: Colors.white.withOpacity(0.75),
                fontSize: 11,
              ),
            ),
            if (showTagline) ...[
              const SizedBox(height: 6),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Text(
                  tagline,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.65),
                    fontSize: 9,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

