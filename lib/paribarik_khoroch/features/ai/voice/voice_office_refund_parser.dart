import '../../../shared/models/transaction_model.dart';

class VoiceOfficeRefundParser {
  static const String settleAllSentinel = '__ALL__';

  static double extractReceivedAmount(String rawText) {
    final normalized = _normalizeBnDigits(rawText).replaceAll(RegExp(r'(?<=\d),(?=\d)'), '');
    double parseToken(String s) {
      final t = s.trim().toLowerCase();
      if (t.contains('নয়শ') || t.contains('নয়শ')) return 900;
      if (t.contains('আটশ')) return 800;
      if (t.contains('সাতশ')) return 700;
      if (t.contains('ছয়শ') || t.contains('ছয়শ')) return 600;
      if (t.contains('পাঁচশ')) return 500;
      if (t.contains('চারশ')) return 400;
      if (t.contains('তিনশ')) return 300;
      if (t.contains('দুইশ') || t.contains('দুশ')) return 200;
      if (t.contains('একশ')) return 100;
      final lakh = RegExp(r'(\d+(?:\.\d+)?)\s*(?:লাখ|লক্ষ|lakh|lac)').firstMatch(t);
      if (lakh != null) return (double.tryParse(lakh.group(1)!) ?? 0) * 100000;
      final k = RegExp(r'(\d+(?:\.\d+)?)\s*(?:হাজার|thousand|k\b)').firstMatch(t);
      if (k != null) return (double.tryParse(k.group(1)!) ?? 0) * 1000;
      final n = RegExp(r'\b\d+(?:\.\d{1,2})?\b').firstMatch(t);
      return n != null ? (double.tryParse(n.group(0)!) ?? 0) : 0;
    }

    final partial = RegExp(
      r'(?:(?:সেটার|এর|তার|ওটার)\s*(?:মধ্যে|থেকে)|আংশিক|আজকে|এখন)\s*(.{1,40}?)(?:ফেরত\s*পে|রিফান্ড\s*পে|পেয়েছি|পেয়েছি|পেলাম|দিয়েছে|দিয়েছে|দিল)',
      caseSensitive: false,
    ).firstMatch(normalized);
    if (partial != null) {
      final v = parseToken(partial.group(1)!);
      if (v > 0) return v;
    }

    final beforeVerb = RegExp(
      r'((?:নয়শো|নয়শো|নয়শ|নয়শ|আটশো|আটশ|সাতশো|সাতশ|ছয়শো|ছয়শো|পাঁচশো|পাঁচশ|চারশো|চারশ|তিনশো|তিনশ|দুইশো|দুইশ|একশো|একশ|\d+(?:\.\d+)?)\s*(?:লাখ|লক্ষ|হাজার)?\s*(?:টাকা|৳)?)\s*(?:ফেরত|রিফান্ড|পেয়েছি|পেয়েছি|পেলাম|দিয়েছে|দিয়েছে)',
      caseSensitive: false,
    ).firstMatch(normalized);
    if (beforeVerb != null) {
      final v = parseToken(beforeVerb.group(1)!);
      if (v > 0) return v;
    }
    return 0;
  }

  static String _normalizeBnDigits(String input) {
    const bn = ['০', '১', '২', '৩', '৪', '৫', '৬', '৭', '৮', '৯'];
    var out = input;
    for (int i = 0; i < bn.length; i++) {
      out = out.replaceAll(bn[i], '$i');
    }
    return out;
  }
  static bool isFutureReimbursablePhrase(String rawText) {
    final l = rawText.toLowerCase();
    final hasOffice = l.contains('অফিস') || l.contains('office') || l.contains('রিমবার্স') || l.contains('রিইমবার্স') || l.contains('reimburse');
    if (!hasOffice) return false;
    const futureHints = [
      'ফেরত পাবো', 'ফেরত পাব', 'ফেরত পাওয়া যাবে', 'ফেরত পাওয়া যাবে',
      'ফেরত দেবে', 'ফেরত দিবে', 'অফিস দেবে', 'অফিস দিবে', 'বিল পাবো', 'বিল পাব',
      'will get back', 'reimbursable',
    ];
    return futureHints.any(l.contains);
  }

  static bool isOfficeRefundPhrase(String rawText) {
    final l = rawText.toLowerCase();
    final hasOffice = l.contains('অফিস') ||
        l.contains('office') ||
        l.contains('রিমবার্স') ||
        l.contains('রিইমবার্স') ||
        l.contains('reimburse');
    if (!hasOffice) return false;
    if (isFutureReimbursablePhrase(rawText)) return false;

    const receivedHints = [
      'ফেরত পেয়েছি', 'ফেরত পেয়েছি', 'ফেরত পেলাম', 'ফেরত পেল',
      'ফেরত দিয়েছে', 'ফেরত দিয়েছে', 'ফেরত দিল', 'ফেরত এলো', 'ফেরত এল',
      'রিফান্ড পেয়েছি', 'রিফান্ড পেয়েছি', 'রিফান্ড পেলাম', 'রিফান্ড দিয়েছে', 'রিফান্ড দিয়েছে',
      'পেয়েছি', 'পেয়েছি', 'পেলাম', 'দিয়েছে', 'দিয়েছে', 'received', 'got back', 'refunded',
    ];
    final hasRefundKeyword = l.contains('ফেরত') ||
        l.contains('রিফান্ড') ||
        l.contains('refund') ||
        l.contains('রিমবার্স') ||
        l.contains('রিইমবার্স') ||
        l.contains('reimburse');
    return hasRefundKeyword && receivedHints.any(l.contains);
  }

  static TransactionModel? findBestPendingClaim(
    String rawText,
    double spokenAmount,
    List<TransactionModel> allTransactions,
  ) {
    final pending = allTransactions
        .where((t) => t.isReimbursable && t.pendingReimbursementAmount > 0)
        .toList();
    if (pending.isEmpty) return null;

    final rawWords = rawText
        .toLowerCase()
        .replaceAll(RegExp(r'[।,.\-?!]'), ' ')
        .split(RegExp(r'\s+'))
        .where((w) => w.length >= 2 && !_stopWords.contains(w))
        .toSet();

    TransactionModel? best;
    int bestScore = -1;
    for (final tx in pending) {
      int score = 0;
      final hay = '${tx.item ?? ''} ${tx.note ?? ''} ${tx.category ?? ''} ${tx.subcategory ?? ''}'.toLowerCase();
      for (final w in rawWords) {
        if (hay.contains(w)) score += 3;
      }
      if (spokenAmount > 0 && (tx.pendingReimbursementAmount - spokenAmount).abs() < 1) {
        score += 4;
      }
      if (score > bestScore) {
        bestScore = score;
        best = tx;
      }
    }
    return bestScore > 0 ? best : (pending.length == 1 ? pending.first : null);
  }

  static const Set<String> _stopWords = {
    'অফিস', 'অফিসের', 'জন্য', 'টাকা', 'টাকাগুলো', 'টাকায়', 'ফেরত', 'পেয়েছি', 'পেয়েছি',
    'পেলাম', 'আমি', 'আমার', 'পকেট', 'পকেটে', 'আছে', 'থেকে', 'সেই', 'সেটা', 'যে', 'আর',
    'এবং', 'হলো', 'হল', 'বাবদ', 'রিমবার্সমেন্টের', 'রিমবার্সমেন্ট', 'রিইমবার্সমেন্ট', 'মানসুরের',
    'office', 'from', 'the', 'for', 'reimbursement', 'refund', 'received',
  };
}
