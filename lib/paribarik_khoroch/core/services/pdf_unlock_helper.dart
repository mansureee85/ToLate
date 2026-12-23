import 'dart:typed_data';
import 'package:syncfusion_flutter_pdf/pdf.dart';

class PdfUnlockHelper {
  static bool isPasswordProtected(Uint8List bytes) {
    try {
      final doc = PdfDocument(inputBytes: bytes);
      doc.dispose();
      return false;
    } catch (e) {
      final msg = e.toString().toLowerCase();
      return msg.contains('password') || msg.contains('encrypt') || msg.contains('security') || msg.contains('protected');
    }
  }

  /// Unlocks a password-protected PDF locally on-device and extracts text.
  /// Returns null if the password is incorrect.
  static String? unlockAndExtractText(Uint8List bytes, String password) {
    try {
      final doc = PdfDocument(inputBytes: bytes, password: password);
      final text = PdfTextExtractor(doc).extractText();
      doc.dispose();
      return text;
    } catch (_) {
      return null;
    }
  }
}
