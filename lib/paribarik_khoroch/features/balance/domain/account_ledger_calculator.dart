import '../../../shared/enums/transaction_type.dart';
import '../../../shared/models/account_model.dart';
import '../../../shared/models/transaction_model.dart';

class BatchAllocation {
  final TransactionModel transaction;
  final double allocatedAmount;
  final bool isPartialSplit;

  const BatchAllocation({
    required this.transaction,
    required this.allocatedAmount,
    this.isPartialSplit = false,
  });
}

class FundBatchSummary {
  final String title;
  final DateTime? date;
  final double initialAmount;
  final List<BatchAllocation> allocations;

  const FundBatchSummary({
    required this.title,
    this.date,
    required this.initialAmount,
    required this.allocations,
  });

  double get spentAmount => allocations.fold(0.0, (s, a) => s + a.allocatedAmount);
  double get remainingAmount => (initialAmount - spentAmount).clamp(0.0, double.infinity);
}

class AccountStatementEntry {
  final TransactionModel transaction;
  final double delta;
  final double balanceAfter;

  const AccountStatementEntry({
    required this.transaction,
    required this.delta,
    required this.balanceAfter,
  });
}

class AccountLedgerReport {
  final double totalCredits;
  final double totalDebits;
  final List<FundBatchSummary> batches;
  final List<AccountStatementEntry> statement;

  const AccountLedgerReport({
    required this.totalCredits,
    required this.totalDebits,
    required this.batches,
    required this.statement,
  });
}

class AccountLedgerCalculator {
  static bool _matches(String? nameOrId, AccountModel acc) {
    if (nameOrId == null || nameOrId.trim().isEmpty) return false;
    final lower = nameOrId.trim().toLowerCase();
    return lower == acc.id.toLowerCase() ||
        lower == acc.name.toLowerCase() ||
        (acc.customName != null && lower == acc.customName!.toLowerCase());
  }

  static double deltaForAccount(TransactionModel t, AccountModel acc) {
    switch (t.type) {
      case TransactionType.income:
        return _matches(t.receivedTo ?? t.paidBy, acc) ? t.amount : 0.0;
      case TransactionType.reimbursement:
      case TransactionType.loanReceived:
      case TransactionType.loanTaken:
      case TransactionType.creditCardCashAdvance:
        return _matches(t.receivedTo, acc) ? t.amount : 0.0;
      case TransactionType.expense:
      case TransactionType.loanRepayment:
      case TransactionType.loanGiven:
      case TransactionType.creditCardPayment:
        return _matches(t.paidBy, acc) ? -t.amount : 0.0;
      case TransactionType.transfer:
      case TransactionType.withdrawal:
        double d = 0.0;
        if (_matches(t.paidBy, acc)) d -= t.amount;
        if (_matches(t.receivedTo, acc)) d += t.amount;
        return d;
      case TransactionType.creditCardPurchase:
      case TransactionType.openingBalance:
        return 0.0;
    }
  }

  static AccountLedgerReport calculate({
    required AccountModel account,
    required List<TransactionModel> allTransactions,
  }) {
    final relevant = allTransactions
        .where((t) => !t.isPending && deltaForAccount(t, account) != 0)
        .toList()
      ..sort((a, b) => a.date.compareTo(b.date));

    final batches = <({String title, DateTime? date, double initial, double rem, List<BatchAllocation> allocs})>[];
    if (account.openingBalance > 0) {
      batches.add((title: 'আগের জের (Opening Balance)', date: null, initial: account.openingBalance, rem: account.openingBalance, allocs: []));
    }

    double running = account.openingBalance;
    double totalIn = account.openingBalance;
    double totalOut = 0;
    final statement = <AccountStatementEntry>[];
    final overflowAllocs = <BatchAllocation>[];

    for (final tx in relevant) {
      final d = deltaForAccount(tx, account);
      running += d;
      statement.add(AccountStatementEntry(transaction: tx, delta: d, balanceAfter: running));
      if (d > 0) {
        totalIn += d;
        final label = (tx.item != null && tx.item!.isNotEmpty) ? tx.item! : (tx.category ?? 'জমা / ইনকাম');
        batches.add((title: label, date: tx.date, initial: d, rem: d, allocs: []));
      } else {
        var need = -d;
        totalOut += need;
        for (int i = 0; i < batches.length && need > 0.001; i++) {
          final b = batches[i];
          if (b.rem <= 0.001) continue;
          final take = need <= b.rem ? need : b.rem;
          b.allocs.add(BatchAllocation(transaction: tx, allocatedAmount: take, isPartialSplit: take < (-d - 0.001)));
          batches[i] = (title: b.title, date: b.date, initial: b.initial, rem: b.rem - take, allocs: b.allocs);
          need -= take;
        }
        if (need > 0.001) {
          overflowAllocs.add(BatchAllocation(transaction: tx, allocatedAmount: need, isPartialSplit: need < (-d - 0.001)));
        }
      }
    }

    final resultBatches = batches
        .map((b) => FundBatchSummary(title: b.title, date: b.date, initialAmount: b.initial, allocations: b.allocs))
        .toList();
    if (overflowAllocs.isNotEmpty) {
      resultBatches.insert(0, FundBatchSummary(title: 'অগ্রিম / জমার আগের খরচ', date: null, initialAmount: 0, allocations: overflowAllocs));
    }

    return AccountLedgerReport(
      totalCredits: totalIn,
      totalDebits: totalOut,
      batches: resultBatches.reversed.toList(),
      statement: statement.reversed.toList(),
    );
  }
}
