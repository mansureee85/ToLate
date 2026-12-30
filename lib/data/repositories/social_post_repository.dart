import 'dart:async';
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';
import '../../core/services/firebase_service.dart';
import '../../core/services/push_notification_service.dart';

/// Public Facebook-style comment on a listing or community post, supporting `@mentions`.
class PostCommentModel {
  final String id;
  final String targetId; // listingId, kindergartenId, or wifiProviderId
  final String authorUserId;
  final String authorName;
  final String? authorPhotoUrl;
  final String text;
  final List<String> mentionedNames;
  final DateTime createdAt;

  const PostCommentModel({
    required this.id,
    required this.targetId,
    required this.authorUserId,
    required this.authorName,
    this.authorPhotoUrl,
    required this.text,
    this.mentionedNames = const [],
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'targetId': targetId,
        'authorUserId': authorUserId,
        'authorName': authorName,
        'authorPhotoUrl': authorPhotoUrl,
        'text': text,
        'mentionedNames': mentionedNames,
        'createdAt': createdAt.toIso8601String(),
      };

  factory PostCommentModel.fromJson(Map<String, dynamic> json) => PostCommentModel(
        id: json['id'] as String? ?? '',
        targetId: json['targetId'] as String? ?? '',
        authorUserId: json['authorUserId'] as String? ?? '',
        authorName: json['authorName'] as String? ?? '',
        authorPhotoUrl: json['authorPhotoUrl'] as String?,
        text: json['text'] as String? ?? '',
        mentionedNames:
            (json['mentionedNames'] as List<dynamic>?)?.map((e) => e.toString()).toList() ??
                const [],
        createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ?? DateTime.now(),
      );
}

/// Manages Facebook-style Likes, Public Comments with `@mentions`, and Share counts.
class SocialPostRepository extends ChangeNotifier {
  static const String _likesKey = 'tolate_post_likes_v1';
  static const String _commentsKey = 'tolate_post_comments_v1';
  static const String _sharesKey = 'tolate_post_shares_v1';

  // targetId -> Set of userIds who liked
  final Map<String, Set<String>> _likesByTarget = {};
  // targetId -> Set of userIds who viewed
  final Map<String, Set<String>> _viewersByTarget = {};
  // targetId -> List of comments
  final Map<String, List<PostCommentModel>> _commentsByTarget = {};
  // targetId -> share count
  final Map<String, int> _sharesByTarget = {};
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _socialSub;

  SocialPostRepository() {
    _init();
  }

  Future<void> _init() async {
    await _load();
    _startRealtimeSocialSync();
  }

  /// Real-time Firestore listener so every user sees everyone's Likes & Comments live.
  void _startRealtimeSocialSync() {
    try {
      final firestore = FirebaseService.firestore;
      if (firestore == null || !FirebaseService.isConfigured) return;
      _socialSub?.cancel();
      _socialSub = firestore.collection('tolate_post_social').snapshots().listen(
        (snapshot) {
          final cloudTargetIds = <String>{};
          for (final doc in snapshot.docs) {
            final targetId = doc.id;
            cloudTargetIds.add(targetId);
            final data = doc.data();

            final cloudLikes = (data['likes'] as List<dynamic>? ?? const [])
                .map((e) => e.toString())
                .toSet();
            final localLikes = _likesByTarget[targetId] ?? const <String>{};
            _likesByTarget[targetId] = {...localLikes, ...cloudLikes};

            final cloudViewers = (data['viewers'] as List<dynamic>? ?? const [])
                .map((e) => e.toString())
                .toSet();
            final localViewers = _viewersByTarget[targetId] ?? const <String>{};
            _viewersByTarget[targetId] = {...localViewers, ...cloudViewers};

            final cloudComments = (data['comments'] as List<dynamic>? ?? const [])
                .whereType<Map<String, dynamic>>()
                .map(PostCommentModel.fromJson)
                .toList();
            final mergedMap = <String, PostCommentModel>{
              for (final c in (_commentsByTarget[targetId] ?? const <PostCommentModel>[]))
                c.id: c,
              for (final c in cloudComments) c.id: c,
            };
            _commentsByTarget[targetId] = mergedMap.values.toList()
              ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

            if (mergedMap.length > cloudComments.length ||
                _likesByTarget[targetId]!.length > cloudLikes.length ||
                _viewersByTarget[targetId]!.length > cloudViewers.length) {
              _pushTargetToCloud(targetId);
            }

            if (data['shares'] is num) {
              _sharesByTarget[targetId] = (data['shares'] as num).toInt();
            }
          }

          // Backfill any locally stored likes/comments not yet pushed to Firestore
          final allLocalTargets = <String>{
            ..._likesByTarget.keys,
            ..._commentsByTarget.keys,
          };
          for (final tid in allLocalTargets) {
            if (!cloudTargetIds.contains(tid)) {
              _pushTargetToCloud(tid);
            }
          }

          _save();
          notifyListeners();
        },
        onError: (_) {},
      );
    } catch (_) {}
  }

  Future<void> _pushTargetToCloud(String targetId) async {
    try {
      final firestore = FirebaseService.firestore;
      if (firestore == null || !FirebaseService.isConfigured) return;
      await firestore.collection('tolate_post_social').doc(targetId).set({
        'likes': (_likesByTarget[targetId] ?? const <String>{}).toList(),
        'viewers': (_viewersByTarget[targetId] ?? const <String>{}).toList(),
        'comments': (_commentsByTarget[targetId] ?? const <PostCommentModel>[])
            .map((c) => c.toJson())
            .toList(),
        'shares': _sharesByTarget[targetId] ?? 0,
        'updatedAt': DateTime.now().toIso8601String(),
      }, SetOptions(merge: true)).timeout(const Duration(seconds: 4));
    } catch (_) {}
  }

  @override
  void dispose() {
    _socialSub?.cancel();
    super.dispose();
  }

  /// Extracts `@mention` tokens (supports both English & Bangla names).
  static List<String> extractMentions(String text) {
    final matches = RegExp(r'@([\w\u0980-\u09FF._-]+)').allMatches(text);
    final names = <String>{};
    for (final m in matches) {
      final token = m.group(1)?.trim();
      if (token != null && token.isNotEmpty) {
        names.add(token);
      }
    }
    return names.toList();
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final rawLikes = prefs.getString(_likesKey);
      if (rawLikes != null && rawLikes.isNotEmpty) {
        final decoded = jsonDecode(rawLikes) as Map<String, dynamic>;
        _likesByTarget.clear();
        decoded.forEach((k, v) {
          _likesByTarget[k] = (v as List<dynamic>).map((e) => e.toString()).toSet();
        });
      }
      final rawComments = prefs.getString(_commentsKey);
      if (rawComments != null && rawComments.isNotEmpty) {
        final decoded = jsonDecode(rawComments) as Map<String, dynamic>;
        _commentsByTarget.clear();
        decoded.forEach((k, v) {
          _commentsByTarget[k] = (v as List<dynamic>)
              .map((e) => PostCommentModel.fromJson(e as Map<String, dynamic>))
              .toList();
        });
      }
      final rawShares = prefs.getString(_sharesKey);
      if (rawShares != null && rawShares.isNotEmpty) {
        final decoded = jsonDecode(rawShares) as Map<String, dynamic>;
        _sharesByTarget.clear();
        decoded.forEach((k, v) {
          _sharesByTarget[k] = (v as num).toInt();
        });
      }
      notifyListeners();
    } catch (_) {}
  }

  Future<void> _save() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _likesKey,
        jsonEncode(_likesByTarget.map((k, v) => MapEntry(k, v.toList()))),
      );
      await prefs.setString(
        _commentsKey,
        jsonEncode(
          _commentsByTarget.map((k, v) => MapEntry(k, v.map((c) => c.toJson()).toList())),
        ),
      );
      await prefs.setString(_sharesKey, jsonEncode(_sharesByTarget));
    } catch (_) {}
  }

  // --- Likes ---

  int getLikeCount(String targetId) => _likesByTarget[targetId]?.length ?? 0;

  List<String> getLikedUserIds(String targetId) =>
      List.unmodifiable(_likesByTarget[targetId] ?? const <String>{});

  bool isLikedBy(String targetId, String userId) =>
      _likesByTarget[targetId]?.contains(userId) ?? false;

  // --- Unique Viewers (synced to Firestore so counts never drop!) ---

  int getViewerCount(String targetId) => _viewersByTarget[targetId]?.length ?? 0;

  List<String> getViewerUserIds(String targetId) =>
      List.unmodifiable(_viewersByTarget[targetId] ?? const <String>{});

  Future<void> recordView(String targetId, String? userId) async {
    if (userId == null || userId.isEmpty || userId == 'guest') return;
    final set = _viewersByTarget.putIfAbsent(targetId, () => <String>{});
    if (set.add(userId)) {
      notifyListeners();
      await _save();
      unawaited(_pushTargetToCloud(targetId));
    }
  }

  Future<bool> toggleLike(
    String targetId,
    String userId, {
    String? actorName,
    String? ownerUserId,
    String? postTitle,
  }) async {
    final set = _likesByTarget.putIfAbsent(targetId, () => <String>{});
    final bool nowLiked;
    if (set.contains(userId)) {
      set.remove(userId);
      nowLiked = false;
    } else {
      set.add(userId);
      nowLiked = true;
    }
    notifyListeners();
    await _save();
    unawaited(_pushTargetToCloud(targetId));

    if (nowLiked &&
        ownerUserId != null &&
        ownerUserId.isNotEmpty &&
        ownerUserId != userId) {
      final who = (actorName != null && actorName.trim().isNotEmpty)
          ? actorName.trim()
          : 'একজন ইউজার';
      final titleSnippet = (postTitle != null && postTitle.trim().isNotEmpty)
          ? postTitle.trim()
          : 'আপনার পোস্ট';
      unawaited(
        PushNotificationService.sendCloudAlert(
          targetUserId: ownerUserId,
          titleBn: '❤️ $who আপনার পোস্টে লাইক দিয়েছেন',
          titleEn: '❤️ $who liked your post',
          bodyBn: titleSnippet,
          bodyEn: titleSnippet,
          category: 'like',
          targetRoute: '/property/$targetId',
        ),
      );
    }
    return nowLiked;
  }

  // --- Comments & @Mentions ---

  List<PostCommentModel> getComments(String targetId) =>
      List.unmodifiable(_commentsByTarget[targetId] ?? const []);

  int getCommentCount(String targetId) => _commentsByTarget[targetId]?.length ?? 0;

  Future<PostCommentModel> addComment({
    required String targetId,
    required String authorUserId,
    required String authorName,
    String? authorPhotoUrl,
    required String text,
    String? ownerUserId,
    String? postTitle,
  }) async {
    final cleaned = text.trim();
    final comment = PostCommentModel(
      id: const Uuid().v4(),
      targetId: targetId,
      authorUserId: authorUserId,
      authorName: authorName,
      authorPhotoUrl: authorPhotoUrl,
      text: cleaned,
      mentionedNames: extractMentions(cleaned),
      createdAt: DateTime.now(),
    );
    _commentsByTarget.putIfAbsent(targetId, () => []).insert(0, comment);
    notifyListeners();
    await _save();
    unawaited(_pushTargetToCloud(targetId));

    if (ownerUserId != null &&
        ownerUserId.isNotEmpty &&
        ownerUserId != authorUserId) {
      unawaited(
        PushNotificationService.sendCloudAlert(
          targetUserId: ownerUserId,
          titleBn: '💬 $authorName আপনার পোস্টে কমেন্ট করেছেন',
          titleEn: '💬 $authorName commented on your post',
          bodyBn: cleaned,
          bodyEn: cleaned,
          category: 'comment',
          targetRoute: '/property/$targetId',
        ),
      );
    }
    return comment;
  }

  /// Returns known user display names for `@mention` autocomplete suggestions.
  List<String> getMentionSuggestions(String query, {Iterable<String> extraNames = const []}) {
    final names = <String>{...extraNames};
    for (final list in _commentsByTarget.values) {
      for (final c in list) {
        if (c.authorName.trim().isNotEmpty) {
          names.add(c.authorName.trim());
        }
      }
    }
    final q = query.trim().toLowerCase();
    final sorted = names.where((n) => n.isNotEmpty).toList()..sort();
    if (q.isEmpty) return sorted.take(8).toList();
    return sorted.where((n) => n.toLowerCase().contains(q)).take(8).toList();
  }

  // --- Share Count ---

  int getShareCount(String targetId) => _sharesByTarget[targetId] ?? 0;

  Future<void> recordShare(String targetId) async {
    _sharesByTarget[targetId] = (_sharesByTarget[targetId] ?? 0) + 1;
    notifyListeners();
    await _save();
    unawaited(_pushTargetToCloud(targetId));
  }
}
