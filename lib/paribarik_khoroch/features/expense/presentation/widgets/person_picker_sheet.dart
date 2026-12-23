import 'package:flutter/material.dart';
import '../../../../core/constants/family_members.dart';
import '../../../permissions/presentation/widgets/office_access_guard.dart';

class PersonPickerSheet extends StatefulWidget {
  final String? selectedPerson;
  final List<String> recentPersons;
  final ValueChanged<String> onSelected;

  const PersonPickerSheet({
    super.key,
    this.selectedPerson,
    this.recentPersons = const [],
    required this.onSelected,
  });

  @override
  State<PersonPickerSheet> createState() => _PersonPickerSheetState();
}

class _PersonPickerSheetState extends State<PersonPickerSheet> {
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hasOffice = OfficeAccessGuard.hasOfficeAccess(context);
    final availablePersons = FamilyMembers.getMembersForUser(hasOfficeAccess: hasOffice);

    final filtered = availablePersons.where((p) {
      if (_query.isEmpty) return true;
      return p.toLowerCase().contains(_query.toLowerCase());
    }).toList();

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'For Whom / কার জন্য খরচ',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search person...',
                prefixIcon: const Icon(Icons.search, size: 20),
                contentPadding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
              ),
              onChanged: (v) => setState(() => _query = v.trim()),
            ),
            const SizedBox(height: 12),
            Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: filtered.length,
                itemBuilder: (ctx, i) {
                  final p = filtered[i];
                  final isSelected = p == widget.selectedPerson;
                  return ListTile(
                    title: Text(p, style: TextStyle(fontWeight: isSelected ? FontWeight.bold : FontWeight.normal)),
                    trailing: isSelected ? const Icon(Icons.check, color: Color(0xFF3F51B5)) : null,
                    onTap: () {
                      Navigator.pop(ctx);
                      widget.onSelected(p);
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

