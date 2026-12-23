import 'package:flutter/material.dart';
import '../../../../core/config/app_config_notifier.dart';
import '../../../../core/constants/brand_colors.dart';
import '../../domain/entities/audit_entry.dart';
import '../../data/repositories/admin_config_repository.dart';
import '../../data/repositories/admin_audit_repository.dart';
import '../widgets/admin_guard.dart';
import '../widgets/theme_preview_card.dart';
import '../widgets/color_preset_grid.dart';
import '../widgets/color_picker_field.dart';
import '../widgets/save_changes_bar.dart';

class AdminThemeScreen extends StatefulWidget {
  const AdminThemeScreen({super.key});

  @override
  State<AdminThemeScreen> createState() => _AdminThemeScreenState();
}

class _AdminThemeScreenState extends State<AdminThemeScreen> {
  final _repo = AdminConfigRepository();
  final _auditRepo = AdminAuditRepository();

  late String _primaryColor;
  late String _accentColor;
  late String _successColor;
  late String _dangerColor;
  late String _warningColor;
  late String _infoColor;
  late bool _enableDarkMode;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final theme = AppConfigNotifier.instance.value.theme;
    _primaryColor = theme.primaryColor;
    _accentColor = theme.accentColor;
    _successColor = theme.successColor;
    _dangerColor = theme.dangerColor;
    _warningColor = theme.warningColor;
    _infoColor = theme.infoColor;
    _enableDarkMode = theme.enableDarkMode;
  }

  Future<void> _saveChanges() async {
    setState(() => _isSaving = true);
    final oldTheme = AppConfigNotifier.instance.value.theme;
    final newTheme = oldTheme.copyWith(
      primaryColor: _primaryColor,
      accentColor: _accentColor,
      successColor: _successColor,
      dangerColor: _dangerColor,
      warningColor: _warningColor,
      infoColor: _infoColor,
      enableDarkMode: _enableDarkMode,
      version: oldTheme.version + 1,
    );

    await _repo.saveTheme(newTheme);

    // Audit log entry per Section 9.2
    final audit = AuditEntry(
      id: 'audit_${DateTime.now().millisecondsSinceEpoch}',
      action: 'updateTheme',
      category: 'theme',
      fieldChanged: 'Theme Colors & Mode',
      oldValue: oldTheme.toMap(),
      newValue: newTheme.toMap(),
      performedBy: 'admin_mansur',
      performedByName: 'Mansur Rahman',
      performedByRole: 'superAdmin',
      timestamp: DateTime.now(),
    );
    await _auditRepo.logAction(audit);

    setState(() => _isSaving = false);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Theme colors updated live across the app!')),
      );
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AdminGuard(
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Theme & Color Palette'),
          backgroundColor: BrandColors.primary,
          foregroundColor: Colors.white,
        ),
        body: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  const Text(
                    'Live Theme Preview',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: BrandColors.textSecondary),
                  ),
                  const SizedBox(height: 8),
                  ThemePreviewCard(
                    primaryHex: _primaryColor,
                    accentHex: _accentColor,
                    successHex: _successColor,
                    dangerHex: _dangerColor,
                  ),
                  const SizedBox(height: 20),

                  const Text(
                    'Primary Brand Color Presets',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: BrandColors.textSecondary),
                  ),
                  const SizedBox(height: 8),
                  ColorPresetGrid(
                    selectedColorHex: _primaryColor,
                    onSelect: (hex) => setState(() => _primaryColor = hex),
                  ),
                  const SizedBox(height: 20),

                  // Custom Primary Picker
                  ColorPickerField(
                    label: 'Primary Brand Color',
                    hexValue: _primaryColor,
                    onChanged: (hex) => setState(() => _primaryColor = hex),
                  ),

                  // Accent Picker
                  ColorPickerField(
                    label: 'Accent / Gold Color',
                    hexValue: _accentColor,
                    onChanged: (hex) => setState(() => _accentColor = hex),
                  ),

                  const SizedBox(height: 12),
                  const Text(
                    'Semantic Action Colors',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: BrandColors.textSecondary),
                  ),
                  const SizedBox(height: 8),

                  ColorPickerField(
                    label: 'Success / Income Color',
                    hexValue: _successColor,
                    onChanged: (hex) => setState(() => _successColor = hex),
                  ),
                  ColorPickerField(
                    label: 'Danger / Expense Color',
                    hexValue: _dangerColor,
                    onChanged: (hex) => setState(() => _dangerColor = hex),
                  ),
                  ColorPickerField(
                    label: 'Warning Color',
                    hexValue: _warningColor,
                    onChanged: (hex) => setState(() => _warningColor = hex),
                  ),
                  ColorPickerField(
                    label: 'Info Color',
                    hexValue: _infoColor,
                    onChanged: (hex) => setState(() => _infoColor = hex),
                  ),

                  const SizedBox(height: 10),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Dark Mode Support', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                    subtitle: const Text('Allow dark appearance theme across screens', style: TextStyle(fontSize: 12)),
                    value: _enableDarkMode,
                    activeThumbColor: BrandColors.primary,
                    onChanged: (val) => setState(() => _enableDarkMode = val),
                  ),
                ],
              ),
            ),
            SaveChangesBar(
              onSave: _saveChanges,
              isSaving: _isSaving,
              onReset: () {
                final def = AppConfigNotifier.instance.value.theme;
                setState(() {
                  _primaryColor = def.primaryColor;
                  _accentColor = def.accentColor;
                  _successColor = def.successColor;
                  _dangerColor = def.dangerColor;
                  _warningColor = def.warningColor;
                  _infoColor = def.infoColor;
                  _enableDarkMode = def.enableDarkMode;
                });
              },
            ),
          ],
        ),
      ),
    );
  }
}

