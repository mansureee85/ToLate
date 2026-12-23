import '../services/receipt_image_helper.dart';

class ReceiptUploadHandler {
  static Future<String?> pickFromCamera() async {
    return await ReceiptImageHelper.pickImageFromCamera();
  }

  static Future<String?> pickFromGallery() async {
    return await ReceiptImageHelper.pickImageFromGallery();
  }

  static bool validateFileSize(int bytes) {
    // Section 10: Receipt file size < 5 MB (5 * 1024 * 1024)
    return bytes <= 5 * 1024 * 1024;
  }
}
