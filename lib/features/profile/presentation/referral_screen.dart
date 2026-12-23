import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../app/app_colors.dart';
import '../../../app/app_text_styles.dart';
import '../../../core/errors/error_mapper.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../data/repositories/auth_repository.dart';
import '../../../data/repositories/referral_repository.dart';

/// 5-Friend Referral Program Screen: Invite 5 friends -> Unlock 1 Free 7-Day Featured Boost.
class ReferralScreen extends StatefulWidget {
  const ReferralScreen({super.key});

  @override
  State<ReferralScreen> createState() => _ReferralScreenState();
}

class _ReferralScreenState extends State<ReferralScreen> {
  final TextEditingController _friendCodeCtrl = TextEditingController();
  final TextEditingController _inviteEntryCtrl = TextEditingController();

  @override
  void dispose() {
    _friendCodeCtrl.dispose();
    _inviteEntryCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthRepository>().currentUser;
    final refRepo = context.watch<ReferralRepository>();
    final myCode = refRepo.referralCodeForUser(user?.id ?? 'guest01');
    final progress = refRepo.currentCycleProgress;
    final progressRatio = progress / ReferralRepository.targetFriendsPerBoost;

    final shareText =
        '🏠 ToLate Bangladesh অ্যাপে সহজেই বাসা ভাড়া, ফ্ল্যাট ও জমি খুঁজুন (বাংলা ভয়েস সার্চ ও যাচাইকৃত ভাড়াটিয়া রিভিউসহ)!\n\n'
        'আমার রেফারেল কোড ব্যবহার করুন: $myCode';

    return Scaffold(
      appBar: AppBar(title: Text(context.tr('রেফার করুন ও ফ্রি বুস্ট জিতুন', 'Refer & Earn Free Boost'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Hero Banner
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppColors.primaryDark, AppColors.primary],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.card_giftcard_rounded, color: Colors.amberAccent, size: 26),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        context.tr(
                          '৫ জন বন্ধুকে ইনভাইট করলেই ১টি ফ্রি ফিচার্ড বুস্ট!',
                          'Invite 5 friends & unlock 1 Free Featured Boost!',
                        ),
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 15.5,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  context.tr(
                    'আপনার বর্তমান ফ্রি বুস্ট ক্রেডিট: ${refRepo.freeBoostCredits} টি',
                    'Your Free Boost Credits: ${refRepo.freeBoostCredits}',
                  ),
                  style: const TextStyle(
                    color: Colors.amberAccent,
                    fontWeight: FontWeight.w700,
                    fontSize: 13.5,
                  ),
                ),
                const SizedBox(height: 10),
                LinearProgressIndicator(
                  value: progressRatio,
                  minHeight: 8,
                  borderRadius: BorderRadius.circular(6),
                  backgroundColor: Colors.white24,
                  color: Colors.amberAccent,
                ),
                const SizedBox(height: 6),
                Text(
                  context.tr(
                    'অগ্রগতি: $progress / ৫ জন বন্ধু (আর মাত্র ${refRepo.remainingForNextBoost} জন বাকি)',
                    'Progress: $progress / 5 friends (${refRepo.remainingForNextBoost} more to go)',
                  ),
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // My Referral Code Card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(context.tr('আপনার রেফারেল কোড', 'Your Referral Code'), style: AppTextStyles.headingSmall),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceVariant,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            myCode,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1.2,
                              color: AppColors.primary,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        TextButton.icon(
                          icon: const Icon(Icons.copy_rounded, size: 17),
                          label: Text(context.tr('কপি', 'Copy')),
                          onPressed: () async {
                            await Clipboard.setData(ClipboardData(text: myCode));
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(context.trRead('রেফারেল কোড কপি হয়েছে!', 'Referral code copied!')),
                                ),
                              );
                            }
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF25D366),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
                          ),
                          icon: const Icon(Icons.chat_rounded, size: 17),
                          label: Text(
                            context.tr('WhatsApp', 'WhatsApp'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
                          ),
                          onPressed: () => launchUrl(
                            Uri.https('wa.me', '/', {'text': shareText}),
                            mode: LaunchMode.externalApplication,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
                          ),
                          icon: const Icon(Icons.share_outlined, size: 17),
                          label: Text(
                            context.tr('লিংক কপি', 'Copy Link'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
                          ),
                          onPressed: () async {
                            await Clipboard.setData(ClipboardData(text: shareText));
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(context.trRead('ইনভাইট মেসেজ কপি হয়েছে!', 'Invite message copied!')),
                                ),
                              );
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Record an invited friend (tracks up to 5 -> unlocks boost)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(context.tr('আমন্ত্রিত বন্ধু যুক্ত করুন', 'Add Invited Friend'), style: AppTextStyles.headingSmall),
                  const SizedBox(height: 6),
                  Text(
                    context.tr(
                      'আপনার কোড দিয়ে যেসব বন্ধু যোগ দিয়েছে তাদের নাম বা ফোন নম্বর যুক্ত করে হিসাব রাখুন:',
                      'Track friends who joined with your code by adding their name or phone:',
                    ),
                    style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _inviteEntryCtrl,
                          decoration: InputDecoration(
                            hintText: context.tr('বন্ধুর নাম বা 017XXXXXXXX', 'Friend name or 017XXXXXXXX'),
                            isDense: true,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton(
                        onPressed: () async {
                          try {
                            final unlocked = await refRepo.recordInvitedFriend(
                              _inviteEntryCtrl.text,
                            );
                            _inviteEntryCtrl.clear();
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    unlocked
                                        ? context.trRead(
                                            'অভিনন্দন! ৫ জন বন্ধু পূর্ণ হয়েছে—আপনি ১টি ফ্রি ফিচার্ড বুস্ট ক্রেডিট পেয়েছেন!',
                                            'Congrats! 5 friends reached—you unlocked 1 Free Featured Boost Credit!',
                                          )
                                        : context.trRead(
                                            'বন্ধু যুক্ত হয়েছে! আর ${refRepo.remainingForNextBoost} জন হলেই ফ্রি বুস্ট পাবেন।',
                                            'Friend added! ${refRepo.remainingForNextBoost} more to unlock a free boost.',
                                          ),
                                  ),
                                  backgroundColor:
                                      unlocked ? AppColors.success : AppColors.primary,
                                ),
                              );
                            }
                          } catch (e) {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text(ErrorMapper.mapToMessage(e))),
                              );
                            }
                          }
                        },
                        child: Text(context.tr('যুক্ত করুন', 'Add')),
                      ),
                    ],
                  ),
                  if (refRepo.invitedFriends.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: refRepo.invitedFriends
                          .map((f) => Chip(
                                avatar: const Icon(Icons.person_outline, size: 15),
                                label: Text(f, style: const TextStyle(fontSize: 11.5)),
                              ))
                          .toList(),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Apply someone else's code
          if (refRepo.appliedFriendCode == null)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(context.tr('বন্ধুর রেফারেল কোড আছে?', 'Have a Friend\'s Referral Code?'), style: AppTextStyles.headingSmall),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _friendCodeCtrl,
                            decoration: InputDecoration(
                              hintText: context.tr('যেমন: TL-8492A', 'e.g. TL-8492A'),
                              isDense: true,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        OutlinedButton(
                          onPressed: () async {
                            try {
                              await refRepo.applyFriendReferralCode(
                                ownCode: myCode,
                                enteredCode: _friendCodeCtrl.text,
                              );
                              _friendCodeCtrl.clear();
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(context.trRead(
                                      'রেফারেল কোড সফলভাবে যুক্ত হয়েছে!',
                                      'Referral code applied successfully!',
                                    )),
                                    backgroundColor: AppColors.success,
                                  ),
                                );
                              }
                            } catch (e) {
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text(ErrorMapper.mapToMessage(e))),
                                );
                              }
                            }
                          },
                          child: Text(context.tr('প্রয়োগ করুন', 'Apply')),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
