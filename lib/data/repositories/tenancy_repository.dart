import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';
import '../../core/errors/app_error.dart';
import '../models/tenancy_connection_model.dart';

/// Repository managing friend-request-style tenancy verification requests
/// between tenants and property owners.
class TenancyRepository extends ChangeNotifier {
  static const String _storageKey = 'tolate_tenancy_connections_v1';

  final List<TenancyConnectionModel> _connections = [];

  TenancyRepository() {
    _loadPersisted();
  }

  List<TenancyConnectionModel> get connections =>
      List.unmodifiable(_connections);

  Future<void> _loadPersisted() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_storageKey);
      if (raw == null || raw.isEmpty) return;
      final decoded = jsonDecode(raw) as List<dynamic>;
      _connections
        ..clear()
        ..addAll(
          decoded.map(
            (e) => TenancyConnectionModel.fromJson(e as Map<String, dynamic>),
          ),
        );
      notifyListeners();
    } catch (_) {
      // Keep empty list safely on corrupted cache.
    }
  }

  Future<void> _savePersisted() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final encoded = jsonEncode(_connections.map((c) => c.toJson()).toList());
      await prefs.setString(_storageKey, encoded);
    } catch (_) {
      // Non-fatal persistence error.
    }
  }

  /// Sends a friend-request-style tenancy confirmation request to the owner.
  Future<TenancyConnectionModel> sendTenancyRequest({
    required String listingId,
    required String listingTitle,
    String? buildingId,
    String? unitId,
    required String ownerUserId,
    required String ownerName,
    required String tenantUserId,
    required String tenantName,
    String? tenantPhotoUrl,
  }) async {
    if (tenantUserId == ownerUserId) {
      throw const ValidationError(
        'আপনি নিজের বাসায় ভাড়াটিয়া হিসেবে অনুরোধ পাঠাতে পারবেন না।',
      );
    }

    final existingIndex = _connections.indexWhere(
      (c) => c.listingId == listingId && c.tenantUserId == tenantUserId,
    );

    if (existingIndex != -1) {
      final existing = _connections[existingIndex];
      if (existing.status == TenancyConnectionStatus.pending) {
        throw const ValidationError(
          'আপনি ইতোমধ্যেই এই বাসার জন্য ভাড়াটিয়া যাচাই অনুরোধ পাঠিয়েছেন।',
        );
      }
      if (existing.canWriteReview) {
        return existing;
      }
      // Allow re-requesting if previously declined
      final renewed = TenancyConnectionModel(
        id: existing.id,
        listingId: listingId,
        listingTitle: listingTitle,
        buildingId: buildingId,
        unitId: unitId,
        ownerUserId: ownerUserId,
        ownerName: ownerName,
        tenantUserId: tenantUserId,
        tenantName: tenantName,
        tenantPhotoUrl: tenantPhotoUrl,
        status: TenancyConnectionStatus.pending,
        requestedAt: DateTime.now(),
      );
      _connections[existingIndex] = renewed;
      notifyListeners();
      await _savePersisted();
      return renewed;
    }

    final connection = TenancyConnectionModel(
      id: const Uuid().v4(),
      listingId: listingId,
      listingTitle: listingTitle,
      buildingId: buildingId,
      unitId: unitId,
      ownerUserId: ownerUserId,
      ownerName: ownerName,
      tenantUserId: tenantUserId,
      tenantName: tenantName,
      tenantPhotoUrl: tenantPhotoUrl,
      status: TenancyConnectionStatus.pending,
      requestedAt: DateTime.now(),
    );

    _connections.insert(0, connection);
    notifyListeners();
    await _savePersisted();
    return connection;
  }

  /// Owner accepts the tenant's request, proving real tenancy.
  Future<void> acceptTenancyRequest(String connectionId) async {
    final index = _connections.indexWhere((c) => c.id == connectionId);
    if (index == -1) return;
    _connections[index] = _connections[index].copyWith(
      status: TenancyConnectionStatus.activeTenant,
      acceptedAt: DateTime.now(),
    );
    notifyListeners();
    await _savePersisted();
  }

  /// Owner declines the tenant's request.
  Future<void> declineTenancyRequest(String connectionId) async {
    final index = _connections.indexWhere((c) => c.id == connectionId);
    if (index == -1) return;
    _connections[index] = _connections[index].copyWith(
      status: TenancyConnectionStatus.declined,
    );
    notifyListeners();
    await _savePersisted();
  }

  /// Marks an active tenant as moved out (`formerTenant`).
  /// They still retain verified review rights so they can leave honest feedback.
  Future<void> markTenantMovedOut(String connectionId) async {
    final index = _connections.indexWhere((c) => c.id == connectionId);
    if (index == -1) return;
    if (_connections[index].status != TenancyConnectionStatus.activeTenant) {
      return;
    }
    _connections[index] = _connections[index].copyWith(
      status: TenancyConnectionStatus.formerTenant,
      endedAt: DateTime.now(),
    );
    notifyListeners();
    await _savePersisted();
  }

  /// Returns the tenant's connection for a specific listing (if any).
  TenancyConnectionModel? getConnectionForTenantAndListing({
    required String tenantUserId,
    required String listingId,
    String? buildingId,
    String? unitId,
  }) {
    for (final c in _connections) {
      if (c.tenantUserId != tenantUserId) continue;
      if (c.listingId == listingId) return c;
      if (unitId != null && c.unitId == unitId) return c;
      if (buildingId != null && c.buildingId == buildingId) return c;
    }
    return null;
  }

  /// True only if [userId] is an accepted current or former tenant of the property.
  bool canUserReviewListing({
    required String userId,
    required String listingId,
    String? buildingId,
    String? unitId,
  }) {
    final conn = getConnectionForTenantAndListing(
      tenantUserId: userId,
      listingId: listingId,
      buildingId: buildingId,
      unitId: unitId,
    );
    return conn?.canWriteReview ?? false;
  }

  /// Incoming pending friend-request-style notifications for a property owner.
  List<TenancyConnectionModel> getPendingRequestsForOwner(String ownerUserId) {
    return _connections
        .where(
          (c) =>
              c.ownerUserId == ownerUserId &&
              c.status == TenancyConnectionStatus.pending,
        )
        .toList();
  }

  /// All connections involving [userId] (either as owner or as tenant).
  List<TenancyConnectionModel> getConnectionsForUser(String userId) {
    return _connections
        .where((c) => c.ownerUserId == userId || c.tenantUserId == userId)
        .toList();
  }

  /// Count of pending owner approvals for badge display.
  int pendingOwnerRequestCount(String userId) {
    return getPendingRequestsForOwner(userId).length;
  }
}
