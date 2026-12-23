import 'package:flutter/material.dart';

class VoiceBadge extends StatelessWidget {
  const VoiceBadge({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
      decoration: BoxDecoration(
        color: const Color(0xFFF3E8FF),
        borderRadius: BorderRadius.circular(4),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('🎤', style: TextStyle(fontSize: 9.5)),
          SizedBox(width: 3),
          Text(
            'Voice',
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: Color(0xFF7E22CE),
            ),
          ),
        ],
      ),
    );
  }
}

