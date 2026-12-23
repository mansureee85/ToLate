import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

class ReceiptImageHelper {
  static final ImagePicker _picker = ImagePicker();

  /// Pick image from camera directly
  static Future<String?> pickImageFromCamera() async {
    try {
      final file = await _picker.pickImage(source: ImageSource.camera, imageQuality: 85);
      return file?.path;
    } catch (_) {
      return null;
    }
  }

  /// Pick image from gallery directly
  static Future<String?> pickImageFromGallery() async {
    try {
      final file = await _picker.pickImage(source: ImageSource.gallery, imageQuality: 85);
      return file?.path;
    } catch (_) {
      return null;
    }
  }

  /// Shows a modal bottom sheet allowing the user to pick from Camera or Gallery
  static Future<XFile?> showImageSourceDialog(BuildContext context) async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 16.0, horizontal: 8.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Upload Receipt / Memo',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: Colors.blue,
                    foregroundColor: Colors.white,
                    child: Icon(Icons.camera_alt),
                  ),
                  title: const Text('Take Photo (Camera)'),
                  subtitle: const Text('Capture receipt using device camera'),
                  onTap: () => Navigator.pop(ctx, ImageSource.camera),
                ),
                ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: Colors.teal,
                    foregroundColor: Colors.white,
                    child: Icon(Icons.photo_library),
                  ),
                  title: const Text('Choose from Gallery'),
                  subtitle: const Text('Pick existing memo photo from gallery'),
                  onTap: () => Navigator.pop(ctx, ImageSource.gallery),
                ),
              ],
            ),
          ),
        );
      },
    );

    if (source == null) return null;

    try {
      return await _picker.pickImage(
        source: source,
        imageQuality: 85,
      );
    } catch (e) {
      debugPrint('Error picking image: $e');
      return null;
    }
  }
}

