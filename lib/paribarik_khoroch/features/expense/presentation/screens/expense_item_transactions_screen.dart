import 'dart:async';
import 'package:flutter/material.dart';
import '../../../../core/constants/brand_colors.dart';
import '../../../../shared/models/transaction_model.dart';
import '../../data/models/expense_model.dart';
import '../../data/repositories/expense_repository.dart';
import '../widgets/item_transactions/item_transactions_summary_header.dart';
import '../widgets/item_transactions/item_transaction_card.dart';
import '../widgets/item_transactions/item_transactions_error_view.dart';
import 'expense_detail_screen.dart';

class ExpenseItemTransactionsScreen extends StatefulWidget {
  final String itemName;
  final List<TransactionModel>? transactions;

  const ExpenseItemTransactionsScreen({
    super.key,
    required this.itemName,
    this.transactions,
  });

  @override
  State<ExpenseItemTransactionsScreen> createState() => _ExpenseItemTransactionsScreenState();
}

class _ExpenseItemTransactionsScreenState extends State<ExpenseItemTransactionsScreen> {
  final ExpenseRepository _repository = ExpenseRepository.instance;

  List<ExpenseModel> _transactions = [];
  bool _isLoading = true;
  String? _error;
  int _retryCount = 0;
  static const int _maxRetries = 3;

  @override
  void initState() {
    super.initState();
    if (widget.transactions != null && widget.transactions!.isNotEmpty) {
      _transactions = widget.transactions!.map(_toExpenseModel).toList();
      _isLoading = false;
    } else {
      _fetchTransactions();
    }
  }

  ExpenseModel _toExpenseModel(TransactionModel t) {
    return ExpenseModel(
      id: t.id,
      date: t.date,
      forWhom: t.forWhom ?? 'Family',
      category: t.category ?? 'Other',
      item: t.item ?? widget.itemName,
      amount: t.amount,
      paidBy: t.paidBy,
      enteredBy: t.enteredBy,
      note: t.note,
      receiptUrl: t.receiptUrl,
      quantity: t.quantity,
      unit: t.unit,
      unitPrice: t.unitPrice,
      isReimbursable: t.isReimbursable,
    );
  }

  Future<void> _fetchTransactions() async {
    if (_retryCount >= _maxRetries) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _error = 'Maximum retry attempts reached ($_maxRetries). Please check connection and try again later.';
      });
      return;
    }

    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final data = await _repository.fetchItemTransactions(widget.itemName).timeout(const Duration(seconds: 10));
      if (!mounted) return;
      setState(() {
        _transactions = data;
        _isLoading = false;
      });
    } on TimeoutException {
      if (!mounted) return;
      setState(() {
        _error = 'Connection timed out while loading "${widget.itemName}" transactions (10s limit).';
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Failed to load transactions: ${e.toString()}';
        _isLoading = false;
      });
    }
  }

  void _handleSafePop() {
    if (Navigator.canPop(context)) Navigator.pop(context);
  }

  void _openDetail(ExpenseModel t) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ExpenseDetailScreen(
          expense: t,
          onUpdate: (_) => _fetchTransactions(),
          onDelete: (_) => _fetchTransactions(),
        ),
      ),
    ).then((_) {
      if (mounted) _fetchTransactions();
    });
  }

  @override
  Widget build(BuildContext context) {
    final total = _transactions.fold(0.0, (sum, t) => sum + t.amount);
    final count = _transactions.length;

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FB),
      appBar: AppBar(
        title: Text(widget.itemName),
        backgroundColor: Colors.white,
        foregroundColor: BrandColors.textPrimary,
        elevation: 0,
        leading: IconButton(icon: const Icon(Icons.arrow_back), onPressed: _handleSafePop),
      ),
      body: _buildBody(total, count),
    );
  }

  Widget _buildBody(double total, int count) {
    if (_isLoading) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(strokeWidth: 2.5),
            SizedBox(height: 16),
            Text('Loading item transactions...', style: TextStyle(color: BrandColors.textSecondary, fontSize: 13)),
          ],
        ),
      );
    }

    if (_error != null) {
      return ItemTransactionsErrorView(
        error: _error!,
        retryCount: _retryCount,
        maxRetries: _maxRetries,
        onRetry: () {
          _retryCount++;
          _fetchTransactions();
        },
        onBack: _handleSafePop,
      );
    }

    return Column(
      children: [
        ItemTransactionsSummaryHeader(total: total, count: count),
        Expanded(
          child: _transactions.isEmpty
              ? const Center(
                  child: Text('No transactions found for this item', style: TextStyle(color: BrandColors.textSecondary)),
                )
              : ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: _transactions.length,
                  separatorBuilder: (context, index) => const SizedBox(height: 10),
                  itemBuilder: (context, index) => ItemTransactionCard(
                    expense: _transactions[index],
                    onTap: () => _openDetail(_transactions[index]),
                  ),
                ),
        ),
      ],
    );
  }
}
