import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../app/app_colors.dart';
import '../../../app/app_text_styles.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/services/ai_config_service.dart';
import '../../../core/services/contact_picker_helper.dart';
import '../../../core/widgets/app_empty_state.dart';
import '../../../core/widgets/app_labeled_field.dart';
import '../../../core/widgets/voice_input_sheet.dart';
import '../../../data/repositories/mess_meal_repository.dart';

/// Complete Daily Mess / Hostel Meal Management Screen for Students & Boarders.
class MessMealManagerScreen extends StatelessWidget {
  final bool embedded;

  const MessMealManagerScreen({super.key, this.embedded = false});

  void _openAddBoarderDialog(BuildContext context) {
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final fixedCtrl = TextEditingController(text: '0');

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(ctx.tr('নতুন মেস বর্ডার যুক্ত করুন', 'Add Mess Boarder')),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppLabeledField(
                label: ctx.tr('বর্ডারের নাম', 'Boarder Name'),
                child: TextField(
                  controller: nameCtrl,
                  decoration: AppLabeledField.decoration(hint: ctx.tr('যেমন: তানভীর', 'e.g. Tanvir')),
                ),
              ),
              const SizedBox(height: 10),
              AppLabeledField(
                label: ctx.tr('মোবাইল নম্বর (ঐচ্ছিক)', 'Phone (Optional)'),
                child: TextField(
                  controller: phoneCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: AppLabeledField.decoration(
                    hint: '017XXXXXXXX',
                    suffixIcon: ContactPickerHelper.buildPickerButton(
                      context: ctx,
                      phoneController: phoneCtrl,
                      nameController: nameCtrl,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              AppLabeledField(
                label: ctx.tr('মাসিক ফিক্সড খরচ (সিট/বুয়া/WiFi)', 'Fixed Monthly Cost (Rent/Bua/WiFi)'),
                child: TextField(
                  controller: fixedCtrl,
                  keyboardType: TextInputType.number,
                  decoration: AppLabeledField.decoration(hint: 'যেমন: 3500'),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(ctx.tr('বাতিল', 'Cancel'))),
          ElevatedButton(
            onPressed: () async {
              if (nameCtrl.text.trim().isEmpty) return;
              await context.read<MessMealRepository>().addBoarder(
                    name: nameCtrl.text,
                    phone: phoneCtrl.text,
                    fixedMonthlyCost: double.tryParse(fixedCtrl.text.trim()) ?? 0,
                  );
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: Text(ctx.tr('যুক্ত করুন', 'Add')),
          ),
        ],
      ),
    );
  }

  void _openAddBazarDialog(BuildContext context) {
    final buyerCtrl = TextEditingController();
    final amountCtrl = TextEditingController();
    final itemsCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(ctx.tr('বাজার খরচ যুক্ত করুন', 'Add Bazar Expense')),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppLabeledField(
                label: ctx.tr('বাজারকারীর নাম', 'Buyer Name'),
                child: TextField(
                  controller: buyerCtrl,
                  decoration: AppLabeledField.decoration(hint: ctx.tr('যেমন: রহিম', 'e.g. Rahim')),
                ),
              ),
              const SizedBox(height: 10),
              AppLabeledField(
                label: ctx.tr('টাকার পরিমাণ (৳)', 'Amount (BDT)'),
                child: TextField(
                  controller: amountCtrl,
                  keyboardType: TextInputType.number,
                  decoration: AppLabeledField.decoration(hint: '850'),
                ),
              ),
              const SizedBox(height: 10),
              AppLabeledField(
                label: ctx.tr('বাজারের বিবরণ', 'Items Note'),
                child: TextField(
                  controller: itemsCtrl,
                  maxLines: 2,
                  decoration: AppLabeledField.decoration(
                    hint: ctx.tr('যেমন: চাল, ডাল, মুরগি ও সবজি', 'e.g. Rice, lentils, chicken & veggies'),
                  ).copyWith(
                    suffixIcon: ctx.read<AiConfigService>().isVoiceEnabled
                        ? IconButton(
                            icon: const Icon(Icons.mic_rounded, color: AppColors.accent, size: 19),
                            onPressed: () async {
                              final spoken = await VoiceInputSheet.dictateText(
                                ctx,
                                title: ctx.trRead('বাজারের তালিকা বলুন', 'Speak Bazar Items'),
                                exampleHint: ctx.trRead('কী কী বাজার করা হয়েছে বলুন', 'Say items bought'),
                                fieldHint: 'Mess grocery bazar list',
                                samplePhrases: const [
                                  'চাল ৫ কেজি, মুরগি ২ কেজি, আলু ও পেঁয়াজ',
                                  'ডিম ২ ডজন, ডাল ও তেল',
                                ],
                              );
                              if (spoken != null && spoken.isNotEmpty) {
                                itemsCtrl.text = spoken;
                              }
                            },
                          )
                        : null,
                  ),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(ctx.tr('বাতিল', 'Cancel'))),
          ElevatedButton(
            onPressed: () async {
              final amt = double.tryParse(amountCtrl.text.trim()) ?? 0;
              if (amt <= 0) return;
              await context.read<MessMealRepository>().addBazar(
                    buyerName: buyerCtrl.text.trim().isEmpty ? 'ম্যানেজার' : buyerCtrl.text,
                    amount: amt,
                    itemsNote: itemsCtrl.text.trim().isEmpty ? 'দৈনিক বাজার' : itemsCtrl.text,
                  );
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: Text(ctx.tr('সংরক্ষণ', 'Save')),
          ),
        ],
      ),
    );
  }

  void _openAddDepositDialog(BuildContext context, MessBoarder boarder) {
    final amountCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(ctx.tr('${boarder.name} — টাকা জমা', '${boarder.name} — Deposit')),
        content: AppLabeledField(
          label: ctx.tr('জমার পরিমাণ (৳)', 'Deposit Amount (BDT)'),
          child: TextField(
            controller: amountCtrl,
            keyboardType: TextInputType.number,
            decoration: AppLabeledField.decoration(hint: '3000'),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(ctx.tr('বাতিল', 'Cancel'))),
          ElevatedButton(
            onPressed: () async {
              final amt = double.tryParse(amountCtrl.text.trim()) ?? 0;
              if (amt <= 0) return;
              await context.read<MessMealRepository>().addDeposit(
                    boarderId: boarder.id,
                    amount: amt,
                  );
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: Text(ctx.tr('জমা দিন', 'Add Deposit')),
          ),
        ],
      ),
    );
  }

  void _confirmResetMonth(BuildContext context, MessMealRepository repo) {
    final now = DateTime.now();
    final monthCtrl = TextEditingController(text: '${now.month}/${now.year}');
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(ctx.tr('নতুন মাস শুরু করবেন?', 'Start New Month?')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              ctx.tr(
                'বর্ডারদের তালিকা ঠিক থাকবে, তবে চলতি মাসের সব মিল, বাজার ও জমা রিসেট হয়ে ০ হবে।',
                'Boarders will be kept, while all meals, bazar & deposits for the current month will be reset to 0.',
              ),
              style: AppTextStyles.bodySmall,
            ),
            const SizedBox(height: 12),
            AppLabeledField(
              label: ctx.tr('নতুন মাসের নাম', 'New Month Label'),
              child: TextField(
                controller: monthCtrl,
                decoration: AppLabeledField.decoration(hint: '${now.month}/${now.year}'),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(ctx.tr('বাতিল', 'Cancel')),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: Colors.white,
            ),
            onPressed: () async {
              await repo.resetMonth(newMonthLabel: monthCtrl.text);
              if (ctx.mounted) {
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(context.trRead(
                      'নতুন মাসের হিসাব শুরু হয়েছে!',
                      'New month cycle started!',
                    )),
                    backgroundColor: AppColors.success,
                  ),
                );
              }
            },
            child: Text(ctx.tr('রিসেট করুন', 'Reset Month')),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isEn = context.isEnglish;
    final repo = context.watch<MessMealRepository>();

    final subTabBar = TabBar(
      labelColor: AppColors.primary,
      indicatorColor: AppColors.primary,
      tabs: [
        Tab(text: context.tr('সারাংশ ও মিল', 'Summary & Meals')),
        Tab(text: context.tr('বাজার (${repo.bazars.length})', 'Bazar (${repo.bazars.length})')),
        Tab(text: context.tr('বর্ডার (${repo.boarders.length})', 'Boarders (${repo.boarders.length})')),
      ],
    );

    final bodyView = TabBarView(
          children: [
            // TAB 1: Auto Meal Rate Summary + 1-Tap Daily Meal Entry
            ListView(
              padding: const EdgeInsets.all(14),
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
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
                      Text(
                        '${repo.messName} • ${repo.monthLabel}',
                        style: const TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        context.tr(
                          'বর্তমান মিল রেট: ৳${repo.mealRate.toStringAsFixed(2)}',
                          'Current Meal Rate: ৳${repo.mealRate.toStringAsFixed(2)}',
                        ),
                        style: const TextStyle(color: Colors.amberAccent, fontSize: 20, fontWeight: FontWeight.w900),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 14,
                        runSpacing: 6,
                        children: [
                          _statPill(context.tr('মোট মিল', 'Meals'), repo.totalMeals.toStringAsFixed(1)),
                          _statPill(context.tr('মোট বাজার', 'Bazar'), '৳${repo.totalBazar.toStringAsFixed(0)}'),
                          _statPill(context.tr('মোট জমা', 'Deposit'), '৳${repo.totalDeposits.toStringAsFixed(0)}'),
                          _statPill(context.tr('হাতে আছে', 'Cash'), '৳${repo.messCashInHand.toStringAsFixed(0)}'),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        icon: const Icon(Icons.person_add_alt_1_rounded, size: 17),
                        label: Text(context.tr('বর্ডার যুক্ত', 'Add Boarder')),
                        onPressed: () => _openAddBoarderDialog(context),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        icon: const Icon(Icons.shopping_basket_outlined, size: 17),
                        label: Text(context.tr('বাজার এন্ট্রি', 'Add Bazar')),
                        onPressed: () => _openAddBazarDialog(context),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                if (repo.boarders.isEmpty)
                  AppEmptyState(
                    icon: Icons.restaurant_menu_rounded,
                    title: context.tr('মেস বর্ডার যুক্ত করুন', 'Add Mess Boarders'),
                    message: context.tr(
                      'প্রথমে মেসের সব সদস্যের নাম যুক্ত করুন—তারপর ১-ট্যাপে প্রতিদিনের মিল ও বাজারের হিসাব রাখুন।',
                      'Add all mess boarders first, then log daily meals & bazar with 1 tap.',
                    ),
                  )
                else
                  ...repo.boarderSummaries.map((s) {
                    final isRefund = s.netBalance >= 0;
                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    s.boarder.name,
                                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5),
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: isRefund ? AppColors.primaryLight : Colors.red.shade50,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    isRefund
                                        ? context.tr('পাবে ৳${s.netBalance.toStringAsFixed(0)}', 'Refund ৳${s.netBalance.toStringAsFixed(0)}')
                                        : context.tr('দেবে ৳${(-s.netBalance).toStringAsFixed(0)}', 'Due ৳${(-s.netBalance).toStringAsFixed(0)}'),
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w800,
                                      color: isRefund ? AppColors.primary : Colors.red.shade700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              context.tr(
                                'মিল: ${s.totalMeals.toStringAsFixed(1)} • মিল খরচ: ৳${s.mealCost.toStringAsFixed(0)} • জমা: ৳${s.totalDeposit.toStringAsFixed(0)}',
                                'Meals: ${s.totalMeals.toStringAsFixed(1)} • Food: ৳${s.mealCost.toStringAsFixed(0)} • Paid: ৳${s.totalDeposit.toStringAsFixed(0)}',
                              ),
                              style: AppTextStyles.bodySmall,
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: [
                                if (s.totalMeals > 0) ...[
                                  ActionChip(
                                    visualDensity: VisualDensity.compact,
                                    backgroundColor: Colors.red.shade50,
                                    label: Text('-0.5', style: TextStyle(color: Colors.red.shade700)),
                                    onPressed: () => repo.addMealEntry(boarderId: s.boarder.id, mealCount: -0.5),
                                  ),
                                  ActionChip(
                                    visualDensity: VisualDensity.compact,
                                    backgroundColor: Colors.red.shade50,
                                    label: Text('-1', style: TextStyle(color: Colors.red.shade700)),
                                    onPressed: () => repo.addMealEntry(boarderId: s.boarder.id, mealCount: -1.0),
                                  ),
                                ],
                                ActionChip(
                                  visualDensity: VisualDensity.compact,
                                  label: const Text('+0.5'),
                                  onPressed: () => repo.addMealEntry(boarderId: s.boarder.id, mealCount: 0.5),
                                ),
                                ActionChip(
                                  visualDensity: VisualDensity.compact,
                                  backgroundColor: AppColors.primaryLight,
                                  label: Text(context.tr('+১ মিল', '+1 Meal'), style: const TextStyle(fontWeight: FontWeight.bold)),
                                  onPressed: () => repo.addMealEntry(boarderId: s.boarder.id, mealCount: 1.0),
                                ),
                                ActionChip(
                                  visualDensity: VisualDensity.compact,
                                  label: Text(context.tr('+২ মিল', '+2 Meals')),
                                  onPressed: () => repo.addMealEntry(boarderId: s.boarder.id, mealCount: 2.0),
                                ),
                                ActionChip(
                                  visualDensity: VisualDensity.compact,
                                  avatar: const Icon(Icons.payments_outlined, size: 14),
                                  label: Text(context.tr('জমা', 'Deposit')),
                                  onPressed: () => _openAddDepositDialog(context, s.boarder),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
              ],
            ),

            // TAB 2: Bazar History
            ListView(
              padding: const EdgeInsets.all(14),
              children: [
                ElevatedButton.icon(
                  icon: const Icon(Icons.add_shopping_cart_rounded, size: 18),
                  label: Text(context.tr('নতুন বাজার খরচ যুক্ত করুন', 'Add New Bazar Entry')),
                  onPressed: () => _openAddBazarDialog(context),
                ),
                const SizedBox(height: 12),
                if (repo.bazars.isEmpty)
                  AppEmptyState(
                    icon: Icons.shopping_basket_outlined,
                    title: context.tr('এখনো কোনো বাজার এন্ট্রি নেই', 'No Bazar Entries Yet'),
                    message: context.tr('প্রতিদিনের বাজারের হিসাব এখানে রাখুন।', 'Log daily grocery bazar expenses here.'),
                  )
                else
                  ...repo.bazars.map((b) => Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          leading: const CircleAvatar(
                            backgroundColor: AppColors.primaryLight,
                            child: Icon(Icons.shopping_bag_outlined, color: AppColors.primary, size: 18),
                          ),
                          title: Text('${b.buyerName} — ৳${b.amount.toStringAsFixed(0)}',
                              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                          subtitle: Text('${b.itemsNote} • ${b.date.day}/${b.date.month}', style: AppTextStyles.bodySmall),
                          trailing: IconButton(
                            icon: const Icon(Icons.delete_outline_rounded, color: AppColors.error, size: 20),
                            tooltip: context.tr('মুছে ফেলুন', 'Delete'),
                            onPressed: () => repo.removeBazarEntry(b.id),
                          ),
                        ),
                      )),
              ],
            ),

            // TAB 3: Boarders & Next-Day Meal ON/OFF Toggle
            ListView(
              padding: const EdgeInsets.all(14),
              children: [
                ElevatedButton.icon(
                  icon: const Icon(Icons.person_add_alt_1_rounded, size: 18),
                  label: Text(context.tr('নতুন বর্ডার যুক্ত করুন', 'Add New Boarder')),
                  onPressed: () => _openAddBoarderDialog(context),
                ),
                const SizedBox(height: 12),
                ...repo.boarders.map((b) => Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        title: Text(b.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                        subtitle: Text(
                          context.tr(
                            'আগামীকালের মিল: ${b.nextDayMealOn ? "চালু (ON)" : "বন্ধ (OFF)"} • ফিক্সড: ৳${b.fixedMonthlyCost.toInt()}',
                            'Tomorrow\'s Meal: ${b.nextDayMealOn ? "ON" : "OFF"} • Fixed: ৳${b.fixedMonthlyCost.toInt()}',
                          ),
                          style: AppTextStyles.bodySmall,
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Switch(
                              activeThumbColor: AppColors.primary,
                              value: b.nextDayMealOn,
                              onChanged: (_) => repo.toggleNextDayMeal(b.id),
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete_outline_rounded, color: AppColors.error, size: 20),
                              tooltip: context.tr('বর্ডার মুছুন', 'Remove Boarder'),
                              onPressed: () async {
                                final ok = await showDialog<bool>(
                                  context: context,
                                  builder: (ctx) => AlertDialog(
                                    title: Text(ctx.tr('বর্ডার মুছে ফেলবেন?', 'Remove Boarder?')),
                                    content: Text(
                                      ctx.tr(
                                        '"${b.name}" এবং তার মিল/জমার হিসাব মুছে ফেলা হবে।',
                                        'Remove "${b.name}" and their meal/deposit records?',
                                      ),
                                    ),
                                    actions: [
                                      TextButton(
                                        onPressed: () => Navigator.pop(ctx, false),
                                        child: Text(ctx.tr('বাতিল', 'Cancel')),
                                      ),
                                      ElevatedButton(
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: AppColors.error,
                                          foregroundColor: Colors.white,
                                        ),
                                        onPressed: () => Navigator.pop(ctx, true),
                                        child: Text(ctx.tr('মুছে ফেলুন', 'Remove')),
                                      ),
                                    ],
                                  ),
                                );
                                if (ok == true) {
                                  await repo.removeBoarder(b.id);
                                }
                              },
                            ),
                          ],
                        ),
                      ),
                    )),
              ],
            ),
          ],
        );

    if (embedded) {
      return DefaultTabController(
        length: 3,
        child: Column(
          children: [
            Container(
              color: context.cardBg,
              child: Row(
                children: [
                  Expanded(child: subTabBar),
                  IconButton(
                    icon: const Icon(Icons.restart_alt_rounded, size: 20),
                    tooltip: context.tr('নতুন মাস শুরু / রিসেট', 'Start New Month'),
                    onPressed: () => _confirmResetMonth(context, repo),
                  ),
                  IconButton(
                    icon: const Icon(Icons.share_outlined, size: 20),
                    tooltip: context.tr('মেস হিসাব শেয়ার', 'Share Mess Sheet'),
                    onPressed: () {
                      final text = repo.generateWhatsAppReport(isEnglish: isEn);
                      Clipboard.setData(ClipboardData(text: text));
                      launchUrl(
                        Uri.https('wa.me', '/', {'text': text}),
                        mode: LaunchMode.externalApplication,
                      );
                    },
                  ),
                ],
              ),
            ),
            Expanded(child: bodyView),
          ],
        ),
      );
    }

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: Text(context.tr('মেস মিল ম্যানেজার', 'Mess Meal Manager')),
          actions: [
            IconButton(
              icon: const Icon(Icons.restart_alt_rounded),
              tooltip: context.tr('নতুন মাস শুরু / রিসেট', 'Start New Month'),
              onPressed: () => _confirmResetMonth(context, repo),
            ),
            IconButton(
              icon: const Icon(Icons.share_outlined),
              tooltip: context.tr('হিসাব শেয়ার করুন', 'Share Monthly Sheet'),
              onPressed: () {
                final text = repo.generateWhatsAppReport(isEnglish: isEn);
                Clipboard.setData(ClipboardData(text: text));
                launchUrl(
                  Uri.https('wa.me', '/', {'text': text}),
                  mode: LaunchMode.externalApplication,
                );
              },
            ),
          ],
          bottom: subTabBar,
        ),
        body: bodyView,
      ),
    );
  }

  Widget _statPill(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label, style: const TextStyle(color: Colors.white70, fontSize: 11)),
        Text(value, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 13.5)),
      ],
    );
  }
}
