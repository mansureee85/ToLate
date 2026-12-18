import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';
import '../models/rent_payment_model.dart';

/// Repository managing Monthly Rent Paid/Due records and Digital Receipts
/// between landlords and verified tenants.
class RentLedgerRepository extends ChangeNotifier {
  static const String _storageKey = 'tolate_rent_ledger_v1';

  final List<RentPaymentModel> _records = [];

  RentLedgerRepository() {
    _loadPersisted();
  }

  List<RentPaymentModel> get records => List.unmodifiable(_records);

  Future<void> _loadPersisted() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_storageKey);
      if (raw == null || raw.isEmpty) return;
      final decoded = jsonDecode(raw) as List<dynamic>;
      _records
        ..clear()
        ..addAll(
          decoded.map((e) => RentPaymentModel.fromJson(e as Map<String, dynamic>)),
        );
      notifyListeners();
    } catch (_) {}
  }

  Future<void> _savePersisted() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _storageKey,
        jsonEncode(_records.map((r) => r.toJson()).toList()),
      );
    } catch (_) {}
  }

  Future<RentPaymentModel> addMonthlyRecord({
    required String connectionId,
    required String listingId,
    required String listingTitle,
    required String ownerUserId,
    required String ownerName,
    required String tenantUserId,
    required String tenantName,
    required String monthLabel,
    required double amount,
    bool isPaid = false,
  }) async {
    final now = DateTime.now();
    final receiptNo =
        'TL-${now.year}${now.month.toString().padLeft(2, '0')}-${now.millisecondsSinceEpoch.toString().substring(8)}';

    final record = RentPaymentModel(
      id: const Uuid().v4(),
      connectionId: connectionId,
      listingId: listingId,
      listingTitle: listingTitle,
      ownerUserId: ownerUserId,
      ownerName: ownerName,
      tenantUserId: tenantUserId,
      tenantName: tenantName,
      monthLabel: monthLabel.trim(),
      amount: amount,
      isPaid: isPaid,
      paidAt: isPaid ? now : null,
      receiptNumber: receiptNo,
      createdAt: now,
    );

    _records.insert(0, record);
    notifyListeners();
    await _savePersisted();
    return record;
  }

  Future<void> togglePaidStatus(String recordId) async {
    final idx = _records.indexWhere((r) => r.id == recordId);
    if (idx == -1) return;
    final old = _records[idx];
    final nextPaid = !old.isPaid;
    _records[idx] = old.copyWith(
      isPaid: nextPaid,
      paidAt: nextPaid ? DateTime.now() : null,
    );
    notifyListeners();
    await _savePersisted();
  }

  List<RentPaymentModel> getRecordsForUser(String userId) {
    return _records
        .where((r) => r.ownerUserId == userId || r.tenantUserId == userId)
        .toList();
  }
}
