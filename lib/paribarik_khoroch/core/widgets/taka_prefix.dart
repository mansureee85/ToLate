import 'package:flutter/material.dart';

/// A shared prefix widget displaying the Taka currency symbol (৳)
/// to ensure visual consistency across all financial input fields.
class TakaPrefix extends StatelessWidget {
  final double fontSize;
  final Color? color;
  final EdgeInsetsGeometry padding;

  const TakaPrefix({
    super.key,
    this.fontSize = 18,
    this.color,
    this.padding = const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding,
      child: Text(
        '৳',
        style: TextStyle(
          fontSize: fontSize,
          fontWeight: FontWeight.bold,
          color: color ?? Theme.of(context).textTheme.bodyMedium?.color ?? const Color(0xFF1F2937),
        ),
      ),
    );
  }
}

