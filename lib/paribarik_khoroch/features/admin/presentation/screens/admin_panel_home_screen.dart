import 'package:flutter/material.dart';
import '../../../../core/constants/brand_colors.dart';
import '../../../../core/config/app_config_notifier.dart';
import '../widgets/admin_guard.dart';
import '../widgets/admin_section_tile.dart';
import 'admin_branding_screen.dart';
import 'admin_theme_screen.dart';
import 'admin_content_screen.dart';
import 'admin_feature_flags_screen.dart';
import 'admin_management_screen.dart';
import 'admin_audit_log_screen.dart';
import 'admin_ai_settings_screen.dart';

class AdminPanelHomeScreen extends StatelessWidget {
  const AdminPanelHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AdminGuard(
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Admin Panel'),
          backgroundColor: BrandColors.primary,
          foregroundColor: Colors.white,
        ),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Admin Identity Header Card
            Container(
              padding: const EdgeInsets.all(16),
              margin: const EdgeInsets.only(bottom: 20),
              decoration: BoxDecoration(
                color: BrandColors.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: BrandColors.divider),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 24,
                    backgroundColor: BrandColors.primary.withOpacity(0.12),
                    child: const Icon(Icons.security, color: BrandColors.primary, size: 26),
                  ),
                  const SizedBox(width: 14),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Mansur Rahman',
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Role: Super Admin',
                          style: TextStyle(fontSize: 12, color: BrandColors.primary, fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const Text(
              'MODULE 1 — CORE BRANDING & THEME',
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: BrandColors.textSecondary, letterSpacing: 0.5),
            ),
            const SizedBox(height: 8),

            AdminSectionTile(
              title: 'Branding',
              subtitle: 'App name, Bangla name, tagline, splash settings',
              icon: Icons.brush_outlined,
              iconColor: BrandColors.primary,
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const AdminBrandingScreen()),
              ),
            ),

            AdminSectionTile(
              title: 'Theme & Colors',
              subtitle: 'Palette colors, dark mode, live preview',
              icon: Icons.palette_outlined,
              iconColor: BrandColors.accent,
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const AdminThemeScreen()),
              ),
            ),

            const SizedBox(height: 16),
            const Text(
              'CONFIGURATION & MANAGEMENT',
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: BrandColors.textSecondary, letterSpacing: 0.5),
            ),
            const SizedBox(height: 8),

            AdminSectionTile(
              title: 'Content & Texts',
              subtitle: 'About text, empty states, system messages',
              icon: Icons.description_outlined,
              iconColor: Colors.teal,
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const AdminContentScreen()),
              ),
            ),

            AdminSectionTile(
              title: 'Feature Flags',
              subtitle: 'Enable or disable optional modules',
              icon: Icons.flag_outlined,
              iconColor: Colors.deepOrange,
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const AdminFeatureFlagsScreen()),
              ),
            ),

            AdminSectionTile(
              title: 'AI & Voice API Key',
              subtitle: 'Google Gemini API key input and connection test',
              icon: Icons.auto_awesome_outlined,
              iconColor: Colors.deepPurple,
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const AdminAiSettingsScreen()),
              ),
            ),

            AdminSectionTile(
              title: 'Admin Management',
              subtitle: 'Add or remove designated admins (Super Admin only)',
              icon: Icons.people_outline,
              iconColor: Colors.indigo,
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const AdminManagementScreen()),
              ),
            ),

            AdminSectionTile(
              title: 'Audit Log & History',
              subtitle: 'View changes log and rollback actions',
              icon: Icons.history,
              iconColor: Colors.brown,
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const AdminAuditLogScreen()),
              ),
            ),

            const SizedBox(height: 12),
            AdminSectionTile(
              title: 'Reset to Defaults',
              subtitle: 'Restore original factory brand settings',
              icon: Icons.restore,
              iconColor: BrandColors.danger,
              onTap: () => _confirmReset(context),
            ),
          ],
        ),
      ),
    );
  }

  void _confirmReset(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reset All Config to Defaults?'),
        content: const Text(
          'This will revert app name, theme colors, and settings back to original factory defaults.\n\n'
          'আপনি কি সব ব্র্যান্ডিং ও থিম ডিফল্ট অবস্থায় ফিরিয়ে নিতে চান?',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: BrandColors.danger),
            onPressed: () async {
              Navigator.pop(ctx);
              await AppConfigNotifier.instance.resetToDefaults();
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('App configuration reset to original defaults!')),
                );
              }
            },
            child: const Text('Reset'),
          ),
        ],
      ),
    );
  }
}

