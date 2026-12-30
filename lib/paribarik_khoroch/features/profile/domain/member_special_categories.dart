import 'package:flutter/material.dart';
import '../../../shared/models/transaction_model.dart';

class MemberCategoryBoxDef {
  final String id;
  final String title;
  final IconData icon;
  final Color color;
  final bool Function(TransactionModel tx) matches;

  const MemberCategoryBoxDef({
    required this.id,
    required this.title,
    required this.icon,
    required this.color,
    required this.matches,
  });
}

class MemberSpecialCategories {
  static String _text(TransactionModel t) =>
      '${t.category ?? ''} ${t.subcategory ?? ''} ${t.item ?? ''} ${t.note ?? ''}'.toLowerCase();

  static bool _isMedical(TransactionModel t) {
    final s = _text(t);
    return s.contains('medic') ||
        s.contains('doctor') ||
        s.contains('hospital') ||
        s.contains('pharmacy') ||
        s.contains('ওষুধ') ||
        s.contains('ঔষধ') ||
        s.contains('ডাক্তার') ||
        s.contains('চিকিৎসা') ||
        s.contains('হাসপাতাল') ||
        s.contains('টেস্ট');
  }

  static bool _isRecharge(TransactionModel t) {
    final s = _text(t);
    return s.contains('recharge') ||
        s.contains('mobile') ||
        s.contains('flexi') ||
        s.contains('রিচার্জ') ||
        s.contains('ফ্লেক্সি') ||
        s.contains('মিনিট') ||
        s.contains('এমবি');
  }

  static bool _isEducation(TransactionModel t) {
    final s = _text(t);
    return s.contains('education') ||
        s.contains('school') ||
        s.contains('tuition') ||
        s.contains('coaching') ||
        s.contains('স্কুল') ||
        s.contains('কোচিং') ||
        s.contains('টিউশন') ||
        s.contains('বই') ||
        s.contains('খাতা') ||
        s.contains('কলম') ||
        s.contains('বেতন') ||
        s.contains('ভর্তি');
  }

  static bool _isFood(TransactionModel t) {
    final s = _text(t);
    return s.contains('food') ||
        s.contains('snack') ||
        s.contains('fruit') ||
        s.contains('grocery') ||
        s.contains('milk') ||
        s.contains('খাবার') ||
        s.contains('নাস্তা') ||
        s.contains('বিস্কুট') ||
        s.contains('কেক') ||
        s.contains('কলা') ||
        s.contains('ডিম') ||
        s.contains('দুধ') ||
        s.contains('ফল') ||
        s.contains('ডাব') ||
        s.contains('মাছ') ||
        s.contains('মাংস') ||
        s.contains('সবজি') ||
        s.contains('মিষ্টি');
  }

  static bool _isPaddy(TransactionModel t) {
    final s = _text(t);
    return s.contains('ধান') || s.contains('paddy') || s.contains('বাৎসরিক চাল');
  }

  static bool _isAllowance(TransactionModel t) {
    final s = _text(t);
    if (_isMedical(t) || _isFood(t) || _isPaddy(t)) return false;
    return s.contains('allowance') ||
        s.contains('ভাতা') ||
        s.contains('হাতখরচ') ||
        s.contains('নগদ') ||
        s.contains('মাসিক টাকা') ||
        s.contains('টাকা দে') ||
        s.contains('টাকা দি') ||
        (t.category ?? '').toLowerCase() == 'personal';
  }

  static bool isParentsMember(String memberName) {
    final l = memberName.toLowerCase();
    return l.contains('abba') || l.contains('majibur') || l.contains('আব্বা') || l.contains('বাবা');
  }

  static String displayName(String memberName) {
    if (isParentsMember(memberName)) return 'বাবা-মা (আব্বা)';
    return memberName;
  }

  static List<MemberCategoryBoxDef> specialBoxesFor(String memberName) {
    final l = memberName.toLowerCase();
    if (l.contains('sarmin') || l.contains('sharmin') || l.contains('শারমিন') || l.contains('সারমিন')) {
      return [
        MemberCategoryBoxDef(id: 'medical', title: 'চিকিৎসা', icon: Icons.medical_services_outlined, color: const Color(0xFFD32F2F), matches: _isMedical),
        MemberCategoryBoxDef(id: 'recharge', title: 'মোবাইল রিচার্জ', icon: Icons.phone_android_rounded, color: const Color(0xFF00796B), matches: _isRecharge),
      ];
    }
    if (l.contains('samia') || l.contains('সামিয়া') || l.contains('সামিয়া') || l.contains('saria') || l.contains('সারিয়া') || l.contains('সারিয়া')) {
      return [
        MemberCategoryBoxDef(id: 'education', title: 'শিক্ষা (Education)', icon: Icons.school_rounded, color: const Color(0xFF3949AB), matches: _isEducation),
        MemberCategoryBoxDef(id: 'medical', title: 'চিকিৎসা', icon: Icons.medical_services_outlined, color: const Color(0xFFD32F2F), matches: _isMedical),
        MemberCategoryBoxDef(id: 'food', title: 'খাবার', icon: Icons.restaurant_rounded, color: const Color(0xFFE65100), matches: _isFood),
      ];
    }
    if (l.contains('mayaz') || l.contains('মায়াজ') || l.contains('মায়াজ')) {
      return [
        MemberCategoryBoxDef(id: 'medical', title: 'চিকিৎসা', icon: Icons.medical_services_outlined, color: const Color(0xFFD32F2F), matches: _isMedical),
        MemberCategoryBoxDef(id: 'food', title: 'খাবার', icon: Icons.restaurant_rounded, color: const Color(0xFFE65100), matches: _isFood),
      ];
    }
    if (isParentsMember(memberName)) {
      return [
        MemberCategoryBoxDef(id: 'allowance', title: 'মাসিক ভাতা / নগদ', icon: Icons.payments_rounded, color: const Color(0xFF2E7D32), matches: _isAllowance),
        MemberCategoryBoxDef(id: 'medical', title: 'চিকিৎসা', icon: Icons.medical_services_outlined, color: const Color(0xFFD32F2F), matches: _isMedical),
        MemberCategoryBoxDef(id: 'food', title: 'খাবার', icon: Icons.restaurant_rounded, color: const Color(0xFFE65100), matches: _isFood),
        MemberCategoryBoxDef(id: 'paddy', title: 'বাৎসরিক ধান ক্রয়', icon: Icons.grass_rounded, color: const Color(0xFF6D4C41), matches: _isPaddy),
      ];
    }
    return const [];
  }
}
