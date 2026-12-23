import 'package:flutter/material.dart';

class ExpenseAppBar extends StatelessWidget implements PreferredSizeWidget {
  final VoidCallback? onSearchPressed;
  final VoidCallback onExportPdf;
  final VoidCallback onExportExcel;
  final VoidCallback onSort;
  final VoidCallback onSettings;

  const ExpenseAppBar({
    super.key,
    this.onSearchPressed,
    required this.onExportPdf,
    required this.onExportExcel,
    required this.onSort,
    required this.onSettings,
  });

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      title: const Text(
        'Expense',
        style: TextStyle(
          fontWeight: FontWeight.bold,
          fontSize: 20,
        ),
      ),
      actions: [
        if (onSearchPressed != null)
          IconButton(
            icon: const Icon(Icons.search),
            tooltip: 'Search Expenses',
            onPressed: onSearchPressed,
          ),
        PopupMenuButton<String>(
          icon: const Icon(Icons.more_vert),
          onSelected: (val) {
            switch (val) {
              case 'pdf':
                onExportPdf();
                break;
              case 'excel':
                onExportExcel();
                break;
              case 'sort':
                onSort();
                break;
              case 'settings':
                onSettings();
                break;
            }
          },
          itemBuilder: (ctx) => const [
            PopupMenuItem(value: 'pdf', child: Text('Export PDF')),
            PopupMenuItem(value: 'excel', child: Text('Export Excel')),
            PopupMenuItem(value: 'sort', child: Text('Sort Expenses')),
            PopupMenuItem(value: 'settings', child: Text('Settings')),
          ],
        ),
      ],
    );
  }
}

