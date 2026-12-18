import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tolate/data/models/tenancy_connection_model.dart';
import 'package:tolate/data/repositories/tenancy_repository.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('TenancyRepository friend-request verification flow', () {
    test('tenant cannot review until owner accepts, and keeps review rights after moving out', () async {
      final repo = TenancyRepository();

      // 1. Tenant sends friend-request-style tenancy request
      final req = await repo.sendTenancyRequest(
        listingId: 'listing_1',
        listingTitle: 'রাজশাহী ২ বেড ফ্ল্যাট',
        ownerUserId: 'owner_1',
        ownerName: 'করিম সাহেব',
        tenantUserId: 'tenant_1',
        tenantName: 'রহিম',
      );

      expect(req.status, TenancyConnectionStatus.pending);
      expect(repo.pendingOwnerRequestCount('owner_1'), 1);
      expect(
        repo.canUserReviewListing(userId: 'tenant_1', listingId: 'listing_1'),
        isFalse,
      );

      // 2. Owner accepts request -> tenant becomes verified activeTenant
      await repo.acceptTenancyRequest(req.id);
      expect(repo.pendingOwnerRequestCount('owner_1'), 0);
      expect(
        repo.canUserReviewListing(userId: 'tenant_1', listingId: 'listing_1'),
        isTrue,
      );

      // 3. Tenant moves out -> becomes formerTenant, STILL keeps review rights
      await repo.markTenantMovedOut(req.id);
      final updated = repo.getConnectionForTenantAndListing(
        tenantUserId: 'tenant_1',
        listingId: 'listing_1',
      );
      expect(updated?.status, TenancyConnectionStatus.formerTenant);
      expect(updated?.isFormerTenant, isTrue);
      expect(
        repo.canUserReviewListing(userId: 'tenant_1', listingId: 'listing_1'),
        isTrue,
      );
    });

    test('declined tenant cannot write review', () async {
      final repo = TenancyRepository();
      final req = await repo.sendTenancyRequest(
        listingId: 'listing_2',
        listingTitle: 'ধানমন্ডি বাসা',
        ownerUserId: 'owner_2',
        ownerName: 'মালিক',
        tenantUserId: 'tenant_2',
        tenantName: 'অন্য ইউজার',
      );

      await repo.declineTenancyRequest(req.id);
      expect(
        repo.canUserReviewListing(userId: 'tenant_2', listingId: 'listing_2'),
        isFalse,
      );
    });
  });
}
