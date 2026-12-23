import 'package:flutter/material.dart';
import 'package:flutter_contacts/flutter_contacts.dart';
import '../../app/app_colors.dart';
import '../localization/app_localizations.dart';

/// Selected phonebook contact result with normalized Bangladesh phone number.
class PickedPhoneContact {
  final String name;
  final String phoneNumber;

  const PickedPhoneContact({
    required this.name,
    required this.phoneNumber,
  });
}

/// Reusable helper to pick a phone number directly from the device's native Phonebook.
class ContactPickerHelper {
  /// Normalizes any picked phone string (e.g. "+880 1714-518968" -> "01714518968").
  static String normalizeBangladeshPhone(String raw) {
    var digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.startsWith('880') && digits.length >= 13) {
      digits = '0${digits.substring(3)}';
    } else if (digits.startsWith('88') && digits.length >= 12) {
      digits = digits.substring(2);
    }
    return digits;
  }

  /// Opens the native Android/iOS Phonebook contact picker and returns the chosen contact.
  static Future<PickedPhoneContact?> pickFromPhonebook(BuildContext context) async {
    try {
      final granted = await FlutterContacts.requestPermission(readonly: true);
      if (!granted) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                context.trRead(
                  'ফোনবুক থেকে নম্বর নিতে কন্টাক্ট পারমিশন দিন।',
                  'Please allow Contacts permission to pick from your phonebook.',
                ),
              ),
              backgroundColor: AppColors.error,
            ),
          );
        }
        return null;
      }

      final contact = await FlutterContacts.openExternalPick();
      if (contact == null) return null;

      // Ensure full phone numbers are loaded
      final fullContact = contact.phones.isNotEmpty
          ? contact
          : await FlutterContacts.getContact(contact.id, withProperties: true);

      final phones = fullContact?.phones ?? contact.phones;
      if (phones.isEmpty) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                context.trRead(
                  'এই কন্টাক্টে কোনো ফোন নম্বর সেভ করা নেই।',
                  'This contact has no saved phone number.',
                ),
              ),
              backgroundColor: AppColors.error,
            ),
          );
        }
        return null;
      }

      String chosenRaw = phones.first.number;
      if (phones.length > 1 && context.mounted) {
        final selected = await showModalBottomSheet<String>(
          context: context,
          useRootNavigator: true,
          backgroundColor: Colors.white,
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
          ),
          builder: (ctx) => SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                  child: Text(
                    '${fullContact?.displayName ?? contact.displayName} — নম্বর বেছে নিন',
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                  ),
                ),
                const Divider(height: 1),
                ...phones.map(
                  (p) => ListTile(
                    leading: const Icon(Icons.phone_outlined, color: AppColors.primary),
                    title: Text(p.number, style: const TextStyle(fontWeight: FontWeight.w600)),
                    onTap: () => Navigator.pop(ctx, p.number),
                  ),
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        );
        if (selected == null) return null;
        chosenRaw = selected;
      }

      return PickedPhoneContact(
        name: (fullContact?.displayName ?? contact.displayName).trim(),
        phoneNumber: normalizeBangladeshPhone(chosenRaw),
      );
    } catch (_) {
      return null;
    }
  }

  /// Ready-to-use suffix icon button for any phone `TextField` / `TextFormField`.
  static Widget buildPickerButton({
    required BuildContext context,
    required TextEditingController phoneController,
    TextEditingController? nameController,
    VoidCallback? onPicked,
  }) {
    return IconButton(
      tooltip: context.tr('ফোনবুক থেকে নম্বর নিন', 'Pick from Phonebook'),
      icon: const Icon(Icons.contacts_rounded, color: AppColors.primary, size: 21),
      onPressed: () async {
        final picked = await pickFromPhonebook(context);
        if (picked == null) return;
        phoneController.text = picked.phoneNumber;
        if (nameController != null &&
            nameController.text.trim().isEmpty &&
            picked.name.isNotEmpty) {
          nameController.text = picked.name;
        }
        onPicked?.call();
      },
    );
  }
}
