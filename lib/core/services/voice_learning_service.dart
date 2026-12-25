import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';
import 'firebase_service.dart';

/// A single learned voice correction rule: when a user corrects an AI-filled field
/// after voice dictation, ToLate remembers the mapping and applies it automatically next time.
class VoiceCorrectionRule {
  final String id;
  final String domain; // 'residence', 'property', 'expense', 'income'
  final String field; // 'area', 'upazila', 'district', 'category', 'member', 'paymentMethod', etc.
  final String triggerPhrase; // Normalized spoken phrase or keywords
  final List<String> keywords; // Extracted meaningful tokens for fuzzy matching
  final String? aiGuessedValue;
  final String correctedValue;
  final int hitCount;
  final DateTime updatedAt;

  const VoiceCorrectionRule({
    required this.id,
    required this.domain,
    required this.field,
    required this.triggerPhrase,
    required this.keywords,
    this.aiGuessedValue,
    required this.correctedValue,
    this.hitCount = 1,
    required this.updatedAt,
  });

  VoiceCorrectionRule copyWith({
    String? triggerPhrase,
    List<String>? keywords,
    String? aiGuessedValue,
    String? correctedValue,
    int? hitCount,
    DateTime? updatedAt,
  }) {
    return VoiceCorrectionRule(
      id: id,
      domain: domain,
      field: field,
      triggerPhrase: triggerPhrase ?? this.triggerPhrase,
      keywords: keywords ?? this.keywords,
      aiGuessedValue: aiGuessedValue ?? this.aiGuessedValue,
      correctedValue: correctedValue ?? this.correctedValue,
      hitCount: hitCount ?? this.hitCount,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'domain': domain,
        'field': field,
        'triggerPhrase': triggerPhrase,
        'keywords': keywords,
        'aiGuessedValue': aiGuessedValue,
        'correctedValue': correctedValue,
        'hitCount': hitCount,
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory VoiceCorrectionRule.fromJson(Map<String, dynamic> json) {
    return VoiceCorrectionRule(
      id: (json['id'] ?? '').toString(),
      domain: (json['domain'] ?? 'general').toString(),
      field: (json['field'] ?? '').toString(),
      triggerPhrase: (json['triggerPhrase'] ?? '').toString(),
      keywords: (json['keywords'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .where((e) => e.isNotEmpty)
              .toList() ??
          const [],
      aiGuessedValue: json['aiGuessedValue']?.toString(),
      correctedValue: (json['correctedValue'] ?? '').toString(),
      hitCount: (json['hitCount'] as num?)?.toInt() ?? 1,
      updatedAt: DateTime.tryParse((json['updatedAt'] ?? '').toString()) ??
          DateTime.now(),
    );
  }
}

/// Self-Learning Voice Memory across ToLate & Paribarik Khoroch.
/// Learns from user corrections on Save, applies learned rules instantly on future
/// voice inputs, injects top rules into Gemini AI prompts, and syncs across devices.
class VoiceLearningService extends ChangeNotifier {
  VoiceLearningService._();
  static final VoiceLearningService instance = VoiceLearningService._();

  static const String _storageKey = 'tolate_voice_learning_rules_v1';
  static const int _maxRules = 120;

  // Common Bangla/English stop words ignored when matching voice tokens
  static const Set<String> _stopWords = {
    'আমি', 'আমার', 'জন্য', 'দিয়ে', 'দিয়ে', 'থেকে', 'হলো', 'হয়েছে', 'হয়েছে',
    'করেছি', 'করেছে', 'টাকা', 'টাকার', 'খরচ', 'আয়', 'আয়', 'আজ', 'আজকে',
    'কাল', 'গতকাল', 'একটা', 'একটি', 'দুই', 'তিন', 'চার', 'পাঁচ', 'বাসা',
    'বাসায়', 'থাকি', 'থাকা', 'ফ্ল্যাট', 'রুম', 'ভাড়া', 'ভাড়া', 'নম্বর',
    'নাম', 'এলাকা', 'থানা', 'জেলা', 'বিভাগ', 'the', 'for', 'from', 'and',
    'with', 'bdt', 'taka', 'tk', 'my', 'in', 'at', 'to', 'of', 'a', 'an',
  };

  final List<VoiceCorrectionRule> _rules = [];
  bool _initialized = false;
  String? _activeUserId;

  List<VoiceCorrectionRule> get rules => List.unmodifiable(_rules);

  Future<void> init({String? userId}) async {
    if (userId != null && userId.isNotEmpty) {
      _activeUserId = userId;
    }
    if (!_initialized) {
      await _loadLocal();
      _initialized = true;
    }
    if (_activeUserId != null && _activeUserId!.isNotEmpty) {
      await syncFromCloud(_activeUserId!);
    }
  }

  Future<void> _loadLocal() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_storageKey);
      if (raw == null || raw.isEmpty) return;
      final list = jsonDecode(raw) as List<dynamic>;
      _rules
        ..clear()
        ..addAll(list
            .map((e) => VoiceCorrectionRule.fromJson(e as Map<String, dynamic>))
            .where((r) => r.field.isNotEmpty && r.correctedValue.isNotEmpty));
      notifyListeners();
    } catch (_) {}
  }

  Future<void> _saveLocal() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _storageKey,
        jsonEncode(_rules.map((r) => r.toJson()).toList()),
      );
    } catch (_) {}
  }

  Future<void> syncFromCloud(String userId) async {
    _activeUserId = userId;
    if (!FirebaseService.isConfigured || userId.isEmpty) return;
    try {
      final doc = await FirebaseFirestore.instance
          .collection('tolate_voice_learning')
          .doc(userId)
          .get()
          .timeout(const Duration(seconds: 5));
      if (!doc.exists || doc.data() == null) return;
      final rawList = doc.data()!['rules'] as List<dynamic>?;
      if (rawList == null) return;
      bool changed = false;
      for (final item in rawList) {
        try {
          final remote = VoiceCorrectionRule.fromJson(item as Map<String, dynamic>);
          if (remote.field.isEmpty || remote.correctedValue.isEmpty) continue;
          final idx = _rules.indexWhere((r) =>
              r.domain == remote.domain &&
              r.field == remote.field &&
              r.triggerPhrase == remote.triggerPhrase);
          if (idx == -1) {
            _rules.add(remote);
            changed = true;
          } else if (remote.updatedAt.isAfter(_rules[idx].updatedAt)) {
            _rules[idx] = remote;
            changed = true;
          }
        } catch (_) {}
      }
      if (changed) {
        _trimAndSort();
        await _saveLocal();
        notifyListeners();
      }
    } catch (_) {}
  }

  Future<void> _syncToCloud() async {
    final uid = _activeUserId;
    if (!FirebaseService.isConfigured || uid == null || uid.isEmpty) return;
    try {
      await FirebaseFirestore.instance
          .collection('tolate_voice_learning')
          .doc(uid)
          .set({
        'rules': _rules.map((r) => r.toJson()).toList(),
        'updatedAt': DateTime.now().toIso8601String(),
      }, SetOptions(merge: true)).timeout(const Duration(seconds: 4));
    } catch (_) {}
  }

  String _normalize(String text) {
    return text
        .toLowerCase()
        .replaceAll(RegExp(r'[^\p{L}\p{N}\s]', unicode: true), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  List<String> _extractKeywords(String text) {
    final norm = _normalize(text);
    if (norm.isEmpty) return const [];
    final tokens = norm
        .split(' ')
        .where((t) =>
            t.length >= 2 &&
            !_stopWords.contains(t) &&
            !RegExp(r'^\d+$').hasMatch(t))
        .toSet()
        .toList();
    return tokens.take(8).toList();
  }

  /// Compares what AI filled after voice dictation against what the user actually saved.
  /// Any field corrected by the user is automatically learned for future voice inputs.
  /// Returns the number of newly learned/updated rules.
  Future<int> recordCorrections({
    required String domain,
    required String spokenTranscript,
    required Map<String, String?> aiPredicted,
    required Map<String, String?> userFinal,
  }) async {
    if (!_initialized) await init();
    final normTranscript = _normalize(spokenTranscript);
    if (normTranscript.length < 2) return 0;

    final keywords = _extractKeywords(spokenTranscript);
    if (keywords.isEmpty) return 0;

    int learnedCount = 0;
    final now = DateTime.now();

    for (final entry in userFinal.entries) {
      final field = entry.key;
      final finalVal = (entry.value ?? '').trim();
      final aiVal = (aiPredicted[field] ?? '').trim();

      if (finalVal.isEmpty) continue;
      if (finalVal.toLowerCase() == aiVal.toLowerCase()) continue;

      // Look for an existing rule with same domain + field + overlapping phrase
      final existingIdx = _rules.indexWhere((r) =>
          r.domain == domain &&
          r.field == field &&
          (r.triggerPhrase == normTranscript ||
              _keywordSimilarity(r.keywords, keywords) >= 0.75));

      if (existingIdx != -1) {
        final old = _rules[existingIdx];
        _rules[existingIdx] = old.copyWith(
          triggerPhrase: normTranscript,
          keywords: keywords,
          aiGuessedValue: aiVal.isNotEmpty ? aiVal : old.aiGuessedValue,
          correctedValue: finalVal,
          hitCount: old.hitCount + 1,
          updatedAt: now,
        );
      } else {
        _rules.insert(
          0,
          VoiceCorrectionRule(
            id: const Uuid().v4(),
            domain: domain,
            field: field,
            triggerPhrase: normTranscript,
            keywords: keywords,
            aiGuessedValue: aiVal.isNotEmpty ? aiVal : null,
            correctedValue: finalVal,
            hitCount: 1,
            updatedAt: now,
          ),
        );
      }
      learnedCount++;
    }

    if (learnedCount > 0) {
      _trimAndSort();
      notifyListeners();
      await _saveLocal();
      await _syncToCloud();
    }
    return learnedCount;
  }

  /// Applies matching learned rules for [domain] and [spokenTranscript] on top of
  /// AI predictions. Returns a map of field -> overridden corrected value.
  Map<String, String> findLearnedOverrides({
    required String domain,
    required String spokenTranscript,
    Map<String, String?> aiPredicted = const {},
  }) {
    final normTranscript = _normalize(spokenTranscript);
    if (normTranscript.isEmpty) return const {};
    final spokenKeywords = _extractKeywords(spokenTranscript);

    final domainRules = _rules.where((r) => r.domain == domain).toList();
    if (domainRules.isEmpty) return const {};

    final overrides = <String, String>{};
    final bestScoreByField = <String, double>{};

    for (final rule in domainRules) {
      double score = 0.0;

      // Exact phrase match
      if (normTranscript == rule.triggerPhrase ||
          normTranscript.contains(rule.triggerPhrase) ||
          rule.triggerPhrase.contains(normTranscript)) {
        score = 1.0;
      } else {
        score = _keywordSimilarity(rule.keywords, spokenKeywords);
      }

      // Extra boost if AI just made the exact same wrong guess on a similar phrase
      final aiVal = (aiPredicted[rule.field] ?? '').trim().toLowerCase();
      if (rule.aiGuessedValue != null &&
          aiVal.isNotEmpty &&
          aiVal == rule.aiGuessedValue!.toLowerCase() &&
          score >= 0.4) {
        score += 0.25;
      }

      if (score >= 0.6) {
        final prevBest = bestScoreByField[rule.field] ?? 0.0;
        if (score > prevBest) {
          bestScoreByField[rule.field] = score;
          overrides[rule.field] = rule.correctedValue;
        }
      }
    }

    return overrides;
  }

  /// Builds concise few-shot correction hints to inject directly into Gemini AI prompts.
  String buildPromptHints({required String domain, int maxItems = 12}) {
    final domainRules = _rules
        .where((r) => r.domain == domain)
        .take(maxItems)
        .toList();
    if (domainRules.isEmpty) return '';

    final buf = StringBuffer();
    buf.writeln('\nUSER LEARNED CORRECTIONS (MUST FOLLOW STRICTLY):');
    for (final r in domainRules) {
      final wrongPart = (r.aiGuessedValue != null && r.aiGuessedValue!.isNotEmpty)
          ? ' (NOT "${r.aiGuessedValue}")'
          : '';
      buf.writeln(
        '- When user says "${r.triggerPhrase}", set ${r.field} = "${r.correctedValue}"$wrongPart.',
      );
    }
    return buf.toString();
  }

  double _keywordSimilarity(List<String> a, List<String> b) {
    if (a.isEmpty || b.isEmpty) return 0.0;
    final setA = a.toSet();
    final setB = b.toSet();
    int matches = 0;
    for (final token in setA) {
      if (setB.contains(token) ||
          setB.any((other) =>
              other.length >= 3 &&
              token.length >= 3 &&
              (other.contains(token) || token.contains(other)))) {
        matches++;
      }
    }
    final denom = setA.length < setB.length ? setA.length : setB.length;
    return denom == 0 ? 0.0 : matches / denom;
  }

  void _trimAndSort() {
    _rules.sort((a, b) {
      final hitCmp = b.hitCount.compareTo(a.hitCount);
      if (hitCmp != 0) return hitCmp;
      return b.updatedAt.compareTo(a.updatedAt);
    });
    if (_rules.length > _maxRules) {
      _rules.removeRange(_maxRules, _rules.length);
    }
  }

  Future<void> deleteRule(String id) async {
    _rules.removeWhere((r) => r.id == id);
    notifyListeners();
    await _saveLocal();
    await _syncToCloud();
  }

  Future<void> clearAllRules() async {
    _rules.clear();
    notifyListeners();
    await _saveLocal();
    await _syncToCloud();
  }
}
