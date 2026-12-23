import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../../core/services/firebase_safe_helper.dart';
import '../../domain/entities/audit_entry.dart';

class AdminAuditRepository {
  final FirebaseFirestore? _firestore;
  static final List<AuditEntry> _localAuditCache = [];

  AdminAuditRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseSafeHelper.firestore;

  Future<void> logAction(AuditEntry entry) async {
    _localAuditCache.insert(0, entry);
    if (_firestore == null) return;
    try {
      await _firestore.collection('adminAuditLog').doc(entry.id).set(entry.toMap());
    } catch (_) {
      // Local cache maintains audit even offline per Section 11.4
    }
  }

  Future<List<AuditEntry>> fetchLogs({String category = 'All'}) async {
    if (_firestore != null) {
      try {
        final snapshot = await _firestore
            .collection('adminAuditLog')
            .orderBy('timestamp', descending: true)
            .limit(100)
            .get();

        final list = snapshot.docs.map((d) => AuditEntry.fromMap(d.data(), d.id)).toList();
        if (list.isNotEmpty) {
          _localAuditCache.clear();
          _localAuditCache.addAll(list);
        }
      } catch (_) {}
    }

    if (category == 'All') {
      return List.unmodifiable(_localAuditCache);
    }
    return _localAuditCache
        .where((e) => e.category.toLowerCase() == category.toLowerCase())
        .toList();
  }
}

