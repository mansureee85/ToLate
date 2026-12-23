import 'package:cloud_firestore/cloud_firestore.dart';
import '../../domain/entities/admin_role.dart';
import '../../domain/entities/app_config.dart';
import '../../../../core/config/app_config_notifier.dart';
import '../../../../core/services/firebase_safe_helper.dart';

class AdminConfigRepository {
  final FirebaseFirestore? _firestore;

  AdminConfigRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseSafeHelper.firestore;

  // Initial setup for Mansur Rahman as initial Super Admin per Section 1.2
  static const String initialSuperAdminId = 'mansur_rahman_admin';
  static const String initialSuperAdminEmail = 'mansur.rahman.dev@gmail.com';
  static const String initialSuperAdminName = 'Mansur Rahman';

  Future<void> ensureInitialSuperAdmin() async {
    if (_firestore == null) return;
    try {
      final doc = await _firestore.collection('adminConfig').doc('admins').collection('users').doc(initialSuperAdminId).get();
      if (!doc.exists) {
        await _firestore.collection('adminConfig').doc('admins').collection('users').doc(initialSuperAdminId).set({
          'userId': initialSuperAdminId,
          'email': initialSuperAdminEmail,
          'displayName': initialSuperAdminName,
          'role': 'superAdmin',
          'addedAt': DateTime.now().toIso8601String(),
          'addedBy': 'system',
          'isActive': true,
        });
      }
    } catch (_) {}
  }

  Future<List<AdminUser>> getAdmins() async {
    if (_firestore != null) {
      try {
        final snapshot = await _firestore.collection('adminConfig').doc('admins').collection('users').get();
        if (snapshot.docs.isNotEmpty) {
          return snapshot.docs.map((d) => AdminUser.fromMap(d.data(), d.id)).toList();
        }
      } catch (_) {}
    }
    return [
      AdminUser(
        userId: initialSuperAdminId,
        email: initialSuperAdminEmail,
        displayName: initialSuperAdminName,
        role: AdminRoleType.superAdmin,
        addedAt: DateTime(2026, 1, 1),
        addedBy: 'system',
        isActive: true,
      ),
    ];
  }

  Future<void> addAdmin(AdminUser user) async {
    if (_firestore != null) {
      try {
        await _firestore
            .collection('adminConfig')
            .doc('admins')
            .collection('users')
            .doc(user.userId)
            .set(user.toMap(), SetOptions(merge: true));
      } catch (_) {}
    }
  }

  Future<void> removeAdmin(String userId) async {
    final admins = await getAdmins();
    final superAdmins = admins.where((a) => a.role == AdminRoleType.superAdmin && a.isActive).toList();
    final target = admins.firstWhere((a) => a.userId == userId, orElse: () => admins.first);

    // Rule: Cannot remove the last Super Admin per Section 7.3 & 21
    if (target.role == AdminRoleType.superAdmin && superAdmins.length <= 1) {
      throw Exception('Cannot remove the last Super Admin');
    }

    if (_firestore != null) {
      try {
        await _firestore
            .collection('adminConfig')
            .doc('admins')
            .collection('users')
            .doc(userId)
            .delete();
      } catch (_) {}
    }
  }

  Future<void> saveBranding(BrandingConfig branding) async {
    await AppConfigNotifier.instance.updateBranding(branding);
  }

  Future<void> saveTheme(ThemeConfig theme) async {
    await AppConfigNotifier.instance.updateTheme(theme);
  }

  Future<void> saveContent(ContentConfig content) async {
    await AppConfigNotifier.instance.updateContent(content);
  }

  Future<void> saveFeatureFlags(FeatureFlags flags) async {
    await AppConfigNotifier.instance.updateFeatureFlags(flags);
  }

  Future<void> resetAll() async {
    await AppConfigNotifier.instance.resetToDefaults();
  }
}
