import 'package:flutter/material.dart';

class ItemVisual {
  final String emoji;
  final Color bgColor;
  const ItemVisual(this.emoji, this.bgColor);
}

class _EmojiRule {
  final List<String> keywords;
  final String emoji;
  final Color bg;
  const _EmojiRule(this.keywords, this.emoji, this.bg);
}

class ItemVisualHelper {
  /// Normalize Bengali decomposed nukta characters (য় -> য়, ড় -> ড়, ঢ় -> ঢ়)
  static String _norm(String input) => input
      .toLowerCase()
      .replaceAll('য়', 'য়')
      .replaceAll('ড়', 'ড়')
      .replaceAll('ঢ়', 'ঢ়');

  static const List<_EmojiRule> _rules = [
    // Farming & Fertilizer (checked BEFORE crops/vegetables so গোবর/সার for টমেটো never shows 🍅!)
    _EmojiRule(['গোবর', 'বিষ্ঠা', 'সার', 'কম্পোস্ট', 'কীটনাশক', 'বীজ', 'চারা', 'মজুরি', 'লেবার', 'fertilizer', 'manure', 'compost', 'seed', 'labor'], '🌱', Color(0xFFE8F5E9)),

    // Personal Care, Grooming & Tissue
    _EmojiRule(['টিস্যু', 'ন্যাপকিন', 'tissue', 'napkin'], '🧻', Color(0xFFE0F7FA)),
    _EmojiRule(['চুল', 'দাড়ি', 'সেলুন', 'শেভ', 'hair', 'barber', 'salon', 'shave'], '💇‍♂️', Color(0xFFF3E5F5)),

    // Fruits & Vegetables (specific before general: আমড়া before আম!)
    _EmojiRule(['আমড়া', 'আমরা', 'পেয়ারা', 'লেবু', 'আমলকি', 'guava', 'lemon'], '🍏', Color(0xFFE8F5E9)),
    _EmojiRule(['আম ', 'আমের', 'mango'], '🥭', Color(0xFFFFF8E1)),
    _EmojiRule(['টমেটো', 'tomato'], '🍅', Color(0xFFFFEBEE)),
    _EmojiRule(['আলু', 'potato'], '🥔', Color(0xFFEFEBE9)),
    _EmojiRule(['পেঁয়াজ', 'পেয়াজ', 'পিয়াজ', 'রসুন', 'আদা', 'onion', 'garlic', 'ginger'], '🧅', Color(0xFFF3E5F5)),
    _EmojiRule(['ফুলকপি', 'ফুলকা', 'বাঁধাকপি', 'সবজি', 'শাক', 'পটল', 'লাউ', 'কুমড়া', 'ঢেঁড়স', 'vegetable'], '🥦', Color(0xFFE8F5E9)),
    _EmojiRule(['বেগুন', 'eggplant', 'brinjal'], '🍆', Color(0xFFF3E5F5)),
    _EmojiRule(['মরিচ', 'কাঁচামরিচ', 'chili'], '🌶️', Color(0xFFFFEBEE)),
    _EmojiRule(['গাজর', 'carrot'], '🥕', Color(0xFFFFF3E0)),
    _EmojiRule(['শসা', 'cucumber'], '🥒', Color(0xFFE8F5E9)),
    _EmojiRule(['কলা', 'banana'], '🍌', Color(0xFFFFFDE7)),
    _EmojiRule(['আপেল', 'কমলা', 'আঙ্গুর', 'আনার', 'লিচু', 'জাম', 'কাঁঠাল', 'তরমুজ', 'ফল', 'apple', 'fruit'], '🍎', Color(0xFFFFEBEE)),

    // Protein, Dairy, Bakery & Snacks
    _EmojiRule(['মাছ', 'fish', 'ইলিশ', 'রুই', 'কাতলা', 'পাঙ্গাস', 'তেলাপিয়া', 'চিংড়ি'], '🐟', Color(0xFFE3F2FD)),
    _EmojiRule(['মুরগি', 'মোরগ', 'chicken', 'poultry'], '🐓', Color(0xFFFFF3E0)),
    _EmojiRule(['মাংস', 'গরু', 'খাসি', 'beef', 'mutton', 'meat'], '🥩', Color(0xFFFFEBEE)),
    _EmojiRule(['ডিম', 'egg'], '🥚', Color(0xFFFFF8E1)),
    _EmojiRule(['দুধ', 'milk', 'দই', 'লাচ্ছি'], '🥛', Color(0xFFE0F7FA)),
    _EmojiRule(['কেক', 'প্যাস্ট্রি', 'cake'], '🍰', Color(0xFFFCE4EC)),
    _EmojiRule(['বিস্কুট', 'কুকি', 'biscuit', 'cookie'], '🍪', Color(0xFFFFF3E0)),
    _EmojiRule(['রুটি', 'পাউরুটি', 'পরোটা', 'bread'], '🍞', Color(0xFFFFF8E1)),
    _EmojiRule(['সিঙ্গারা', 'সমুচা', 'পিঠা', 'নাস্তা', 'snack'], '🥟', Color(0xFFFFF3E0)),
    _EmojiRule(['চা ', 'চায়ের', 'কফি', 'tea', 'coffee'], '☕', Color(0xFFEFEBE9)),
    _EmojiRule(['মিষ্টি', 'চকলেট', 'আইসক্রিম', 'sweet', 'chocolate'], '🍬', Color(0xFFFCE4EC)),
    _EmojiRule(['পানি', 'water', 'মিনারেল'], '💧', Color(0xFFE3F2FD)),
    _EmojiRule(['চাল', 'ভাত', 'বিরিয়ানি', 'খিচুড়ি', 'rice'], '🍚', Color(0xFFE0F2F1)),
    _EmojiRule(['তেল', 'সয়াবিন', 'সরিষার তেল', 'oil'], '🫒', Color(0xFFF1F8E9)),
    _EmojiRule(['ডাল', 'আটা', 'ময়দা', 'চিনি', 'লবণ', 'মশলা', 'হলুদ', 'জিরা'], '🧂', Color(0xFFFFF8E1)),

    // Medical & Baby Care (diaper safety pin instead of baby face!)
    _EmojiRule(['ওষুধ', 'ঔষধ', 'ডাক্তার', 'হাসপাতাল', 'টেস্ট', 'সিরাপ', 'medic', 'pharmacy', 'doctor'], '💊', Color(0xFFFFEBEE)),
    _EmojiRule(['প্যাম্পার্স', 'পেম্পার্স', 'ডায়াপার', 'ডায়াপার', 'pamper', 'diaper'], '🧷', Color(0xFFFCE4EC)),
    _EmojiRule(['সাবান', 'শ্যাম্পু', 'ডিটারজেন্ট', 'হুইল', 'সার্ফ', 'লন্ড্রি', 'soap', 'shampoo'], '🧼', Color(0xFFE0F7FA)),
    _EmojiRule(['টুথপেস্ট', 'ব্রাশ', 'পেস্ট', 'toothpaste'], '🪥', Color(0xFFE3F2FD)),

    // Transport (exact vehicle matching!)
    _EmojiRule(['ট্রেন', 'রেল', 'train', 'rail'], '🚆', Color(0xFFE8EAF6)),
    _EmojiRule(['বাস', 'bus'], '🚌', Color(0xFFE8EAF6)),
    _EmojiRule(['অটো', 'ইজিবাইক', 'মিশুক', 'auto'], '🛺', Color(0xFFE0F2F1)),
    _EmojiRule(['রিকশা', 'rickshaw'], '🚲', Color(0xFFE8F5E9)),
    _EmojiRule(['সিএনজি', 'ট্যাক্সি', 'উবার', 'পাঠাও', 'cng', 'taxi', 'uber'], '🚕', Color(0xFFFFF8E1)),
    _EmojiRule(['নৌকা', 'বোট', 'লঞ্চ', 'ট্রলার', 'boat', 'launch'], '⛵', Color(0xFFE3F2FD)),
    _EmojiRule(['বিমান', 'ফ্লাইট', 'air', 'flight'], '✈️', Color(0xFFE3F2FD)),
    _EmojiRule(['অকটেন', 'পেট্রোল', 'ডিজেল', 'ফুয়েল', 'fuel', 'octane', 'petrol'], '⛽', Color(0xFFFFF3E0)),
    _EmojiRule(['বাইক', 'মোটরসাইকেল', 'bike', 'motorcycle'], '🏍️', Color(0xFFFFF3E0)),
    _EmojiRule(['ভ্যান', 'van'], '🚐', Color(0xFFE8EAF6)),

    // Education, Shopping, Bills & Home
    _EmojiRule(['স্কুল', 'কলেজ', 'বই', 'খাতা', 'কোচিং', 'টিউশন', 'education', 'school', 'tuition'], '📚', Color(0xFFE3F2FD)),
    _EmojiRule(['কলম', 'পেন্সিল', 'স্টেশনারি', 'pen'], '🖊️', Color(0xFFE8EAF6)),
    _EmojiRule(['জুতা', 'স্যান্ডেল', 'shoe', 'sandal'], '👟', Color(0xFFF3E5F5)),
    _EmojiRule(['জামা', 'শার্ট', 'প্যান্ট', 'পাঞ্জাবি', 'গেঞ্জি', 'shirt', 'pant'], '👕', Color(0xFFE3F2FD)),
    _EmojiRule(['শাড়ি', 'থ্রিপিস', 'কাপড়', 'ড্রেস', 'cloth', 'dress', 'shopping'], '👗', Color(0xFFF3E5F5)),
    _EmojiRule(['রিচার্জ', 'ফ্লেক্সি', 'মোবাইল', 'চার্জার', 'recharge', 'mobile'], '📱', Color(0xFFE0F7FA)),
    _EmojiRule(['ইন্টারনেট', 'ওয়াইফাই', 'ব্রডব্যান্ড', 'wifi', 'internet'], '📶', Color(0xFFE3F2FD)),
    _EmojiRule(['বিদ্যুৎ', 'কারেন্ট', 'বাল্ব', 'লাইট', 'electricity', 'bill'], '💡', Color(0xFFFFF8E1)),
    _EmojiRule(['গ্যাস', 'সিলিন্ডার', 'gas'], '🔥', Color(0xFFFFF3E0)),
    _EmojiRule(['দান', 'সদকা', 'যাকাত', 'মসজিদ', 'মাদ্রাসা', 'charity', 'donation'], '🤲', Color(0xFFE8F5E9)),
    _EmojiRule(['বাসা ভাড়া', 'বাড়ি ভাড়া', 'home rent', 'rent'], '🏠', Color(0xFFEFEBE9)),
  ];

  static List<ItemVisual> visualsOf({
    String? item,
    String? category,
    String? note,
    bool isCredit = false,
  }) {
    if (isCredit) return const [ItemVisual('💰', Color(0xFFE8F5E9))];
    final itemText = ' ${_norm(item ?? '')} ';
    final fullText = ' ${_norm(item ?? '')} ${_norm(category ?? '')} ${_norm(note ?? '')} ';

    final found = <ItemVisual>[];
    final seenEmoji = <String>{};

    // First scan item name for exact multi-item emojis (up to 3!)
    for (final rule in _rules) {
      if (found.length >= 3) break;
      if (rule.keywords.any(itemText.contains) && !seenEmoji.contains(rule.emoji)) {
        seenEmoji.add(rule.emoji);
        found.add(ItemVisual(rule.emoji, rule.bg));
      }
    }
    if (found.isNotEmpty) return found;

    // Fallback: scan category + note
    for (final rule in _rules) {
      if (rule.keywords.any(fullText.contains)) {
        return [ItemVisual(rule.emoji, rule.bg)];
      }
    }

    if (fullText.contains('ভাড়া') || fullText.contains('ভাড়া') || fullText.contains('transport') || fullText.contains('ticket')) {
      return const [ItemVisual('🛺', Color(0xFFE8EAF6))];
    }
    if (fullText.contains('grocery')) return const [ItemVisual('🛒', Color(0xFFE0F2F1))];
    if (fullText.contains('food') || fullText.contains('meal') || fullText.contains('মিল')) {
      return const [ItemVisual('🍽️', Color(0xFFFFF3E0))];
    }
    return const [ItemVisual('🛍️', Color(0xFFE8F5E9))];
  }

  static ItemVisual of({
    String? item,
    String? category,
    String? note,
    bool isCredit = false,
  }) =>
      visualsOf(item: item, category: category, note: note, isCredit: isCredit).first;

  static Widget buildAvatar({
    String? item,
    String? category,
    String? note,
    bool isCredit = false,
    double size = 42,
  }) {
    final list = visualsOf(item: item, category: category, note: note, isCredit: isCredit);
    if (list.length == 1) {
      return CircleAvatar(
        radius: size / 2,
        backgroundColor: list.first.bgColor,
        child: Text(list.first.emoji, style: TextStyle(fontSize: size * 0.48)),
      );
    }
    if (list.length == 2) {
      return Container(
        width: size + 4,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: list.first.bgColor,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.black.withOpacity(0.06)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(list[0].emoji, style: TextStyle(fontSize: size * 0.38)),
            Text(list[1].emoji, style: TextStyle(fontSize: size * 0.38)),
          ],
        ),
      );
    }
    return Container(
      width: size + 6,
      height: size + 2,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: list.first.bgColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.black.withOpacity(0.06)),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(list[0].emoji, style: TextStyle(fontSize: size * 0.33, height: 1.05)),
              Text(list[1].emoji, style: TextStyle(fontSize: size * 0.33, height: 1.05)),
            ],
          ),
          Text(list[2].emoji, style: TextStyle(fontSize: size * 0.33, height: 1.05)),
        ],
      ),
    );
  }
}
