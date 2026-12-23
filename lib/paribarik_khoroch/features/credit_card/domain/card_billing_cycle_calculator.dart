import '../../../shared/enums/transaction_type.dart';
import '../../../shared/models/credit_card_model.dart';
import '../../../shared/models/transaction_model.dart';

class CardBillingSummary {
  final DateTime lastStatementDate;
  final DateTime currentDueDate;
  final DateTime nextStatementDate;
  final DateTime nextDueDate;
  final double currentBilledDue;
  final double nextCycleUnbilled;
  final double unrecordedBalance;
  final List<TransactionModel> cardTransactions;

  const CardBillingSummary({
    required this.lastStatementDate,
    required this.currentDueDate,
    required this.nextStatementDate,
    required this.nextDueDate,
    required this.currentBilledDue,
    required this.nextCycleUnbilled,
    required this.unrecordedBalance,
    required this.cardTransactions,
  });

  bool isBilledDate(DateTime date) {
    final cutoff = DateTime(lastStatementDate.year, lastStatementDate.month, lastStatementDate.day, 13, 0);
    return date.isBefore(cutoff);
  }
}

class CardBillingCycleCalculator {
  static bool matchesCard(TransactionModel tx, CreditCardModel card) {
    final nameLower = card.name.toLowerCase();
    final idLower = card.id.toLowerCase();
    final paidLower = tx.paidBy.toLowerCase();
    final recLower = (tx.receivedTo ?? '').toLowerCase();
    final isCardTx = tx.type == TransactionType.creditCardPurchase ||
        tx.type == TransactionType.creditCardCashAdvance ||
        tx.type == TransactionType.creditCardPayment;
    if (!isCardTx) return false;
    return paidLower == nameLower || paidLower == idLower || recLower == nameLower || recLower == idLower;
  }

  static CardBillingSummary calculate({
    required CreditCardModel card,
    required List<TransactionModel> allTransactions,
    DateTime? referenceDate,
  }) {
    final now = referenceDate ?? DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final stmtDay = card.statementDay.clamp(1, 28);

    final lastStmt = today.day >= stmtDay
        ? DateTime(today.year, today.month, stmtDay)
        : DateTime(today.year, today.month - 1, stmtDay);
    final nextStmt = DateTime(lastStmt.year, lastStmt.month + 1, stmtDay);
    final currentDue = lastStmt.add(const Duration(days: 15));
    final nextDue = nextStmt.add(const Duration(days: 15));

    final txs = allTransactions.where((t) => !t.isPending && matchesCard(t, card)).toList()
      ..sort((a, b) => b.date.compareTo(a.date));

    double billedCharges = 0;
    double unbilledCharges = 0;
    double totalPayments = 0;

    final lastStmtCutoff = DateTime(lastStmt.year, lastStmt.month, lastStmt.day, 13, 0);

    for (final tx in txs) {
      if (tx.type == TransactionType.creditCardPayment) {
        totalPayments += tx.amount;
      } else if (tx.date.isBefore(lastStmtCutoff)) {
        billedCharges += tx.amount;
      } else {
        unbilledCharges += tx.amount;
      }
    }

    final grossCardCharges = card.openingOutstanding + card.purchasesOutstanding + card.cashAdvanceOutstanding;
    final trackedCharges = billedCharges + unbilledCharges;
    final rawUnrecorded = (grossCardCharges - trackedCharges) > 0.5 ? (grossCardCharges - trackedCharges) : 0.0;
    final effectivePayments = totalPayments > card.paymentsApplied ? totalPayments : card.paymentsApplied;

    // FIFO settlement: Opening/Unrecorded first -> Current Billed transactions -> Next Cycle unbilled
    final remainingUnrecorded = (rawUnrecorded - effectivePayments).clamp(0.0, double.infinity);
    final payAfterUnrecorded = (effectivePayments - rawUnrecorded).clamp(0.0, double.infinity);
    final remainingBilledTx = (billedCharges - payAfterUnrecorded).clamp(0.0, double.infinity);
    final payAfterBilled = (payAfterUnrecorded - billedCharges).clamp(0.0, double.infinity);
    final unbilledAfterPay = (unbilledCharges - payAfterBilled).clamp(0.0, double.infinity);
    final billedAfterPay = remainingUnrecorded + remainingBilledTx;
    final unrecorded = remainingUnrecorded > 0.5 ? remainingUnrecorded : 0.0;

    return CardBillingSummary(
      lastStatementDate: lastStmt,
      currentDueDate: currentDue,
      nextStatementDate: nextStmt,
      nextDueDate: nextDue,
      currentBilledDue: billedAfterPay,
      nextCycleUnbilled: unbilledAfterPay,
      unrecordedBalance: unrecorded,
      cardTransactions: txs,
    );
  }
}
