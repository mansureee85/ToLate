class VoiceLoanReasonExtractor {
  static const _stopWords = {
    'আমি', 'আমার', 'সে', 'তার', 'উনি', 'তিনি', 'একটা', 'একটি', 'কিছু', 'অনেক',
    'টাকা', 'হাজার', 'লাখ', 'লক্ষ', 'দাম', 'ধার', 'লোন', 'ঋণ', 'পাবে', 'বাকি',
    'কাছ', 'থেকে', 'করে', 'এখনো', 'এখন', 'গত', 'আজ', 'কাল', 'আগে',
  };

  static String extract(String rawText) {
    final text = rawText.trim();
    if (text.isEmpty) return '';

    // 1. "<item> কিনেছি / কিনেছিলাম / কিনলাম / কিনে"
    final buyMatch = RegExp(
      r'(?:একটা|একটি|নতুন|পুরাতন|একখানা)?\s*([^\s,।০-৯0-9]+(?:\s+[^\s,।০-৯0-9]+)?)\s+(?:কিনেছি|কিনেছিলাম|কিনলাম|কিনে|ক্রয়\s+করেছি|ক্রয়\s+করেছি)',
    ).firstMatch(text);
    if (buyMatch != null) {
      final cleaned = _cleanPhrase(buyMatch.group(1) ?? '');
      if (cleaned.isNotEmpty) return '$cleaned কেনা বাবদ';
    }

    // 2. "<phrase> বাবদ / জন্য / কারণে"
    final purposeMatch = RegExp(
      r'([^\s,।০-৯0-9]+(?:\s+[^\s,।০-৯0-9]+){0,2})\s+(বাবদ|জন্য|কারণে)',
    ).firstMatch(text);
    if (purposeMatch != null) {
      final cleaned = _cleanPhrase(purposeMatch.group(1) ?? '');
      final suffix = purposeMatch.group(2) ?? 'বাবদ';
      if (cleaned.isNotEmpty && cleaned != 'এটার' && cleaned != 'ওটার') {
        return '$cleaned $suffix';
      }
    }

    // 3. "<item> বিল / ভাড়া / চিকিৎসা / পড়াশোনা / দোকান"
    final topicMatch = RegExp(
      r'([^\s,।০-৯0-9]+\s+(?:বিল|ভাড়া|ভাড়া|চিকিৎসা|অপারেশন|দোকান|ব্যবসা|গাড়ি|গাড়ি|বাড়ি|বাড়ি))',
    ).firstMatch(text);
    if (topicMatch != null) {
      final cleaned = _cleanPhrase(topicMatch.group(1) ?? '');
      if (cleaned.isNotEmpty) return '$cleaned বাবদ';
    }

    return '';
  }

  static String _cleanPhrase(String input) {
    final words = input
        .trim()
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty && !_stopWords.contains(w))
        .toList();
    return words.join(' ').trim();
  }
}
