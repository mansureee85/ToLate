import 'package:flutter/material.dart';
import '../../../../core/constants/brand_colors.dart';
import '../../../../core/services/gemini_ai_service.dart';
import '../widgets/admin_guard.dart';

class AdminAiSettingsScreen extends StatefulWidget {
  const AdminAiSettingsScreen({super.key});

  @override
  State<AdminAiSettingsScreen> createState() => _AdminAiSettingsScreenState();
}

class _AdminAiSettingsScreenState extends State<AdminAiSettingsScreen> {
  final _keyController = TextEditingController();
  bool _obscureKey = true;
  bool _isTesting = false;
  bool _isSaving = false;
  String? _statusMessage;
  bool? _isKeyValid;

  @override
  void initState() {
    super.initState();
    _loadKey();
  }

  Future<void> _loadKey() async {
    final currentKey = await GeminiAiService.getApiKey();
    setState(() {
      _keyController.text = currentKey;
    });
  }

  @override
  void dispose() {
    _keyController.dispose();
    super.dispose();
  }

  Future<void> _testKey() async {
    final keyToTest = _keyController.text.trim();
    if (keyToTest.isEmpty) {
      setState(() {
        _statusMessage = 'দয়া করে একটি API Key লিখুন।';
        _isKeyValid = false;
      });
      return;
    }

    setState(() {
      _isTesting = true;
      _statusMessage = 'Testing connection with Google Gemini AI...';
    });

    final success = await GeminiAiService.testApiKey(keyToTest);

    if (mounted) {
      setState(() {
        _isTesting = false;
        _isKeyValid = success;
        _statusMessage = success
            ? '✅ API Key সফলভাবে কাজ করছে! (Google Gemini Connected)'
            : '❌ API Key কাজ করছে না। অনুগ্রহ করে সঠিক Key চেক করুন।';
      });
    }
  }

  Future<void> _saveKey() async {
    final keyToSave = _keyController.text.trim();
    setState(() => _isSaving = true);

    await GeminiAiService.setApiKey(keyToSave);

    if (mounted) {
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Gemini API Key সফলভাবে সংরক্ষণ করা হয়েছে!'),
          backgroundColor: Color(0xFF00897B),
        ),
      );
    }
  }

  Future<void> _resetDefault() async {
    setState(() {
      _keyController.text = GeminiAiService.defaultApiKey;
      _statusMessage = 'Default System API Key বসানো হয়েছে। সংরক্ষণ করতে Save চাপুন।';
      _isKeyValid = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return AdminGuard(
      child: Scaffold(
        appBar: AppBar(
          title: const Text('AI & Gemini API Key Settings'),
          backgroundColor: BrandColors.primary,
          foregroundColor: Colors.white,
        ),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Informational Card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFFEFF6FF),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFBFDBFE)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.auto_awesome, color: Color(0xFF2563EB), size: 24),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Google Gemini AI Configuration',
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Color(0xFF1E3A8A)),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'ভয়েস ইনপুট দিয়ে কথা বললে সরাসরি Gemini AI ব্যবহার করে বাংলায় স্বয়ংক্রিয়ভাবে খরচ ও ক্যাটাগরি শনাক্ত হয়। আপনি চাইলে নিজস্ব Google AI Studio (aistudio.google.com) থেকে নতুন কী এখানে বসিয়ে দিতে পারেন।',
                          style: TextStyle(fontSize: 12.5, color: Colors.blueGrey.shade800, height: 1.4),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // API Key Input Card
            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Gemini API Key',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _keyController,
                      obscureText: _obscureKey,
                      decoration: InputDecoration(
                        hintText: 'Enter your Gemini API Key',
                        border: const OutlineInputBorder(),
                        prefixIcon: const Icon(Icons.vpn_key_outlined),
                        suffixIcon: IconButton(
                          icon: Icon(_obscureKey ? Icons.visibility_off : Icons.visibility),
                          onPressed: () => setState(() => _obscureKey = !_obscureKey),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Test and Reset buttons
                    Row(
                      children: [
                        OutlinedButton.icon(
                          onPressed: _isTesting ? null : _testKey,
                          icon: _isTesting
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                )
                              : const Icon(Icons.network_check, size: 18),
                          label: const Text('Test Connection'),
                        ),
                        const SizedBox(width: 10),
                        TextButton.icon(
                          onPressed: _resetDefault,
                          icon: const Icon(Icons.restart_alt, size: 18),
                          label: const Text('Reset Default'),
                        ),
                      ],
                    ),

                    if (_statusMessage != null) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: _isKeyValid == true
                              ? const Color(0xFFDCFCE7)
                              : (_isKeyValid == false ? const Color(0xFFFEE2E2) : const Color(0xFFF3F4F6)),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          _statusMessage!,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: _isKeyValid == true
                                ? const Color(0xFF166534)
                                : (_isKeyValid == false ? const Color(0xFF991B1B) : Colors.black87),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Save Button
            FilledButton.icon(
              onPressed: _isSaving ? null : _saveKey,
              icon: _isSaving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                    )
                  : const Icon(Icons.save),
              label: const Text('Save API Key (সংরক্ষণ করুন)'),
              style: FilledButton.styleFrom(
                backgroundColor: BrandColors.primary,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

