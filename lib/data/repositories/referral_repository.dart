import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/errors/app_error.dart';

/// Tracks 5-friend referral invites and unlocks Free 7-Day Featured Boost Credits.
class ReferralRepository extends ChangeNotifier {
  static const String _storageKey = 'tolate_referral_state_v1';
  static const int targetFriendsPerBoost = 5;

  final List<String> _invitedFriends = [];
  int _freeBoostCredits = 0;
  String? _appliedFriendCode;

  ReferralRepository() {
    _load();
  }

  List<String> get invitedFriends => List.unmodifiable(_invitedFriends);
  int get totalInvitedCount => _invitedFriends.length;
  int get currentCycleProgress => _invitedFriends.length % targetFriendsPerBoost;
  int get remainingForNextBoost => targetFriendsPerBoost - currentCycleProgress;
  int get freeBoostCredits => _freeBoostCredits;
  String? get appliedFriendCode => _appliedFriendCode;

  /// Generates a clean, stable referral code for any user ID.
  String referralCodeForUser(String userId) {
    final clean = userId.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '').toUpperCase();
    final suffix = clean.length >= 5
        ? clean.substring(clean.length - 5)
        : clean.padRight(5, '7');
    return 'TL-$suffix';
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_storageKey);
      if (raw == null || raw.isEmpty) return;
      final map = jsonDecode(raw) as Map<String, dynamic>;
      _invitedFriends
        ..clear()
        ..addAll(
          (map['invitedFriends'] as List<dynamic>? ?? []).map((e) => e.toString()),
        );
      _freeBoostCredits = (map['freeBoostCredits'] as num?)?.toInt() ?? 0;
      _appliedFriendCode = map['appliedFriendCode'] as String?;
      notifyListeners();
    } catch (_) {}
  }

  Future<void> _save() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _storageKey,
        jsonEncode({
          'invitedFriends': _invitedFriends,
          'freeBoostCredits': _freeBoostCredits,
          'appliedFriendCode': _appliedFriendCode,
        }),
      );
    } catch (_) {}
  }

  /// Records a referred friend; every 5th friend automatically unlocks 1 Free Boost Credit.
  Future<bool> recordInvitedFriend(String friendIdentifier) async {
    final clean = friendIdentifier.trim();
    if (clean.isEmpty) {
      throw const ValidationError('বন্ধুর নাম বা মোবাইল নম্বর লিখুন।');
    }
    if (_invitedFriends.any((f) => f.toLowerCase() == clean.toLowerCase())) {
      throw const ValidationError('এই বন্ধুটি ইতোমধ্যেই আপনার রেফারেল তালিকায় যুক্ত আছেন।');
    }

    _invitedFriends.insert(0, clean);
    final unlockedBoost = _invitedFriends.length % targetFriendsPerBoost == 0;
    if (unlockedBoost) {
      _freeBoostCredits++;
    }
    notifyListeners();
    await _save();
    return unlockedBoost;
  }

  /// Applies another user's referral code once.
  Future<void> applyFriendReferralCode({
    required String ownCode,
    required String enteredCode,
  }) async {
    final normalized = enteredCode.trim().toUpperCase();
    if (!normalized.startsWith('TL-') || normalized.length < 7) {
      throw const ValidationError('সঠিক রেফারেল কোড দিন (যেমন: TL-8492A)।');
    }
    if (normalized == ownCode.toUpperCase()) {
      throw const ValidationError('নিজের রেফারেল কোড নিজে ব্যবহার করা যাবে না।');
    }
    if (_appliedFriendCode != null) {
      throw const ValidationError('আপনি ইতোমধ্যেই একটি রেফারেল কোড ব্যবহার করেছেন।');
    }

    _appliedFriendCode = normalized;
    notifyListeners();
    await _save();
  }

  /// Consumes 1 free featured boost credit when boosting a property listing.
  Future<bool> consumeFreeBoostCredit() async {
    if (_freeBoostCredits <= 0) return false;
    _freeBoostCredits--;
    notifyListeners();
    await _save();
    return true;
  }
}
