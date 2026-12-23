import 'package:flutter/material.dart';
import '../utils/expense_icon_mapper.dart';

class CategoryIcon extends StatelessWidget {
  final String category;
  final double size;

  const CategoryIcon({super.key, required this.category, this.size = 20});

  @override
  Widget build(BuildContext context) {
    final emoji = ExpenseIconMapper.getCategoryIcon(category);

    return Container(
      width: size + 16,
      height: size + 16,
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F9),
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: Text(
        emoji,
        style: TextStyle(fontSize: size),
      ),
    );
  }
}

