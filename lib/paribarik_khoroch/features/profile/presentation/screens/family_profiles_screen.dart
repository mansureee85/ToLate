import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../shared/controllers/finance_provider.dart';
import '../../../../shared/enums/transaction_type.dart';
import '../../../ai/voice/voice_split_parser.dart';
import '../widgets/profile_directory_card.dart';
import 'member_profile_detail_screen.dart';

class FamilyProfilesScreen extends StatelessWidget {
  const FamilyProfilesScreen({super.key});

  String _getBanglaName(String englishName) {
    final lower = englishName.toLowerCase();
    if (lower.contains('samia')) return 'সামিয়া রহমান';
    if (lower.contains('sarmin')) return 'শারমিন খাতুন';
    if (lower.contains('saria')) return 'সারিয়া রহমান';
    if (lower.contains('mansur')) return 'মানসুর রহমান (Office & Personal)';
    if (lower.contains('mayaz')) return 'মায়াজ রহমান';
    if (lower.contains('majibur') || lower.contains('abba')) return 'মজিবুর রহমান (আব্বা)';
    if (lower.contains('manjarul')) return 'মানজারুল (ভাতিজা)';
    return englishName;
  }

  @override
  Widget build(BuildContext context) {
    final finance = context.watch<FinanceProvider>();
    final members = finance.familyMembers;
    final allMonthExpenses = finance
        .getTransactions()
        .where((t) => t.type == TransactionType.expense || t.type == TransactionType.creditCardPurchase)
        .toList();

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FB),
      appBar: AppBar(
        title: const Text('পারিবারিক প্রোফাইল (Family Profiles)'),
      ),
      body: ListView.builder(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        itemCount: members.length,
        itemBuilder: (context, index) {
          final member = members[index];
          final memberExpenses = allMonthExpenses.where((t) {
            final isMansur = member.name.toLowerCase().contains('mansur');
            if (isMansur) {
              return t.forWhom?.toLowerCase().contains('mansur') == true || t.isOffice;
            }
            return VoiceSplitParser.matchesMember(t.forWhom, member.name);
          }).toList();

          final total = memberExpenses.fold(0.0, (sum, t) => sum + t.amount);

          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: ProfileDirectoryCard(
              name: member.name,
              banglaName: _getBanglaName(member.name),
              thisMonthExpense: total,
              count: memberExpenses.length,
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => MemberProfileDetailScreen(
                      memberName: member.name,
                      memberBanglaName: _getBanglaName(member.name),
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}

