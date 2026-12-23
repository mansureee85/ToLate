import 'package:flutter/material.dart';

class DeleteExpenseDialog extends StatelessWidget {
  final String itemName;
  final VoidCallback onConfirm;

  const DeleteExpenseDialog({
    super.key,
    required this.itemName,
    required this.onConfirm,
  });

  static Future<bool?> show(BuildContext context, {String itemName = 'this item'}) {
    return showDialog<bool>(
      context: context,
      builder: (ctx) => DeleteExpenseDialog(
        itemName: itemName,
        onConfirm: () => Navigator.pop(ctx, true),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Delete this expense?'),
      content: Text('Delete "$itemName"? This action cannot be undone.'),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: const Color(0xFFDC2626)),
          onPressed: onConfirm,
          child: const Text('Delete'),
        ),
      ],
    );
  }
}
