import 'dart:async';
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../shared/models/transaction_model.dart';

class CloudSyncService {
  static final CloudSyncService instance = CloudSyncService._();
  CloudSyncService._();

  static const String _prefFamilyCode = 'tolate_finance_sync_code_v2';
  static const String _prefDeletedIds = 'tolate_finance_deleted_ids_v2';

  FirebaseFirestore? _firestore;
  bool _isFirebaseAvailable = false;
  String _familyCode = '';
  final Set<String> _deletedIds = {};
  StreamSubscription? _transactionSubscription;

  bool get isAvailable => _isFirebaseAvailable && _familyCode.isNotEmpty;
  String get familyCode => _familyCode;
  bool isDeletedLocally(String id) => _deletedIds.contains(id);

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    _deletedIds.addAll(prefs.getStringList(_prefDeletedIds) ?? const []);

    try {
      if (Firebase.apps.isNotEmpty) {
        final uid = FirebaseAuth.instance.currentUser?.uid;
        if (uid != null && uid.isNotEmpty) {
          _familyCode = prefs.getString(_prefFamilyCode) ?? 'tolate_user_$uid';
          _firestore = FirebaseFirestore.instance;
          _firestore!.settings = const Settings(
            persistenceEnabled: true,
            cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
          );
          _isFirebaseAvailable = true;
        } else {
          // Local-only until signed in — NEVER sync to any shared family code!
          _familyCode = '';
          _isFirebaseAvailable = false;
        }
      }
    } catch (_) {
      _isFirebaseAvailable = false;
    }
  }

  Future<void> setFamilyCode(String code) async {
    if (code.trim().isEmpty) return;
    _familyCode = code.trim();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefFamilyCode, _familyCode);
  }

  /// Push local transaction to cloud
  Future<void> pushTransaction(TransactionModel transaction) async {
    if (!_isFirebaseAvailable || _firestore == null) return;
    try {
      await _firestore!
          .collection('families')
          .doc(_familyCode)
          .collection('transactions')
          .doc(transaction.id)
          .set(transaction.toMap(), SetOptions(merge: true));
    } catch (_) {}
  }

  /// Sync any pre-existing local transactions up to cloud once on connect
  Future<void> syncLocalTransactionsToCloud(List<TransactionModel> localTxs) async {
    if (!_isFirebaseAvailable || _firestore == null || localTxs.isEmpty) return;
    try {
      final col = _firestore!.collection('families').doc(_familyCode).collection('transactions');
      final existing = await col.get();
      final existingIds = existing.docs.map((d) => d.id).toSet();
      final missing = localTxs.where((t) => !existingIds.contains(t.id)).toList();
      if (missing.isEmpty) return;
      final batch = _firestore!.batch();
      for (final tx in missing) {
        batch.set(col.doc(tx.id), tx.toMap(), SetOptions(merge: true));
      }
      await batch.commit();
    } catch (_) {}
  }

  /// Remove transaction from cloud (and permanently mark locally deleted so sync never resurrects it)
  Future<void> deleteTransaction(String id) async {
    _deletedIds.add(id);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_prefDeletedIds, _deletedIds.toList());
    } catch (_) {}
    if (!_isFirebaseAvailable || _firestore == null) return;
    try {
      await _firestore!
          .collection('families')
          .doc(_familyCode)
          .collection('transactions')
          .doc(id)
          .delete()
          .timeout(const Duration(milliseconds: 800), onTimeout: () {});
    } catch (_) {}
  }

  /// Push full database snapshot to cloud for automatic disaster recovery
  Future<void> pushFullSnapshot(Map<String, dynamic> snapshot) async {
    if (!_isFirebaseAvailable || _firestore == null) return;
    try {
      final doc = _firestore!
          .collection('families')
          .doc(_familyCode)
          .collection('full_backup')
          .doc('latest');
      await doc.set({
        'payload': jsonEncode(snapshot),
        'updatedAt': DateTime.now().toIso8601String(),
      }, SetOptions(merge: true)).timeout(const Duration(seconds: 4), onTimeout: () {});
    } catch (_) {}
  }

  /// Fetch full database snapshot from cloud on fresh install
  Future<Map<String, dynamic>?> fetchFullSnapshot() async {
    if (!_isFirebaseAvailable || _firestore == null) return null;
    try {
      final snap = await _firestore!
          .collection('families')
          .doc(_familyCode)
          .collection('full_backup')
          .doc('latest')
          .get()
          .timeout(const Duration(seconds: 6));
      if (!snap.exists) return null;
      final payload = snap.data()?['payload']?.toString();
      if (payload == null || payload.isEmpty) return null;
      return jsonDecode(payload) as Map<String, dynamic>;
    } catch (_) {
      return null;
    }
  }

  /// Listen to real-time incoming changes from other phones
  void listenToCloudChanges({
    required Function(List<TransactionModel>) onTransactionsUpdated,
  }) {
    if (!_isFirebaseAvailable || _firestore == null) return;

    _transactionSubscription?.cancel();
    _transactionSubscription = _firestore!
        .collection('families')
        .doc(_familyCode)
        .collection('transactions')
        .snapshots()
        .listen((snapshot) {
      final list = snapshot.docs
          .map((doc) => TransactionModel.fromMap(doc.data()))
          .where((t) => !_deletedIds.contains(t.id))
          .toList();
      onTransactionsUpdated(list);
    }, onError: (_) {});
  }

  void dispose() {
    _transactionSubscription?.cancel();
  }
}

