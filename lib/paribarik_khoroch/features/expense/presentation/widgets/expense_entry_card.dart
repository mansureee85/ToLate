import 'package:flutter/material.dart';
import '../../../../shared/utils/item_visual_helper.dart';
import '../../data/models/expense_model.dart';
import '../utils/expense_formatter.dart';
import 'person_tag.dart';
import 'voice_badge.dart';

class ExpenseEntryCard extends StatelessWidget {
  final ExpenseModel expense;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onDuplicate;
  final VoidCallback? onDetail;

  const ExpenseEntryCard({
    super.key,
    required this.expense,
    required this.onEdit,
    required this.onDelete,
    required this.onDuplicate,
    this.onDetail,
  });

  @override
  Widget build(BuildContext context) {
    return Dismissible(
      key: Key(expense.id),
      direction: DismissDirection.horizontal,
      background: Container(
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        color: const Color(0xFF2563EB), // Blue for Edit
        child: const Row(
          children: [
            Icon(Icons.edit, color: Colors.white, size: 22),
            SizedBox(width: 8),
            Text('Edit', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ],
        ),
      ),
      secondaryBackground: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        color: const Color(0xFFDC2626), // Red for Delete
        child: const Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Text('Delete', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            SizedBox(width: 8),
            Icon(Icons.delete_outline, color: Colors.white, size: 22),
          ],
        ),
      ),
      confirmDismiss: (direction) async {
        if (direction == DismissDirection.endToStart) {
          onDelete();
          return false; // Handled by delete dialog
        } else if (direction == DismissDirection.startToEnd) {
          onEdit();
          return false;
        }
        return false;
      },
      child: InkWell(
        onTap: onDetail ?? onEdit,
        onLongPress: () {
          showModalBottomSheet(
            context: context,
            builder: (ctx) => SafeArea(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ListTile(
                    leading: const Icon(Icons.edit, color: Color(0xFF2563EB)),
                    title: const Text('Edit Expense'),
                    onTap: () {
                      Navigator.pop(ctx);
                      onEdit();
                    },
                  ),
                  ListTile(
                    leading: const Icon(Icons.copy, color: Color(0xFF4B5563)),
                    title: const Text('Duplicate Expense'),
                    onTap: () {
                      Navigator.pop(ctx);
                      onDuplicate();
                    },
                  ),
                  ListTile(
                    leading: const Icon(Icons.delete_outline, color: Color(0xFFDC2626)),
                    title: const Text('Delete Expense'),
                    onTap: () {
                      Navigator.pop(ctx);
                      onDelete();
                    },
                  ),
                ],
              ),
            ),
          );
        },
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: const BoxDecoration(
            color: Colors.white,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Item Emoji Icon (supports multi-item 2-3 emoji badges!)
              ItemVisualHelper.buildAvatar(
                item: expense.effectiveItem,
                category: expense.effectiveCategory,
                note: expense.note,
              ),
              const SizedBox(width: 12),

              // Details (3-line structure)
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Line 1: Item Name & Amount
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            expense.effectiveItem,
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 16,
                              color: Color(0xFF1A1A1A),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          ExpenseFormatter.formatCurrency(expense.amount),
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 17,
                            color: Color(0xFF1A1A1A), // Dark, not red per Section 7.8
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),

                    // Line 2: Category • Person Tag
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            expense.effectiveCategory,
                            style: const TextStyle(
                              fontSize: 13,
                              color: Color(0xFF6B7280),
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 5),
                          child: Text('•', style: TextStyle(color: Color(0xFF9CA3AF))),
                        ),
                        PersonTag(personName: expense.effectiveForWhom),
                      ],
                    ),
                    const SizedBox(height: 3),

                    // Line 3: Payment Medium
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            expense.effectivePaidBy,
                            style: const TextStyle(
                              fontSize: 12,
                              color: Color(0xFF6B7280),
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (expense.quantity != null) ...[
                          const SizedBox(width: 6),
                          Text(
                            '(${expense.quantity} ${expense.unit ?? ''})',
                            style: const TextStyle(fontSize: 11, color: Color(0xFF9CA3AF)),
                          ),
                        ],
                      ],
                    ),

                    // Line 4: Optional voice badge
                    if (expense.aiExtracted || (expense.note != null && expense.note!.toLowerCase().contains('voice'))) ...[
                      const SizedBox(height: 4),
                      const VoiceBadge(),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

