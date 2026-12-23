import 'package:flutter/material.dart';

class OfficeReimbursableQuestionBox extends StatelessWidget {
  final bool isReimbursable;
  final ValueChanged<bool> onChanged;

  const OfficeReimbursableQuestionBox({
    super.key,
    required this.isReimbursable,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
      decoration: BoxDecoration(
        color: const Color(0xFFE0F2F1).withOpacity(0.55),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFF00897B).withOpacity(0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.help_outline, size: 17, color: Color(0xFF00695C)),
              SizedBox(width: 6),
              Expanded(
                child: Text(
                  'এই অফিস খরচটি কি অফিস থেকে ফেরত পাবেন?',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 12.5,
                    color: Color(0xFF00695C),
                  ),
                ),
              ),
            ],
          ),
          RadioListTile<bool>(
            dense: true,
            visualDensity: VisualDensity.compact,
            contentPadding: EdgeInsets.zero,
            activeColor: const Color(0xFF00897B),
            title: const Text(
              'হ্যাঁ, অফিস থেকে ফেরত পাব (Reimbursable)',
              style: TextStyle(fontSize: 12.5),
            ),
            value: true,
            groupValue: isReimbursable,
            onChanged: (v) => onChanged(v ?? true),
          ),
          RadioListTile<bool>(
            dense: true,
            visualDensity: VisualDensity.compact,
            contentPadding: EdgeInsets.zero,
            activeColor: const Color(0xFF00897B),
            title: const Text(
              'না, অফিসের কাজে নিজের খরচ (Personal)',
              style: TextStyle(fontSize: 12.5),
            ),
            value: false,
            groupValue: isReimbursable,
            onChanged: (v) => onChanged(v ?? false),
          ),
        ],
      ),
    );
  }
}
