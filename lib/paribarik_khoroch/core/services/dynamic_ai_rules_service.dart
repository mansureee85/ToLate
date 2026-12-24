import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'cloud_sync_service.dart';

/// Fetches dynamic AI voice parsing rules from Firestore (`families/{familyCode}/ai_config/voice_rules`)
/// and caches them locally in SharedPreferences so fixes apply instantly without APK reinstall.
class DynamicAiRulesService {
  static final DynamicAiRulesService instance = DynamicAiRulesService._();
  DynamicAiRulesService._();

  static const _prefRulesKey = 'dynamic_ai_voice_rules_v1';
  static const _prefExtraPromptKey = 'dynamic_ai_voice_extra_prompt_v1';

  List<String> _rules = [];
  String _extraPrompt = '';
  bool _initialized = false;

  List<String> get rules => List.unmodifiable(_rules);

  Future<void> init() async {
    if (_initialized) return;
    _initialized = true;
    await _loadFromCache();
    await refresh();
  }

  Future<void> _loadFromCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_prefRulesKey);
      if (raw != null && raw.isNotEmpty) {
        final decoded = jsonDecode(raw);
        if (decoded is List) {
          _rules = decoded.map((e) => e.toString().trim()).where((e) => e.isNotEmpty).toList();
        }
      }
      _extraPrompt = prefs.getString(_prefExtraPromptKey) ?? '';
    } catch (_) {}
  }

  Future<void> refresh() async {
    try {
      if (Firebase.apps.isEmpty) return;
      final familyCode = CloudSyncService.instance.familyCode;
      final doc = await FirebaseFirestore.instance
          .collection('families')
          .doc(familyCode)
          .collection('ai_config')
          .doc('voice_rules')
          .get();
      if (!doc.exists || doc.data() == null) return;
      final data = doc.data()!;
      final rawRules = data['rules'];
      final newRules = rawRules is List
          ? rawRules.map((e) => e.toString().trim()).where((e) => e.isNotEmpty).toList()
          : <String>[];
      final newExtra = (data['extraPrompt'] ?? '').toString().trim();

      _rules = newRules;
      _extraPrompt = newExtra;

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefRulesKey, jsonEncode(_rules));
      await prefs.setString(_prefExtraPromptKey, _extraPrompt);
    } catch (_) {}
  }

  /// Formatted rules block to inject into Gemini voice prompts.
  String getPromptAddition() {
    if (_rules.isEmpty && _extraPrompt.isEmpty) return '';
    final buf = StringBuffer('\nAdditional Dynamic User Rules (MUST FOLLOW STRICTLY):\n');
    for (int i = 0; i < _rules.length; i++) {
      buf.writeln('- ${_rules[i]}');
    }
    if (_extraPrompt.isNotEmpty) {
      buf.writeln(_extraPrompt);
    }
    return buf.toString();
  }
}
