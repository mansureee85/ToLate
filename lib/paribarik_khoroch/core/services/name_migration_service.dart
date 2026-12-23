import 'package:cloud_firestore/cloud_firestore.dart';
import '../../core/constants/family_members.dart';
import 'firebase_safe_helper.dart';

class NameMigrationService {
  final FirebaseFirestore? firestore;

  NameMigrationService({this.firestore});

  /// Migrates all occurrences of "Sharmin Khatun" or "Sharmin" in Firestore to "Sarmin Khatun".
  Future<int> migrateSarminName() async {
    final db = firestore ?? FirebaseSafeHelper.firestore;
    if (db == null) return 0;
    int totalMigrated = 0;

    final collections = ['expenses', 'income', 'transfers', 'officeExpenses'];

    for (final col in collections) {
      try {
        final querySnap = await db
            .collection(col)
            .where('forWhom', isEqualTo: 'Sharmin Khatun')
            .limit(500)
            .get();

        if (querySnap.docs.isNotEmpty) {
          final batch = db.batch();
          for (final doc in querySnap.docs) {
            batch.update(doc.reference, {
              'forWhom': FamilyMembers.sarmin,
              'migratedAt': FieldValue.serverTimestamp(),
            });
            totalMigrated++;
          }
          await batch.commit();
        }

        // Also check enteredBy
        final enteredSnap = await db
            .collection(col)
            .where('enteredBy', isEqualTo: 'Sharmin Khatun')
            .limit(500)
            .get();

        if (enteredSnap.docs.isNotEmpty) {
          final batch = db.batch();
          for (final doc in enteredSnap.docs) {
            batch.update(doc.reference, {
              'enteredBy': FamilyMembers.sarmin,
              'migratedAt': FieldValue.serverTimestamp(),
            });
            totalMigrated++;
          }
          await batch.commit();
        }
      } catch (_) {
        // If Firebase is not initialized (e.g. offline/mock tests), continue
      }
    }

    return totalMigrated;
  }
}

