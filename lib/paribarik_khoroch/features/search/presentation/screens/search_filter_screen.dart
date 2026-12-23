import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../shared/controllers/finance_provider.dart';
import '../../../../shared/enums/transaction_type.dart';

class SearchFilterScreen extends StatefulWidget {
  const SearchFilterScreen({super.key});

  @override
  State<SearchFilterScreen> createState() => _SearchFilterScreenState();
}

class _SearchFilterScreenState extends State<SearchFilterScreen> {
  final _searchController = TextEditingController();
  TransactionType? _selectedType;
  String? _selectedPerson;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final finance = context.watch<FinanceProvider>();
    final query = _searchController.text.trim().toLowerCase();

    final results = finance.getAllTransactions().where((t) {
      if (_selectedType != null && t.type != _selectedType) return false;
      if (_selectedPerson != null && t.forWhom != _selectedPerson) return false;

      if (query.isNotEmpty) {
        final matchesItem = (t.item ?? '').toLowerCase().contains(query);
        final matchesCat = (t.category ?? '').toLowerCase().contains(query);
        final matchesNote = (t.note ?? '').toLowerCase().contains(query);
        final matchesSource = t.paidBy.toLowerCase().contains(query);
        final matchesPerson = (t.forWhom ?? '').toLowerCase().contains(query);
        if (!matchesItem && !matchesCat && !matchesNote && !matchesSource && !matchesPerson) {
          return false;
        }
      }
      return true;
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: TextField(
          controller: _searchController,
          autofocus: true,
          decoration: const InputDecoration(
            hintText: 'Search items, categories, notes, sources...',
            border: InputBorder.none,
            enabledBorder: InputBorder.none,
            focusedBorder: InputBorder.none,
          ),
          onChanged: (_) => setState(() {}),
        ),
        actions: [
          if (_searchController.text.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.clear),
              onPressed: () {
                _searchController.clear();
                setState(() {});
              },
            ),
        ],
      ),
      body: Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              children: [
                DropdownButton<TransactionType?>(
                  value: _selectedType,
                  hint: const Text('All Types', style: TextStyle(fontSize: 12)),
                  items: [
                    const DropdownMenuItem(value: null, child: Text('All Types')),
                    ...TransactionType.values.map((t) => DropdownMenuItem(value: t, child: Text(t.displayName))),
                  ],
                  onChanged: (val) => setState(() => _selectedType = val),
                ),
                const SizedBox(width: 12),
                DropdownButton<String?>(
                  value: _selectedPerson,
                  hint: const Text('All People', style: TextStyle(fontSize: 12)),
                  items: [
                    const DropdownMenuItem(value: null, child: Text('All People')),
                    ...finance.familyMembers.map((m) => DropdownMenuItem(value: m.name, child: Text(m.name))),
                    const DropdownMenuItem(value: 'Family', child: Text('Family')),
                    const DropdownMenuItem(value: 'Office', child: Text('Office')),
                  ],
                  onChanged: (val) => setState(() => _selectedPerson = val),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: results.isEmpty
                ? const Center(child: Text('No transactions match search criteria.', style: TextStyle(color: Colors.grey)))
                : ListView.builder(
                    padding: const EdgeInsets.all(12),
                    itemCount: results.length,
                    itemBuilder: (context, index) {
                      final item = results[index];
                      final isIncome = item.type == TransactionType.income;
                      final isExpense = item.type == TransactionType.expense || item.type == TransactionType.creditCardPurchase;

                      return Card(
                        margin: const EdgeInsets.symmetric(vertical: 4),
                        child: ListTile(
                          title: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  item.item ?? item.category ?? item.type.displayName,
                                  style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              Text(
                                CurrencyFormatter.format(item.amount),
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                  color: isIncome
                                      ? AppColors.incomeGreen
                                      : (isExpense ? AppColors.expenseRed : AppColors.primary),
                                ),
                              ),
                            ],
                          ),
                          subtitle: Text(
                            '${DateFormatter.formatShortDate(item.date)} • ${item.type.displayName} • ${item.paidBy}${item.forWhom != null ? " • For: ${item.forWhom}" : ""}',
                            style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
