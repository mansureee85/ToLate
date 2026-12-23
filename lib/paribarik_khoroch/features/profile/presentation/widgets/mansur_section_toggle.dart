import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';

class MansurSectionToggle extends StatelessWidget {
  final bool isOfficeSection;
  final ValueChanged<bool> onToggle;

  const MansurSectionToggle({
    super.key,
    required this.isOfficeSection,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          Expanded(
            child: InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: () => onToggle(false),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(
                  color: !isOfficeSection ? Colors.white : Colors.transparent,
                  borderRadius: BorderRadius.circular(8),
                  boxShadow: !isOfficeSection ? [const BoxShadow(color: Colors.black12, blurRadius: 4)] : null,
                ),
                child: Center(
                  child: Text(
                    'Personal Section (ব্যক্তিগত)',
                    style: TextStyle(
                      fontWeight: !isOfficeSection ? FontWeight.bold : FontWeight.normal,
                      fontSize: 12.5,
                      color: !isOfficeSection ? AppColors.primary : AppColors.textSecondary,
                    ),
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: () => onToggle(true),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(
                  color: isOfficeSection ? Colors.white : Colors.transparent,
                  borderRadius: BorderRadius.circular(8),
                  boxShadow: isOfficeSection ? [const BoxShadow(color: Colors.black12, blurRadius: 4)] : null,
                ),
                child: Center(
                  child: Text(
                    'Office Section (থাকা-খাওয়া)',
                    style: TextStyle(
                      fontWeight: isOfficeSection ? FontWeight.bold : FontWeight.normal,
                      fontSize: 12.5,
                      color: isOfficeSection ? Colors.teal.shade800 : AppColors.textSecondary,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

