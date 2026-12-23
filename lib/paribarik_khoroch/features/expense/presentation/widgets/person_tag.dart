import 'package:flutter/material.dart';
import '../utils/expense_color_mapper.dart';

class PersonTag extends StatelessWidget {
  final String personName;

  const PersonTag({super.key, required this.personName});

  @override
  Widget build(BuildContext context) {
    final colors = ExpenseColorMapper.getPersonColor(personName);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: colors.background,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        personName,
        style: TextStyle(
          color: colors.text,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

