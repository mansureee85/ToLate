enum ReimbursementStatus {
  pending,
  partial,
  settled;

  String get displayName {
    switch (this) {
      case ReimbursementStatus.pending:
        return 'Pending';
      case ReimbursementStatus.partial:
        return 'Partial';
      case ReimbursementStatus.settled:
        return 'Settled';
    }
  }
}

