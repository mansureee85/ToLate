import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../core/config/app_config_notifier.dart';
import '../../../../core/constants/brand_colors.dart';
import '../../../../core/widgets/brand_logo_widget.dart';
import '../../domain/entities/audit_entry.dart';
import '../../domain/validators/branding_validator.dart';
import '../../data/repositories/admin_config_repository.dart';
import '../../data/repositories/admin_audit_repository.dart';
import '../widgets/admin_guard.dart';
import '../widgets/splash_preview_card.dart';
import '../widgets/color_picker_field.dart';
import '../widgets/save_changes_bar.dart';

class AdminBrandingScreen extends StatefulWidget {
  const AdminBrandingScreen({super.key});

  @override
  State<AdminBrandingScreen> createState() => _AdminBrandingScreenState();
}

class _AdminBrandingScreenState extends State<AdminBrandingScreen> {
  final _formKey = GlobalKey<FormState>();
  final _repo = AdminConfigRepository();
  final _auditRepo = AdminAuditRepository();

  late TextEditingController _appNameController;
  late TextEditingController _appNameBanglaController;
  late TextEditingController _taglineController;
  late String _splashBgColor;
  late int _splashDuration;
  late bool _showTagline;
  String? _logoPath;
  String? _logoUrl;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final branding = AppConfigNotifier.instance.value.branding;
    _appNameController = TextEditingController(text: branding.appName);
    _appNameBanglaController = TextEditingController(text: branding.appNameBangla);
    _taglineController = TextEditingController(text: branding.tagline);
    _splashBgColor = branding.splashBackgroundColor;
    _splashDuration = branding.splashDurationSeconds;
    _showTagline = branding.showTaglineOnSplash;
    _logoPath = branding.logoStoragePath;
    _logoUrl = branding.logoUrl;
  }

  @override
  void dispose() {
    _appNameController.dispose();
    _appNameBanglaController.dispose();
    _taglineController.dispose();
    super.dispose();
  }

  Future<void> _pickLogo() async {
    final picker = ImagePicker();
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Upload Brand Logo / নতুন লোগো আপলোড',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              ListTile(
                leading: const CircleAvatar(
                  backgroundColor: Color(0xFF3F51B5),
                  foregroundColor: Colors.white,
                  child: Icon(Icons.photo_library),
                ),
                title: const Text('Choose from Gallery (গ্যালারি)'),
                subtitle: const Text('Pick PNG or JPG from photo gallery'),
                onTap: () => Navigator.pop(ctx, ImageSource.gallery),
              ),
              ListTile(
                leading: const CircleAvatar(
                  backgroundColor: Color(0xFF2E7D32),
                  foregroundColor: Colors.white,
                  child: Icon(Icons.camera_alt),
                ),
                title: const Text('Take Photo (ক্যামেরা)'),
                subtitle: const Text('Capture logo image with camera'),
                onTap: () => Navigator.pop(ctx, ImageSource.camera),
              ),
            ],
          ),
        ),
      ),
    );

    if (source == null) return;

    try {
      final picked = await picker.pickImage(source: source, imageQuality: 90);
      if (picked != null) {
        if (!kIsWeb) {
          final file = File(picked.path);
          final bytes = await file.length();
          if (bytes > 5 * 1024 * 1024) {
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Image size must be less than 5 MB')),
              );
            }
            return;
          }
        }

        setState(() {
          _logoPath = picked.path;
          _logoUrl = picked.path;
        });

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Logo selected successfully! Tap Save Changes to apply.')),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to pick logo: $e')),
        );
      }
    }
  }

  Future<void> _saveChanges() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);
    final oldBranding = AppConfigNotifier.instance.value.branding;
    final newBranding = oldBranding.copyWith(
      appName: _appNameController.text.trim(),
      appNameBangla: _appNameBanglaController.text.trim(),
      tagline: _taglineController.text.trim(),
      splashBackgroundColor: _splashBgColor,
      splashDurationSeconds: _splashDuration,
      showTaglineOnSplash: _showTagline,
      logoStoragePath: _logoPath ?? oldBranding.logoStoragePath,
      logoUrl: _logoUrl ?? oldBranding.logoUrl,
      version: oldBranding.version + 1,
    );

    await _repo.saveBranding(newBranding);

    // Audit log entry per Section 9.2
    final audit = AuditEntry(
      id: 'audit_${DateTime.now().millisecondsSinceEpoch}',
      action: 'updateBranding',
      category: 'branding',
      fieldChanged: 'Branding Configuration',
      oldValue: oldBranding.toMap(),
      newValue: newBranding.toMap(),
      performedBy: 'admin_mansur',
      performedByName: 'Mansur Rahman',
      performedByRole: 'superAdmin',
      timestamp: DateTime.now(),
    );
    await _auditRepo.logAction(audit);

    setState(() => _isSaving = false);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Branding changes saved successfully!')),
      );
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AdminGuard(
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Branding Configuration'),
          backgroundColor: BrandColors.primary,
          foregroundColor: Colors.white,
        ),
        body: Form(
          key: _formKey,
          child: Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    const Text(
                      'Live Splash Preview',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: BrandColors.textSecondary),
                    ),
                    const SizedBox(height: 8),
                    SplashPreviewCard(
                      appName: _appNameController.text.isEmpty ? 'Paribarik Khoroch' : _appNameController.text,
                      appNameBangla: _appNameBanglaController.text.isEmpty ? 'পারিবারিক খরচ' : _appNameBanglaController.text,
                      tagline: _taglineController.text,
                      bgColorHex: _splashBgColor,
                      showTagline: _showTagline,
                      logoPath: _logoPath,
                      logoUrl: _logoUrl,
                    ),
                    const SizedBox(height: 16),

                    // Logo Upload & Preview Card (Section 3.1 & 3.4)
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFE5E7EB)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'App Logo / লোগো',
                                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                              ),
                              if (_logoPath != null && _logoPath!.isNotEmpty)
                                TextButton.icon(
                                  onPressed: () {
                                    setState(() {
                                      _logoPath = '';
                                      _logoUrl = '';
                                    });
                                  },
                                  icon: const Icon(Icons.refresh, size: 16, color: BrandColors.danger),
                                  label: const Text('Reset Logo', style: TextStyle(color: BrandColors.danger, fontSize: 12)),
                                ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Container(
                                width: 76,
                                height: 76,
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF3F4F6),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: Colors.black12),
                                ),
                                child: Center(
                                  child: (_logoPath != null && _logoPath!.isNotEmpty && !kIsWeb && File(_logoPath!).existsSync())
                                      ? ClipRRect(
                                          borderRadius: BorderRadius.circular(10),
                                          child: Image.file(
                                            File(_logoPath!),
                                            width: 72,
                                            height: 72,
                                            fit: BoxFit.contain,
                                          ),
                                        )
                                      : (_logoUrl != null && _logoUrl!.isNotEmpty && _logoUrl!.startsWith('http'))
                                          ? ClipRRect(
                                              borderRadius: BorderRadius.circular(10),
                                              child: Image.network(
                                                _logoUrl!,
                                                width: 72,
                                                height: 72,
                                                fit: BoxFit.contain,
                                              ),
                                            )
                                          : const BrandLogoWidget(size: 56, showBackground: true),
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    FilledButton.icon(
                                      onPressed: _pickLogo,
                                      icon: const Icon(Icons.cloud_upload_outlined, size: 18),
                                      label: const Text('Upload New Logo'),
                                      style: FilledButton.styleFrom(
                                        backgroundColor: BrandColors.primary,
                                        foregroundColor: Colors.white,
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    const Text(
                                      '• PNG or JPG image\n• Min 512×512 px (Transparent or solid bg)',
                                      style: TextStyle(fontSize: 11, color: BrandColors.textSecondary, height: 1.3),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // App Name (English)
                    TextFormField(
                      controller: _appNameController,
                      decoration: const InputDecoration(
                        labelText: 'App Name (English)',
                        hintText: 'Paribarik Khoroch',
                      ),
                      validator: BrandingValidator.validateAppName,
                      onChanged: (_) => setState(() {}),
                    ),
                    const SizedBox(height: 14),

                    // App Name (Bangla)
                    TextFormField(
                      controller: _appNameBanglaController,
                      decoration: const InputDecoration(
                        labelText: 'App Name (Bangla)',
                        hintText: 'পারিবারিক খরচ',
                      ),
                      validator: BrandingValidator.validateAppNameBangla,
                      onChanged: (_) => setState(() {}),
                    ),
                    const SizedBox(height: 14),

                    // Tagline
                    TextFormField(
                      controller: _taglineController,
                      maxLines: 2,
                      decoration: const InputDecoration(
                        labelText: 'Tagline',
                        hintText: 'পরিবার, অফিস, ঋণ — সব হিসাব এক অ্যাপে।',
                      ),
                      validator: BrandingValidator.validateTagline,
                      onChanged: (_) => setState(() {}),
                    ),
                    const SizedBox(height: 16),

                    // Splash Background Color
                    ColorPickerField(
                      label: 'Splash Background Color',
                      hexValue: _splashBgColor,
                      onChanged: (val) => setState(() => _splashBgColor = val),
                    ),
                    const SizedBox(height: 10),

                    // Splash Duration Slider
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Splash Screen Duration', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                      subtitle: Text('$_splashDuration seconds'),
                      trailing: SizedBox(
                        width: 160,
                        child: Slider(
                          value: _splashDuration.toDouble(),
                          min: 1,
                          max: 6,
                          divisions: 5,
                          label: '$_splashDuration s',
                          activeColor: BrandColors.primary,
                          onChanged: (val) => setState(() => _splashDuration = val.round()),
                        ),
                      ),
                    ),

                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Show Tagline on Splash', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                      value: _showTagline,
                      activeThumbColor: BrandColors.primary,
                      onChanged: (val) => setState(() => _showTagline = val),
                    ),
                  ],
                ),
              ),
              SaveChangesBar(
                onSave: _saveChanges,
                isSaving: _isSaving,
                onReset: () {
                  final def = AppConfigNotifier.instance.value.branding;
                  setState(() {
                    _appNameController.text = def.appName;
                    _appNameBanglaController.text = def.appNameBangla;
                    _taglineController.text = def.tagline;
                    _splashBgColor = def.splashBackgroundColor;
                    _splashDuration = def.splashDurationSeconds;
                    _showTagline = def.showTaglineOnSplash;
                    _logoPath = def.logoStoragePath;
                    _logoUrl = def.logoUrl;
                  });
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

