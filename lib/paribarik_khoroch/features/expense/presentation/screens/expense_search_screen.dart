import 'package:flutter/material.dart';
import '../../data/models/expense_model.dart';
import '../../data/repositories/expense_repository.dart';
import '../controllers/expense_search_controller.dart' as search_ctrl;
import '../widgets/expense_entry_card.dart';
import '../widgets/delete_expense_dialog.dart';
import 'expense_edit_screen.dart';

class ExpenseSearchScreen extends StatefulWidget {
  final List<ExpenseModel> initialExpenses;

  const ExpenseSearchScreen({
    super.key,
    required this.initialExpenses,
  });

  @override
  State<ExpenseSearchScreen> createState() => _ExpenseSearchScreenState();
}

class _ExpenseSearchScreenState extends State<ExpenseSearchScreen> {
  late final search_ctrl.ExpenseSearchController _controller;
  final TextEditingController _textController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _controller = search_ctrl.ExpenseSearchController();
    _controller.setExpenses(widget.initialExpenses);
  }

  @override
  void dispose() {
    _textController.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: TextField(
          controller: _textController,
          autofocus: true,
          decoration: const InputDecoration(
            hintText: 'Search expenses, person, medium...',
            border: InputBorder.none,
          ),
          onChanged: _controller.setQuery,
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.clear),
            onPressed: () {
              _textController.clear();
              _controller.clear();
            },
          ),
        ],
      ),
      body: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final results = _controller.searchResults;
          if (results.isEmpty) {
            return const Center(
              child: Text(
                'No matching expenses found',
                style: TextStyle(color: Colors.grey),
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: results.length,
            separatorBuilder: (context, index) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final expense = results[index];
              return ExpenseEntryCard(
                expense: expense,
                onEdit: () async {
                  await Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => ExpenseEditScreen(expense: expense),
                    ),
                  );
                },
                onDelete: () async {
                  final confirmed = await DeleteExpenseDialog.show(context, itemName: expense.effectiveItem);
                  if (confirmed == true) {
                    await ExpenseRepository.instance.deleteExpense(expense.id);
                    setState(() {
                      widget.initialExpenses.removeWhere((e) => e.id == expense.id);
                      _controller.setExpenses(widget.initialExpenses);
                    });
                  }
                },
                onDuplicate: () {},
              );
            },
          );
        },
      ),
    );
  }
}
