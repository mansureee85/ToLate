import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';
import '../../data/repositories/auth_repository.dart';
import '../../data/repositories/community_members_repository.dart';
import '../../data/repositories/interaction_repository.dart';
import '../../data/repositories/property_repository.dart';
import '../../data/repositories/tenant_residence_repository.dart';
import '../../paribarik_khoroch/core/services/cloud_sync_service.dart';
import 'push_notification_service.dart';
import 'voice_learning_service.dart';

/// Unified post-login & cross-device cloud sync trigger.
/// Ensures that logging into the same account on a second phone pulls
/// profile, photos, roles, current residence, chats, and finance data from Firestore.
class UserDataSyncService {
  static Future<void> syncAfterLogin(BuildContext context) async {
    final authRepo = context.read<AuthRepository>();
    final uid = authRepo.currentUser?.id;
    if (uid == null || uid.isEmpty) return;

    final residenceRepo = context.read<TenantResidenceRepository>();
    final interactionRepo = context.read<InteractionRepository>();
    final propertyRepo = context.read<PropertyRepository>();
    final membersRepo = context.read<CommunityMembersRepository>();
    final pushService = context.read<PushNotificationService>();

    interactionRepo.bindRealtimeUser(uid);
    pushService.bindRealtimeUser(uid);

    await Future.wait([
      authRepo.syncProfileFromCloud(),
      residenceRepo.refreshFromCloud(),
      propertyRepo.fetchListingsFromCloud(),
      membersRepo.startListening(uid),
      VoiceLearningService.instance.init(userId: uid),
      CloudSyncService.instance.init(),
    ]);
  }
}
