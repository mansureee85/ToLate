import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'cloud_sync_service.dart';

class LearnedVoiceRule {
  final String transcript;
  final String itemKey;
  final String category;
  final String forWhom;
  final String paidBy;
  final bool isOffice;
  final bool isReimbursable;
  final String eventName;
  final String updatedAtIso;

  const LearnedVoiceRule({
    required this.transcript,
    required this.itemKey,
    required this.category,
    required this.forWhom,
    required this.paidBy,
    required this.isOffice,
    required this.isReimbursable,
    required this.eventName,
    required this.updatedAtIso,
  });

  Map<String, dynamic> toMap() => {
        'transcript': transcript,
        'itemKey': itemKey,
        'category': category,
        'forWhom': forWhom,
        'paidBy': paidBy,
        'isOffice': isOffice,
        'isReimbursable': isReimbursable,
        'eventName': eventName,
        'updatedAtIso': updatedAtIso,
      };

  factory LearnedVoiceRule.fromMap(Map<String, dynamic> m) => LearnedVoiceRule(
        transcript: (m['transcript'] ?? '').toString(),
        itemKey: (m['itemKey'] ?? '').toString(),
        category: (m['category'] ?? '').toString(),
        forWhom: (m['forWhom'] ?? '').toString(),
        paidBy: (m['paidBy'] ?? '').toString(),
        isOffice: m['isOffice'] == true,
        isReimbursable: m['isReimbursable'] == true,
        eventName: (m['eventName'] ?? '').toString(),
        updatedAtIso: (m['updatedAtIso'] ?? '').toString(),
      );
}

/// Self-Learning Voice Memory:
/// Records every correction the user makes before saving a voice entry,
/// syncs it locally + to Firestore, and automatically applies it on future voice inputs
/// (both via instant local matching AND Gemini few-shot prompting).
class VoiceLearningService {
  static final VoiceLearningService instance = VoiceLearningService._();
  VoiceLearningService._();

  static const _prefKey = 'voice_learning_memory_v1';
  static const _maxEntries = 80;

  List<LearnedVoiceRule> _entries = [];
  bool _initialized = false;

  List<LearnedVoiceRule> get entries => List.unmodifiable(_entries);

  static String _norm(String s) => s
      .toLowerCase()
      .replaceAll('য়', 'য়')
      .replaceAll('ড়', 'ড়')
      .replaceAll('ঢ়', 'ঢ়')
      .replaceAll(RegExp(r'[0-9০-৯৳,\.\-।!?]+'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();

  static const _stopWords = {
    'টাকা', 'টাকার', 'আজকে', 'আজ', 'গতকাল', 'কাল', 'কালকে', 'কিনলাম', 'কিনেছি',
    'খরচ', 'দিয়েছি', 'দিয়েছি', 'দিলাম', 'করেছি', 'করলাম', 'থেকে', 'জন্য', 'এর',
    'ও', 'আর', 'এবং', 'একটা', 'একটি', 'পকেট', 'তাকা', 'taka', 'tk', 'for', 'from',
  };

  static Set<String> _keywords(String s) => _norm(s)
      .split(' ')
      .where((w) => w.length >= 2 && !_stopWords.contains(w))
      .toSet();

  Future<void> init() async {
    if (_initialized) return;
    _initialized = true;
    await _loadCache();
    await refresh();
  }

  Future<void> _loadCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_prefKey);
      if (raw == null || raw.isEmpty) return;
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        _entries = decoded
            .whereType<Map>()
            .map((e) => LearnedVoiceRule.fromMap(Map<String, dynamic>.from(e)))
            .toList();
      }
    } catch (_) {}
  }

  Future<void> _saveCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefKey, jsonEncode(_entries.map((e) => e.toMap()).toList()));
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
          .doc('voice_learning_memory')
          .get();
      if (!doc.exists || doc.data() == null) return;
      final rawList = doc.data()!['entries'];
      if (rawList is List) {
        final remote = rawList
            .whereType<Map>()
            .map((e) => LearnedVoiceRule.fromMap(Map<String, dynamic>.from(e)))
            .toList();
        if (remote.isNotEmpty) {
          _entries = remote.take(_maxEntries).toList();
          await _saveCache();
        }
      }
    } catch (_) {}
  }

  /// Compares initial AI snapshot vs final saved values.
  /// If the user corrected any field, remembers it locally + in Firestore.
  Future<void> recordCorrection({
    required String transcript,
    required String item,
    required Map<String, dynamic> initialAi,
    required Map<String, dynamic> finalSaved,
  }) async {
    final cleanTranscript = transcript.trim();
    if (cleanTranscript.isEmpty) return;

    final changed = (initialAi['category'] ?? '') != (finalSaved['category'] ?? '') ||
        (initialAi['forWhom'] ?? '') != (finalSaved['forWhom'] ?? '') ||
        (initialAi['paidBy'] ?? '') != (finalSaved['paidBy'] ?? '') ||
        (initialAi['isOffice'] == true) != (finalSaved['isOffice'] == true) ||
        (initialAi['isReimbursable'] == true) != (finalSaved['isReimbursable'] == true) ||
        (initialAi['eventName'] ?? '') != (finalSaved['eventName'] ?? '');

    if (!changed) return;

    final cleanItem = _norm(item.isNotEmpty ? item : cleanTranscript);
    if (cleanItem.isEmpty) return;

    final rule = LearnedVoiceRule(
      transcript: cleanTranscript,
      itemKey: cleanItem,
      category: (finalSaved['category'] ?? '').toString().trim(),
      forWhom: (finalSaved['forWhom'] ?? '').toString().trim(),
      paidBy: (finalSaved['paidBy'] ?? '').toString().trim(),
      isOffice: finalSaved['isOffice'] == true,
      isReimbursable: finalSaved['isReimbursable'] == true,
      eventName: (finalSaved['eventName'] ?? '').toString().trim(),
      updatedAtIso: DateTime.now().toIso8601String(),
    );

    _entries.removeWhere((e) => e.itemKey == cleanItem || _norm(e.transcript) == _norm(cleanTranscript));
    _entries.insert(0, rule);
    if (_entries.length > _maxEntries) {
      _entries = _entries.sublist(0, _maxEntries);
    }
    await _saveCache();

    try {
      if (Firebase.apps.isEmpty) return;
      final familyCode = CloudSyncService.instance.familyCode;
      await FirebaseFirestore.instance
          .collection('families')
          .doc(familyCode)
          .collection('ai_config')
          .doc('voice_learning_memory')
          .set({
        'entries': _entries.map((e) => e.toMap()).toList(),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (_) {}
  }

  /// Instant offline/local match against previously taught user corrections.
  LearnedVoiceRule? findBestMatch(String rawSpokenText, String parsedItem) {
    if (_entries.isEmpty) return null;
    final normText = _norm(rawSpokenText);
    final normItem = _norm(parsedItem);
    final queryWords = _keywords('$rawSpokenText $parsedItem');

    // 1. Exact itemKey match or direct containment
    for (final e in _entries) {
      if (e.itemKey.isEmpty) continue;
      if (normItem.isNotEmpty && e.itemKey == normItem) return e;
      if (e.itemKey.length >= 3 && normText.contains(e.itemKey)) return e;
    }

    // 2. High keyword overlap (>= 60%)
    if (queryWords.isEmpty) return null;
    LearnedVoiceRule? best;
    double bestScore = 0.0;
    for (final e in _entries) {
      final targetWords = _keywords('${e.transcript} ${e.itemKey}');
      if (targetWords.isEmpty) continue;
      final common = queryWords.intersection(targetWords).length;
      if (common == 0) continue;
      final score = common / (targetWords.length < queryWords.length ? targetWords.length : queryWords.length);
      if (score >= 0.65 && score > bestScore) {
        bestScore = score;
        best = e;
      }
    }
    return best;
  }

  /// Few-shot learned examples injected into Gemini prompts so AI generalizes user preferences.
  String getFewShotPromptAddition() {
    if (_entries.isEmpty) return '';
    final buf = StringBuffer('\nUser Past Corrections (LEARNED PREFERENCES - ALWAYS FOLLOW):\n');
    for (final e in _entries.take(15)) {
      buf.write('- "${e.transcript}" => category: "${e.category}", forWhom: "${e.forWhom}", paidBy: "${e.paidBy}", isOffice: ${e.isOffice}, isReimbursable: ${e.isReimbursable}');
      if (e.eventName.isNotEmpty) buf.write(', event: "${e.eventName}"');
      buf.writeln();
    }
    return buf.toString();
  }
}
