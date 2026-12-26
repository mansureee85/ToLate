import 'voice_quantity_parser.dart';

class VoiceSplitItem {
  String forWhom;
  double amount;
  String item;
  String? paidBy;
  String? category;
  double? quantity;
  String? unit;

  VoiceSplitItem({
    required this.forWhom,
    required this.amount,
    required this.item,
    this.paidBy,
    this.category,
    this.quantity,
    this.unit,
  });
}

class VoiceSplitParser {
  static const Map<String, List<String>> _memberAliases = {
    'Samia Rahman': ['সামিয়া', 'সামিয়া', 'samia'],
    'Saria Rahman': ['সারিয়া', 'সারিয়া', 'শারিয়া', 'শারিয়া', 'শারিয়ান', 'সারিয়ান', 'saria', 'sharia', 'sarian', 'sharian'],
    'Manjarul (Vatija)': ['মঞ্জারুল', 'মনজারুল', 'মঞ্জুরুল', 'ভাতিজা', 'manjarul', 'manjurul', 'monjarul', 'vatija'],
    'Sarmin Khatun': ['শারমিন', 'সারমিন', 'সারমীন', 'শারমীন', 'sarmin', 'sharmin'],
    'Mayaz Rahman': ['মায়াজ', 'মায়াজ', 'mayaz'],
    'Majibur Rahman (Abba)': ['আব্বা', 'মজিবুর', 'abba', 'majibur'],
    'Mansur Rahman': ['মনসুর', 'mansur'],
  };

  static String normalizeMemberName(String rawName) {
    final trimmed = rawName.trim();
    if (trimmed.isEmpty) return trimmed;
    final lower = trimmed.toLowerCase();
    for (final entry in _memberAliases.entries) {
      if (lower == entry.key.toLowerCase() ||
          entry.value.any((alias) => lower.contains(alias))) {
        return entry.key;
      }
    }
    return trimmed;
  }

  static bool matchesMember(String? txForWhom, String memberName) {
    if (txForWhom == null || txForWhom.trim().isEmpty) return false;
    final normTx = normalizeMemberName(txForWhom).toLowerCase();
    final normMember = normalizeMemberName(memberName).toLowerCase();
    return normTx == normMember ||
        normTx.contains(normMember) ||
        normMember.contains(normTx);
  }

  static String? normalizeAccountName(String? raw) {
    final l = (raw ?? '').trim().toLowerCase();
    if (l.isEmpty) return null;
    if (l.contains('sarmin') || l.contains('sharmin') || l.contains('শারমিন') || l.contains('সারমিন')) {
      return "Sarmin's Money";
    }
    if (l.contains('mansur') || l.contains('মানসুর') || l.contains('মনসুর') || l.contains('পকেট') || l.contains('pocket')) {
      return 'Mansur Pocket';
    }
    if (l.contains('pubali') || l.contains('পূবালী') || l.contains('পুবালী')) return 'Pubali Bank';
    if (l.contains('bkash') || l.contains('বিকাশ')) return 'bKash';
    if (l.contains('nagad') || l.contains('নগদ')) return 'Nagad';
    if (l.contains('rocket') || l.contains('রকেট')) return 'Rocket';
    return raw?.trim();
  }

  static List<String> _extractOrderedAccountsFromText(String rawText) {
    final l = rawText.toLowerCase();
    final found = <({int idx, String acc})>[];
    final patterns = <String, List<String>>{
      'Mansur Pocket': ['মানসুরের পকেট', 'মনসুরের পকেট', 'আমার পকেট', 'mansur pocket'],
      "Sarmin's Money": ['শারমিনের পকেট', 'সারমিনের পকেট', 'শারমিনের টাকা', 'সারমিনের টাকা', 'শারমিনের কাছ', "sarmin's money", 'sarmin money'],
      'Pubali Bank': ['পূবালী ব্যাংক', 'পুবালী ব্যাংক', 'pubali bank'],
      'bKash': ['বিকাশ', 'bkash'],
      'Nagad': ['নগদ', 'nagad'],
      'Rocket': ['রকেট', 'rocket'],
    };
    for (final entry in patterns.entries) {
      int best = -1;
      for (final p in entry.value) {
        final idx = l.indexOf(p);
        if (idx != -1 && (best == -1 || idx < best)) best = idx;
      }
      if (best != -1) found.add((idx: best, acc: entry.key));
    }
    found.sort((a, b) => a.idx.compareTo(b.idx));
    return found.map((e) => e.acc).toList();
  }

  static bool isMemberSplit(List<VoiceSplitItem> items) {
    if (items.length < 2) return false;
    final distinctMembers = items.map((e) => e.forWhom.trim().toLowerCase()).toSet();
    if (distinctMembers.length >= 2) return true;
    final distinctAccounts = items
        .map((e) => (e.paidBy ?? '').trim().toLowerCase())
        .where((a) => a.isNotEmpty)
        .toSet();
    return distinctAccounts.length >= 2;
  }

  static List<VoiceSplitItem> parseFromGeminiJson(dynamic rawSplits, {String rawText = ''}) {
    if (rawSplits is! List) return [];
    final items = <VoiceSplitItem>[];
    for (final entry in rawSplits) {
      if (entry is Map) {
        final rawMember = entry['forWhom']?.toString().trim() ?? '';
        final member = rawMember.isNotEmpty ? normalizeMemberName(rawMember) : 'Family';
        final amount = (entry['amount'] is num) ? (entry['amount'] as num).toDouble() : 0.0;
        final item = entry['item']?.toString().trim() ?? '';
        final paidBy = normalizeAccountName(entry['paidBy']?.toString());
        final cat = entry['category']?.toString().trim();
        final q = VoiceQuantityParser.extract(item);
        if (amount > 0) {
          items.add(VoiceSplitItem(
            forWhom: member,
            amount: amount,
            item: item,
            paidBy: paidBy,
            category: (cat != null && cat.isNotEmpty) ? cat : null,
            quantity: q.quantity,
            unit: q.unit,
          ));
        }
      }
    }
    if (items.length >= 2 && rawText.isNotEmpty && items.every((e) => e.paidBy == null)) {
      final ordered = _extractOrderedAccountsFromText(rawText);
      if (ordered.length >= 2) {
        for (int i = 0; i < items.length && i < ordered.length; i++) {
          items[i].paidBy = ordered[i];
        }
      }
    }
    // If Gemini split an item across 2+ members but kept the full total quantity (e.g. "১০টি ডিম") on every row,
    // automatically divide the quantity equally across the members (e.g. "৫টি ডিম" each).
    if (items.length >= 2 && isMemberSplit(items)) {
      final firstItem = items.first.item.trim();
      final allSameItem = firstItem.isNotEmpty &&
          items.every((e) => e.item.trim().toLowerCase() == firstItem.toLowerCase());
      if (allSameItem) {
        final itemQty = VoiceQuantityParser.extract(firstItem);
        final rawQty = rawText.isNotEmpty ? VoiceQuantityParser.extract(rawText) : itemQty;
        if (itemQty.quantity != null &&
            itemQty.quantity! > 0 &&
            (rawQty.quantity == null || (itemQty.quantity! - rawQty.quantity!).abs() < 0.01)) {
          final splitRes = splitItemQuantityLabel(firstItem, items.length, rawText: rawText);
          for (final row in items) {
            row.item = splitRes.item;
            row.quantity = splitRes.quantity;
            row.unit = splitRes.unit ?? row.unit;
          }
        }
      }
    }
    return items.length >= 2 ? items : [];
  }

  static List<VoiceSplitItem> tryParseLocal(String rawText) {
    final normalized = _normalizeBnDigits(rawText);
    final lower = normalized.toLowerCase();

    final unitPriceMatch = RegExp(
      r'(\d+(?:\.\d+)?)\s*(?:টাকা|tk|taka)\s*(?:করে|প্রতি|each|per)',
      caseSensitive: false,
    ).firstMatch(lower);
    final unitPrice = unitPriceMatch != null
        ? (double.tryParse(unitPriceMatch.group(1)!) ?? 0.0)
        : 0.0;

    final matches = <({int index, String member})>[];
    for (final entry in _memberAliases.entries) {
      int bestIdx = -1;
      for (final alias in entry.value) {
        final idx = lower.indexOf(alias);
        if (idx != -1 && (bestIdx == -1 || idx < bestIdx)) bestIdx = idx;
      }
      if (bestIdx != -1) matches.add((index: bestIdx, member: entry.key));
    }
    if (matches.length < 2) return [];
    matches.sort((a, b) => a.index.compareTo(b.index));

    final result = <VoiceSplitItem>[];
    for (int i = 0; i < matches.length; i++) {
      final start = i == 0 ? 0 : matches[i - 1].index;
      final end = i + 1 < matches.length ? matches[i + 1].index : lower.length;
      final beforeSlice = lower.substring(start, matches[i].index);
      final afterSlice = lower.substring(matches[i].index, end);

      final beforeNums = RegExp(r'\b(\d+(?:\.\d+)?)\s*(?:টা|টি|পিস|টাকা|tk)?\b')
          .allMatches(beforeSlice)
          .toList();
      final afterNum = RegExp(r'\b(\d+(?:\.\d+)?)\s*(?:টা|টি|পিস|টাকা|tk)?\b')
          .firstMatch(afterSlice);

      double qtyOrAmt = 0;
      if (beforeNums.isNotEmpty) {
        qtyOrAmt = double.tryParse(beforeNums.last.group(1)!) ?? 0;
      } else if (afterNum != null) {
        qtyOrAmt = double.tryParse(afterNum.group(1)!) ?? 0;
      }
      if (qtyOrAmt <= 0) continue;

      final isQty = unitPrice > 0;
      final finalAmt = isQty ? qtyOrAmt * unitPrice : qtyOrAmt;
      final itemDesc = isQty ? '${qtyOrAmt.toStringAsFixed(0)}টি আইটেম' : 'ব্যক্তিগত অংশ';
      result.add(VoiceSplitItem(forWhom: matches[i].member, amount: finalAmt, item: itemDesc));
    }
    return result.length >= 2 ? result : [];
  }

  static List<String> detectMentionedMembers(String rawText) {
    final lower = rawText.toLowerCase();
    // Strip payer-only phrases so "শারমিনের পকেট থেকে" or "মানসুরের পকেট থেকে" isn't treated as a beneficiary
    final cleaned = lower
        .replaceAll(RegExp(r'(?:মানসুরের|মনসুরের|শারমিনের|সারমিনের|সারমীনের|শারমীনের)\s*(?:পকেট|টাকা|কাছ|একাউন্ট|অ্যাকাউন্ট)'), '')
        .replaceAll(RegExp(r"(?:mansur|sarmin|sharmin)(?:'s)?\s*(?:pocket|money|account)"), '');

    final found = <({int idx, String member})>[];
    for (final entry in _memberAliases.entries) {
      int bestIdx = -1;
      for (final alias in entry.value) {
        final idx = cleaned.indexOf(alias);
        if (idx != -1 && (bestIdx == -1 || idx < bestIdx)) bestIdx = idx;
      }
      if (bestIdx != -1) found.add((idx: bestIdx, member: entry.key));
    }
    found.sort((a, b) => a.idx.compareTo(b.idx));
    return found.map((e) => e.member).toList();
  }

  /// If user mentions 2+ family members on a single expense (e.g. "সামিয়া ও সারিয়ার জন্য ডাব ১৩০ টাকা"),
  /// split the total amount equally across all mentioned members.
  static List<VoiceSplitItem> detectEqualMemberSplit(
    String rawText, {
    required double totalAmount,
    required String item,
    String? category,
    String? paidBy,
  }) {
    if (totalAmount <= 0) return [];
    final members = detectMentionedMembers(rawText);
    if (members.length < 2) return [];

    final perPerson = double.parse((totalAmount / members.length).toStringAsFixed(2));
    final splitLabel = splitItemQuantityLabel(
      item.trim().isNotEmpty ? item.trim() : 'যৌথ খরচ',
      members.length,
      rawText: rawText,
    );
    final items = <VoiceSplitItem>[];
    double running = 0.0;
    for (int i = 0; i < members.length; i++) {
      final amt = (i == members.length - 1)
          ? double.parse((totalAmount - running).toStringAsFixed(2))
          : perPerson;
      running += amt;
      items.add(VoiceSplitItem(
        forWhom: members[i],
        amount: amt,
        item: splitLabel.item,
        paidBy: paidBy,
        category: category,
        quantity: splitLabel.quantity,
        unit: splitLabel.unit,
      ));
    }
    return items;
  }

  /// Divides an item's total quantity by [count] (e.g. "১০টি ডিম" ÷ 2 ➔ "৫টি ডিম").
  static ({String item, double? quantity, String? unit}) splitItemQuantityLabel(
    String item,
    int count, {
    String? rawText,
  }) {
    if (count < 2) {
      final q = VoiceQuantityParser.extract(item);
      return (item: item, quantity: q.quantity, unit: q.unit);
    }
    var q = VoiceQuantityParser.extract(item);
    if ((q.quantity == null || q.quantity! <= 0) && rawText != null && rawText.isNotEmpty) {
      q = VoiceQuantityParser.extract(rawText);
    }
    if (q.quantity == null || q.quantity! <= 0) {
      return (item: item, quantity: null, unit: null);
    }

    final totalQty = q.quantity!;
    final perQty = double.parse((totalQty / count).toStringAsFixed(2));
    final useBn = RegExp(r'[০-৯]').hasMatch(item);
    String fmt(double v, {required bool bn}) {
      final s = v % 1 == 0 ? v.toInt().toString() : v.toString();
      if (!bn) return s;
      const d = ['০', '১', '২', '৩', '৪', '৫', '৬', '৭', '৮', '৯'];
      return s.split('').map((c) {
        final code = c.codeUnitAt(0) - 48;
        return (code >= 0 && code <= 9) ? d[code] : c;
      }).join();
    }

    final totalEn = fmt(totalQty, bn: false);
    final totalBn = fmt(totalQty, bn: true);
    final perStr = fmt(perQty, bn: useBn);

    String updated = item;
    if (updated.contains(totalBn)) {
      updated = updated.replaceFirst(totalBn, perStr);
    } else if (updated.contains(totalEn)) {
      updated = updated.replaceFirst(totalEn, perStr);
    }
    return (item: updated, quantity: perQty, unit: q.unit);
  }

  static String _normalizeBnDigits(String input) {
    const bn = ['০', '১', '২', '৩', '৪', '৫', '৬', '৭', '৮', '৯'];
    var out = input;
    for (int i = 0; i < bn.length; i++) {
      out = out.replaceAll(bn[i], '$i');
    }
    return out;
  }
}
