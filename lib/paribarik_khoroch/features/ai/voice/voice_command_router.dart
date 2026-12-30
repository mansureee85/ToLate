import 'package:flutter/material.dart';
import '../../../app/constants/app_constants.dart';
import '../../../app/routes/app_routes.dart';
import '../../../shared/controllers/finance_provider.dart';
import '../../balance/presentation/screens/account_ledger_screen.dart';
import '../../credit_card/presentation/screens/card_statement_screen.dart';
import '../../loans/presentation/screens/receivables_screen.dart';
import '../../loans/presentation/screens/total_loan_details_screen.dart';
import '../../office/presentation/screens/office_farming_screen.dart';
import '../../office/presentation/screens/office_home_screen.dart';
import '../../office/presentation/screens/office_meal_screen.dart';
import '../../office/presentation/screens/office_transport_screen.dart';
import '../../reports/services/monthly_pdf_report_service.dart';
import '../../smart_location/models/location_zone_model.dart';
import '../../smart_location/presentation/screens/smart_location_screen.dart';
import '../../smart_location/presentation/widgets/add_location_task_sheet.dart';
import '../../smart_location/services/smart_location_service.dart';
import '../../smart_location/services/voice_reminder_parser.dart';

class VoiceCommandRouter {
  static const _queryHints = [
    'দেখাও', 'দেখান', 'দেখব', 'দেখবো', 'দেখতে চাই', 'খোলো', 'ওপেন',
    'কত আছে', 'কত টাকা আছে', 'কত বাকি', 'কত হলো', 'হিসাব বলো', 'হিসাব দেখাও',
    'show', 'open', 'report', 'রিপোর্ট',
  ];

  static const _entryActionVerbs = [
    'কিনেছি', 'কিনলাম', 'খরচ করেছি', 'খরচ করলাম', 'দিয়েছি', 'দিয়েছি', 'দিলাম',
    'পেয়েছি', 'পেয়েছি', 'পেলাম', 'নিয়েছি', 'নিয়েছি', 'নিলাম', 'পে করেছি', 'পে করলাম',
    'শোধ করেছি', 'শোধ করলাম', 'পরিশোধ', 'তুলেছি', 'পাঠিয়েছি', 'পাঠালাম', 'ট্রান্সফার',
  ];

  static bool isQueryCommand(String rawText) {
    final l = rawText.trim().toLowerCase();
    if (l.isEmpty) return false;
    if (_entryActionVerbs.any(l.contains)) return false;
    return _queryHints.any(l.contains);
  }

  static DateTime? extractRequestedMonth(String rawText) {
    final normalized = _normalizeBnDigits(rawText.toLowerCase());
    final now = DateTime.now();

    if (normalized.contains('গত মাস') || normalized.contains('আগের মাস') || normalized.contains('last month')) {
      return DateTime(now.year, now.month - 1, 1);
    }

    const monthMap = <String, int>{
      'জানুয়ারি': 1, 'জানুয়ারি': 1, 'january': 1, 'jan': 1,
      'ফেব্রুয়ারি': 2, 'ফেব্রুয়ারি': 2, 'february': 2, 'feb': 2,
      'মার্চ': 3, 'march': 3, 'mar': 3,
      'এপ্রিল': 4, 'april': 4, 'apr': 4,
      'মে': 5, 'may': 5,
      'জুন': 6, 'june': 6, 'jun': 6,
      'জুলাই': 7, 'july': 7, 'jul': 7,
      'আগস্ট': 8, 'august': 8, 'aug': 8,
      'সেপ্টেম্বর': 9, 'september': 9, 'sep': 9,
      'অক্টোবর': 10, 'october': 10, 'oct': 10,
      'নভেম্বর': 11, 'november': 11, 'nov': 11,
      'ডিসেম্বর': 12, 'december': 12, 'dec': 12,
    };

    int? month;
    for (final entry in monthMap.entries) {
      if (normalized.contains(entry.key)) {
        month = entry.value;
        break;
      }
    }
    if (month == null) return null;

    final yearMatch = RegExp(r'\b(20\d{2})\b').firstMatch(normalized);
    final year = yearMatch != null ? (int.tryParse(yearMatch.group(1)!) ?? now.year) : now.year;
    return DateTime(year, month, 1);
  }

  /// Handles pure voice navigation/report queries & location reminders. Returns true if handled.
  static bool tryHandle(BuildContext context, FinanceProvider finance, String rawText) {
    final l = rawText.trim().toLowerCase();
    // 0. Smart Location Reminders & Mosque Auto-Silent via Voice
    if (SmartLocationService.isVoiceReminderPhrase(rawText)) {
      final nav = Navigator.of(context);
      final rootCtx = nav.context;
      final messenger = ScaffoldMessenger.of(rootCtx);
      final openOnly = l.contains('দেখাও') || l.contains('খোলো') || l.contains('ওপেন') || l.contains('মসজিদ সাইলেন্ট');
      nav.pop();
      if (openOnly) {
        nav.push(MaterialPageRoute(builder: (_) => const SmartLocationScreen()));
      } else {
        SmartLocationService.instance.init().then((_) {
          final parsed = VoiceReminderParser.parse(rawText);
          final zones = SmartLocationService.instance.zones;
          final targetZone = zones.firstWhere(
            (z) => z.type == parsed.zoneType,
            orElse: () => zones.first,
          );
          final prefill = LocationTaskModel(
            id: 'voice_draft',
            zoneId: targetZone.id,
            title: parsed.title,
            quantity: parsed.quantity,
            priority: parsed.priority,
            customIntervalMinutes: parsed.customIntervalMinutes,
            repeatType: parsed.repeatType,
            repeatDayOfMonth: parsed.repeatDayOfMonth,
            scheduledDateIso: parsed.scheduledDateIso,
            scheduledTime: parsed.scheduledTime,
            scheduledTimes: parsed.scheduledTimes,
            timeWindowStart: parsed.timeWindowStart,
            timeWindowEnd: parsed.timeWindowEnd,
            createdAtIso: DateTime.now().toIso8601String(),
          );
          if (!rootCtx.mounted) return;
          AddLocationTaskSheet.show(
            rootCtx,
            zone: targetZone,
            zoneColor: switch (targetZone.type) {
              ZoneType.quick => const Color(0xFFD84315),
              ZoneType.office => const Color(0xFF00695C),
              _ => const Color(0xFF1565C0),
            },
            voicePrefill: prefill,
            onSave: ({
              required String zoneId,
              required String title,
              required int qty,
              required TaskPriority priority,
              int? customIntervalMinutes,
              required TaskRepeatType repeatType,
              int? repeatDayOfMonth,
              String? scheduledDateIso,
              String? scheduledTime,
              List<String> scheduledTimes = const [],
              String? timeWindowStart,
              String? timeWindowEnd,
            }) async {
              await SmartLocationService.instance.addTask(
                zoneId: zoneId,
                title: title,
                quantity: qty,
                priority: priority,
                customIntervalMinutes: customIntervalMinutes,
                repeatType: repeatType,
                repeatDayOfMonth: repeatDayOfMonth,
                scheduledDateIso: scheduledDateIso,
                scheduledTime: scheduledTime,
                scheduledTimes: scheduledTimes,
                timeWindowStart: timeWindowStart,
                timeWindowEnd: timeWindowEnd,
              );
              final zName = SmartLocationService.instance.zones
                  .where((z) => z.id == zoneId)
                  .firstOrNull
                  ?.name ?? targetZone.name;
              messenger.showSnackBar(
                SnackBar(
                  backgroundColor: const Color(0xFF00897B),
                  content: Text('রিমাইন্ডার সেভ হয়েছে ($zName): $title'),
                  action: SnackBarAction(
                    label: 'দেখুন',
                    textColor: Colors.white,
                    onPressed: () => nav.push(MaterialPageRoute(builder: (_) => const SmartLocationScreen())),
                  ),
                ),
              );
            },
          );
        });
      }
      return true;
    }
    if (!isQueryCommand(rawText)) return false;
    final isSarmin = AppConstants.isSarminLockedBuild ||
        finance.settings.activeUser.toLowerCase().contains('sarmin') ||
        finance.settings.activeUser.toLowerCase().contains('sharmin');

    final reqMonth = extractRequestedMonth(rawText);
    if (reqMonth != null) {
      finance.setSelectedDate(reqMonth);
    }

    // 1. Monthly PDF Report
    if (l.contains('রিপোর্ট') || l.contains('report') || l.contains('পিডিএফ') || l.contains('pdf')) {
      final nav = Navigator.of(context);
      nav.pop();
      MonthlyPdfReportService.openPreview(nav.context, finance);
      return true;
    }

    // 2. Credit Card Statement / Cards
    if (!isSarmin && (l.contains('কার্ড') || l.contains('card'))) {
      final nav = Navigator.of(context);
      nav.pop();
      if (l.contains('ব্র্যাক') || l.contains('ব্রাক') || l.contains('brac')) {
        final brac = finance.creditCards.where((c) => c.name.toLowerCase().contains('brac')).firstOrNull;
        if (brac != null) {
          nav.push(MaterialPageRoute(builder: (_) => CardStatementScreen(cardId: brac.id)));
          return true;
        }
      }
      if (l.contains('মেঘনা') || l.contains('meghna')) {
        final meghna = finance.creditCards.where((c) => c.name.toLowerCase().contains('meghna')).firstOrNull;
        if (meghna != null) {
          nav.push(MaterialPageRoute(builder: (_) => CardStatementScreen(cardId: meghna.id)));
          return true;
        }
      }
      nav.pushNamed(AppRoutes.creditCards);
      return true;
    }

    // 3. Office screens
    if (!isSarmin && (l.contains('অফিস') || l.contains('office') || l.contains('কৃষি') || l.contains('বাগান'))) {
      final nav = Navigator.of(context);
      nav.pop();
      if (l.contains('মিল') || l.contains('meal')) {
        nav.push(MaterialPageRoute(builder: (_) => const OfficeMealScreen()));
      } else if (l.contains('কৃষি') || l.contains('বাগান') || l.contains('আলু')) {
        nav.push(MaterialPageRoute(builder: (_) => const OfficeFarmingScreen()));
      } else if (l.contains('ট্রান্সপোর্ট') || l.contains('যাতায়াত') || l.contains('যাতায়াত')) {
        nav.push(MaterialPageRoute(builder: (_) => const OfficeTransportScreen()));
      } else if (l.contains('পাবো') || l.contains('পাব') || l.contains('রিমবার্স') || l.contains('বাকি')) {
        nav.pushNamed(AppRoutes.officeExpense);
      } else {
        nav.push(MaterialPageRoute(builder: (_) => const OfficeHomeScreen()));
      }
      return true;
    }

    // 4. Loans & Receivables
    if (!isSarmin && (l.contains('লোন') || l.contains('ধার') || l.contains('দেনা') || l.contains('loan') || l.contains('পাওনা'))) {
      final nav = Navigator.of(context);
      nav.pop();
      if (l.contains('পাওনা') || l.contains('কত পাবো') || l.contains('কত পাব')) {
        nav.push(MaterialPageRoute(builder: (_) => const ReceivablesScreen()));
      } else {
        nav.push(MaterialPageRoute(builder: (_) => const TotalLoanDetailsScreen()));
      }
      return true;
    }

    // 5. Account Balance / Specific Ledger
    if (l.contains('ব্যালেন্স') || l.contains('balance') || l.contains('কত আছে') || l.contains('কত টাকা আছে')) {
      final nav = Navigator.of(context);
      nav.pop();
      String? targetKey;
      if (l.contains('পূবালী') || l.contains('পুবালি') || l.contains('pubali')) targetKey = 'pubali';
      if (l.contains('পকেট') || l.contains('pocket')) targetKey = 'pocket';
      if (l.contains('শারমিন') || l.contains('সারমিন') || l.contains('sarmin')) targetKey = 'sarmin';
      if (l.contains('বিকাশ') || l.contains('bkash')) targetKey = 'bkash';
      if (l.contains('নগদ') || l.contains('nagad')) targetKey = 'nagad';
      if (l.contains('রকেট') || l.contains('rocket')) targetKey = 'rocket';

      if (targetKey != null) {
        final acc = finance.accounts.where((a) => a.name.toLowerCase().contains(targetKey!)).firstOrNull;
        if (acc != null) {
          nav.push(MaterialPageRoute(builder: (_) => AccountLedgerScreen(accountId: acc.id)));
          return true;
        }
      }
      nav.pushNamed(AppRoutes.balance);
      return true;
    }

    // 6. General Expense / Search
    if (l.contains('খরচ') || l.contains('বাজার') || l.contains('হিসাব') || l.contains('expense')) {
      final nav = Navigator.of(context);
      nav.pop();
      nav.pushNamed(AppRoutes.search);
      return true;
    }

    return false;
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
