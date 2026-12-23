import 'package:flutter/material.dart';

class NoteField extends StatelessWidget {
  final TextEditingController controller;

  const NoteField({
    super.key,
    required this.controller,
  });

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      maxLines: 2,
      maxLength: 500,
      decoration: InputDecoration(
        labelText: 'Note / মন্তব্য (ঐচ্ছিক)',
        hintText: 'Any additional details...',
        prefixIcon: const Icon(Icons.notes, size: 20),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }
}

