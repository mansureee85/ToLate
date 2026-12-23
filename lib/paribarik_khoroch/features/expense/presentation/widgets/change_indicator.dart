import 'package:flutter/material.dart';
import '../utils/change_calculator.dart';

class ChangeIndicatorBadge extends StatelessWidget {
  final ChangeResult change;
  final bool compact;

  const ChangeIndicatorBadge({
    super.key,
    required this.change,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(
          change.symbol,
          style: const TextStyle(fontSize: 13),
        ),
        const SizedBox(width: 4),
        Text(
          compact ? change.shortLabel : change.label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: change.color,
          ),
        ),
      ],
    );
  }
}

