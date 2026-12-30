class VoiceQuantityParser {
  static const units = [
    'kg',
    'gm',
    'ltr',
    'pcs',
    'pair',
    'bag',
    'dozen',
    'hali',
    'packet',
    'bottle',
    'strip',
    'box',
    'set',
    'carton',
    'bundle',
    'tin',
    'maund',
    'm',
    'ft',
    'yard',
  ];

  static const _bnDigits = {'০': '0', '১': '1', '২': '2', '৩': '3', '৪': '4', '৫': '5', '৬': '6', '৭': '7', '৮': '8', '৯': '9'};
  static const Map<String, double> _bnWords = {
    'আড়াইশো': 250.0, 'আড়াইশো': 250.0, 'আড়াইশ': 250.0, 'আড়াইশ': 250.0,
    'দেড়শো': 150.0, 'দেড়শো': 150.0, 'দেড়শ': 150.0, 'দেড়শ': 150.0,
    'পাঁচশো': 500.0, 'পাঁচশ': 500.0, 'পাচশো': 500.0,
    'একশো': 100.0, 'একশ': 100.0, 'দুইশো': 200.0, 'দুইশ': 200.0, 'দুশো': 200.0,
    'তিনশো': 300.0, 'তিনশ': 300.0, 'চারশো': 400.0, 'চারশ': 400.0,
    'ছয়শো': 600.0, 'ছয়শো': 600.0, 'সাতশো': 700.0, 'আটশো': 800.0, 'নয়শো': 900.0, 'নয়শো': 900.0,
    'এগারো': 11.0, 'এগার': 11.0, 'বারো': 12.0, 'বার': 12.0, 'তেরো': 13.0, 'তের': 13.0,
    'চৌদ্দ': 14.0, 'পনেরো': 15.0, 'পনের': 15.0, 'ষোলো': 16.0, 'ষোল': 16.0,
    'সতেরো': 17.0, 'সতের': 17.0, 'আঠারো': 18.0, 'আঠার': 18.0, 'উনিশ': 19.0,
    'বিশ': 20.0, 'কুড়ি': 20.0, 'কুড়ি': 20.0, 'পঁচিশ': 25.0, 'ত্রিশ': 30.0, 'চল্লিশ': 40.0, 'পঞ্চাশ': 50.0,
    'এক': 1.0, 'দুই': 2.0, 'দু': 2.0, 'তিন': 3.0, 'চার': 4.0, 'পাঁচ': 5.0, 'পাচ': 5.0,
    'ছয়': 6.0, 'ছয়': 6.0, 'সাত': 7.0, 'আট': 8.0, 'নয়': 9.0, 'নয়': 9.0, 'দশ': 10.0,
  };

  static const _unitMap = {
    'কেজি': 'kg', 'কিলো': 'kg', 'kg': 'kg',
    'গ্রাম': 'gm', 'gm': 'gm', 'g': 'gm',
    'লিটার': 'ltr', 'লিঃ': 'ltr', 'ltr': 'ltr', 'liter': 'ltr', 'litre': 'ltr',
    'জোড়া': 'pair', 'জোড়া': 'pair', 'জোরা': 'pair', 'pair': 'pair', 'pairs': 'pair',
    'বস্তা': 'bag', 'bag': 'bag', 'bags': 'bag', 'sack': 'bag',
    'ডজন': 'dozen', 'dozen': 'dozen',
    'হালি': 'hali', 'hali': 'hali',
    'প্যাকেট': 'packet', 'packet': 'packet', 'pack': 'packet',
    'বোতল': 'bottle', 'bottle': 'bottle',
    'পাতা': 'strip', 'strip': 'strip',
    'বক্স': 'box', 'box': 'box',
    'সেট': 'set', 'set': 'set', 'sets': 'set',
    'কার্টন': 'carton', 'কার্টুন': 'carton', 'carton': 'carton',
    'বান্ডিল': 'bundle', 'বান্ডেল': 'bundle', 'bundle': 'bundle',
    'টিন': 'tin', 'tin': 'tin',
    'মণ': 'maund', 'মন': 'maund', 'maund': 'maund',
    'মিটার': 'm', 'meter': 'm', 'metre': 'm',
    'ফুট': 'ft', 'ফিট': 'ft', 'ft': 'ft', 'feet': 'ft',
    'গজ': 'yard', 'yard': 'yard',
    'পিস': 'pcs', 'pcs': 'pcs', 'টি': 'pcs', 'টা': 'pcs',
  };

  static ({double? quantity, String? unit}) extract(String rawText) {
    final norm = rawText.split('').map((c) => _bnDigits[c] ?? c).join().toLowerCase();
    final sortedWords = _bnWords.keys.toList()..sort((a, b) => b.length.compareTo(a.length));
    final wordPattern = sortedWords.join('|');
    final unitPattern = _unitMap.keys.join('|');

    // 0. Bengali "এক পোয়া / ১ পোয়া" = 250 gm
    final poaMatch = RegExp(r'(এক|1|দুই|2|তিন|3)\s*(?:পোয়া|পোয়া)').firstMatch(norm);
    if (poaMatch != null) {
      final n = double.tryParse(poaMatch.group(1)!) ?? _bnWords[poaMatch.group(1)!] ?? 1.0;
      return (quantity: n * 250.0, unit: 'gm');
    }

    // 1. Bengali special fractions: আধা/হাফ (0.5), দেড়/দেড় (1.5), আড়াই/আড়াই (2.5), সাড়ে/সাড়ে N (N.5)
    final sareMatch = RegExp('(?:সাড়ে|সাড়ে)\\s*(\\d+|$wordPattern)\\s*($unitPattern)').firstMatch(norm);
    if (sareMatch != null) {
      final base = double.tryParse(sareMatch.group(1)!) ?? _bnWords[sareMatch.group(1)!] ?? 0;
      if (base > 0) return (quantity: base + 0.5, unit: _unitMap[sareMatch.group(2)!]);
    }
    final specialMatch = RegExp('(আধা|হাফ|half|দেড়|দেড়|আড়াই|আড়াই)\\s+($unitPattern)').firstMatch(norm);
    if (specialMatch != null) {
      final w = specialMatch.group(1)!;
      final qty = (w == 'আধা' || w == 'হাফ' || w == 'half') ? 0.5 : (w == 'দেড়' || w == 'দেড়' ? 1.5 : 2.5);
      return (quantity: qty, unit: _unitMap[specialMatch.group(2)!]);
    }

    // 2. Numeric or Bengali word + unit (e.g. "2.5 kg", "আড়াইশো গ্রাম", "বারো পিস", "৫০০ গ্রাম")
    final numMatch = RegExp('(\\d+(?:\\.\\d+)?|$wordPattern)\\s*($unitPattern)(?![a-zA-Z0-9\\u0980-\\u09FF])').firstMatch(norm);
    if (numMatch != null) {
      final qty = double.tryParse(numMatch.group(1)!) ?? _bnWords[numMatch.group(1)!];
      final unit = _unitMap[numMatch.group(2)!];
      if (qty != null && qty > 0 && unit != null) {
        return (quantity: qty, unit: unit);
      }
    }
    return (quantity: null, unit: null);
  }
}
