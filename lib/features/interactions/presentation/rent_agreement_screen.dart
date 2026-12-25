import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../app/app_colors.dart';
import '../../../app/app_text_styles.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/services/contact_picker_helper.dart';
import '../../../core/widgets/app_labeled_field.dart';

/// 1-Click Bangladesh House Rent Agreement Generator
/// based on Premises Rent Control Act, 1991 (বাড়ি ভাড়া নিয়ন্ত্রণ আইন, ১৯৯১).
class RentAgreementScreen extends StatefulWidget {
  const RentAgreementScreen({super.key});

  /// Generates a clean, ready-to-print/copy Bangla or English Rent Agreement.
  static String generateAgreementText({
    required bool isEnglish,
    required String landlordName,
    required String landlordPhone,
    required String tenantName,
    required String tenantPhone,
    required String tenantNid,
    required String propertyAddress,
    required String flatUnit,
    required String monthlyRent,
    required String advanceDeposit,
    required int noticeMonths,
    required String startDate,
    required String utilitiesNote,
  }) {
    final lName = landlordName.trim().isEmpty ? '________________' : landlordName.trim();
    final lPhone = landlordPhone.trim().isEmpty ? '________________' : landlordPhone.trim();
    final tName = tenantName.trim().isEmpty ? '________________' : tenantName.trim();
    final tPhone = tenantPhone.trim().isEmpty ? '________________' : tenantPhone.trim();
    final tNid = tenantNid.trim().isEmpty ? '________________' : tenantNid.trim();
    final addr = propertyAddress.trim().isEmpty ? '________________' : propertyAddress.trim();
    final unit = flatUnit.trim().isEmpty ? '________________' : flatUnit.trim();
    final rent = monthlyRent.trim().isEmpty ? '________' : monthlyRent.trim();
    final adv = advanceDeposit.trim().isEmpty ? '০' : advanceDeposit.trim();
    final util = utilitiesNote.trim().isEmpty
        ? (isEnglish ? 'Paid separately by tenant' : 'বিদ্যুৎ, গ্যাস ও পানি বিল ভাড়াটিয়া বহন করবেন')
        : utilitiesNote.trim();

    if (isEnglish) {
      return '''HOUSE RENT AGREEMENT (BANGLADESH)
(Under the Premises Rent Control Act, 1991)

Date of Commencement: $startDate

1. LANDLORD (First Party): $lName
   Phone: $lPhone

2. TENANT (Second Party): $tName
   Phone: $tPhone | NID No: $tNid

3. RENTED PREMISES:
   Address: $addr
   Flat / Unit / Room: $unit

4. MONTHLY RENT & ADVANCE DEPOSIT:
   • Monthly Rent: BDT $rent (payable by the 10th of each English calendar month)
   • Advance / Security Deposit: BDT $adv (refundable upon vacating after adjusting dues/damages)
   • Utility Bills: $util

5. TERMS & CONDITIONS:
   a) Either party must give at least $noticeMonths month(s) prior written notice before terminating tenancy.
   b) The tenant shall not sublet the premises without written permission from the landlord.
   c) The tenant shall keep the premises clean and maintain peaceful residential conduct.
   d) The landlord shall provide a monthly rent receipt upon receiving rent.

Landlord Signature: ___________________    Tenant Signature: ___________________
Witness 1: ___________________________    Witness 2: ___________________________

Generated via ToLate Bangladesh App''';
    }

    return '''বাড়ি ভাড়া চুক্তিপত্র (বাংলাদেশ)
(বাড়ি ভাড়া নিয়ন্ত্রণ আইন, ১৯৯১ অনুযায়ী)

কার্যকর তারিখ: $startDate

১. প্রথম পক্ষ (বাড়ির মালিক): $lName
   মোবাইল নম্বর: $lPhone

২. দ্বিতীয় পক্ষ (ভাড়াটিয়া): $tName
   মোবাইল নম্বর: $tPhone | জাতীয় পরিচয়পত্র (NID): $tNid

৩. ভাড়াকৃত বাসার বিবরণ:
   ঠিকানা: $addr
   ফ্ল্যাট / তলা / রুম নম্বর: $unit

৪. মাসিক ভাড়া ও অগ্রিম জামানত:
   • মাসিক ভাড়া: ৳ $rent টাকা (প্রতি ইংরেজি মাসের ১০ তারিখের মধ্যে পরিশোধযোগ্য)
   • অগ্রিম / জামানত: ৳ $adv টাকা (বাসা ছাড়ার সময় বকেয়া/ক্ষতিপূরণ সমন্বয় করে ফেরতযোগ্য)
   • ইউটিলিটি বিল: $util

৫. সাধারণ শর্তাবলী:
   ক) বাসা ছাড়তে বা খালি করতে হলে উভয় পক্ষকে কমপক্ষে $noticeMonths মাস পূর্বে লিখিত নোটিশ দিতে হবে।
   খ) মালিকের লিখিত অনুমতি ছাড়া বাসা সাবলেট বা অন্য কাউকে ভাড়া দেওয়া যাবে না।
   গ) ভাড়াটিয়া বাসার পরিষ্কার-পরিচ্ছন্নতা ও শান্তিপূর্ণ পরিবেশ বজায় রাখবেন।
   ঘ) বাড়ির মালিক প্রতি মাসে ভাড়া গ্রহণের পর ভাড়ার রসিদ প্রদান করবেন।

প্রথম পক্ষের স্বাক্ষর (মালিক): ___________________
দ্বিতীয় পক্ষের স্বাক্ষর (ভাড়াটিয়া): ___________________
সাক্ষী ১: ___________________    সাক্ষী ২: ___________________

ToLate Bangladesh অ্যাপের মাধ্যমে তৈরি''';
  }

  @override
  State<RentAgreementScreen> createState() => _RentAgreementScreenState();
}

class _RentAgreementScreenState extends State<RentAgreementScreen> {
  final _landlordNameCtrl = TextEditingController();
  final _landlordPhoneCtrl = TextEditingController();
  final _tenantNameCtrl = TextEditingController();
  final _tenantPhoneCtrl = TextEditingController();
  final _tenantNidCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _unitCtrl = TextEditingController();
  final _rentCtrl = TextEditingController();
  final _advanceCtrl = TextEditingController();
  final _utilitiesCtrl = TextEditingController();
  int _noticeMonths = 2;

  @override
  void dispose() {
    _landlordNameCtrl.dispose();
    _landlordPhoneCtrl.dispose();
    _tenantNameCtrl.dispose();
    _tenantPhoneCtrl.dispose();
    _tenantNidCtrl.dispose();
    _addressCtrl.dispose();
    _unitCtrl.dispose();
    _rentCtrl.dispose();
    _advanceCtrl.dispose();
    _utilitiesCtrl.dispose();
    super.dispose();
  }

  Future<void> _exportPdf(String agreementText, {required bool isEnglish}) async {
    try {
      pw.Font? bengaliFont;
      if (!isEnglish) {
        try {
          bengaliFont = await PdfGoogleFonts.notoSansBengaliRegular();
        } catch (_) {}
      }
      final doc = pw.Document();
      doc.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(32),
          build: (_) => [
            pw.Text(
              agreementText,
              style: pw.TextStyle(
                font: bengaliFont,
                fontSize: 11.5,
                lineSpacing: 4,
              ),
            ),
          ],
        ),
      );
      await Printing.layoutPdf(
        name: 'ToLate_Rent_Agreement.pdf',
        onLayout: (_) async => doc.save(),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(context.trRead(
              'PDF তৈরি করতে সমস্যা হয়েছে: $e',
              'Could not generate PDF: $e',
            )),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEn = context.isEnglish;
    final now = DateTime.now();
    final startDate = '${now.day}/${now.month}/${now.year}';

    final agreementText = RentAgreementScreen.generateAgreementText(
      isEnglish: isEn,
      landlordName: _landlordNameCtrl.text,
      landlordPhone: _landlordPhoneCtrl.text,
      tenantName: _tenantNameCtrl.text,
      tenantPhone: _tenantPhoneCtrl.text,
      tenantNid: _tenantNidCtrl.text,
      propertyAddress: _addressCtrl.text,
      flatUnit: _unitCtrl.text,
      monthlyRent: _rentCtrl.text,
      advanceDeposit: _advanceCtrl.text,
      noticeMonths: _noticeMonths,
      startDate: startDate,
      utilitiesNote: _utilitiesCtrl.text,
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('ভাড়া চুক্তিপত্র টেমপ্লেট', 'Rent Agreement Generator')),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.primaryLight.withValues(alpha: 0.45),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                const Icon(Icons.gavel_rounded, color: AppColors.primary, size: 22),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    context.tr(
                      'বাড়ি ভাড়া নিয়ন্ত্রণ আইন, ১৯৯১ অনুযায়ী তাৎক্ষণিক চুক্তিপত্র তৈরি করুন ও কপি/শেয়ার করুন।',
                      'Generate an instant Bangladesh Rent Agreement (Premises Rent Control Act, 1991) ready to copy or print.',
                    ),
                    style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          AppLabeledField(
            label: context.tr('বাড়ির মালিকের নাম', 'Landlord Name'),
            child: TextField(
              controller: _landlordNameCtrl,
              onChanged: (_) => setState(() {}),
              decoration: AppLabeledField.decoration(hint: context.tr('যেমন: মো. করিম উদ্দিন', 'e.g. Md. Karim Uddin')),
            ),
          ),
          const SizedBox(height: 10),
          AppLabeledField(
            label: context.tr('মালিকের মোবাইল নম্বর', 'Landlord Phone'),
            child: TextField(
              controller: _landlordPhoneCtrl,
              keyboardType: TextInputType.phone,
              onChanged: (_) => setState(() {}),
              decoration: AppLabeledField.decoration(
                hint: '017XXXXXXXX',
                suffixIcon: ContactPickerHelper.buildPickerButton(
                  context: context,
                  phoneController: _landlordPhoneCtrl,
                  nameController: _landlordNameCtrl,
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          AppLabeledField(
            label: context.tr('ভাড়াটিয়ার নাম', 'Tenant Name'),
            child: TextField(
              controller: _tenantNameCtrl,
              onChanged: (_) => setState(() {}),
              decoration: AppLabeledField.decoration(hint: context.tr('যেমন: তানভীর আহমেদ', 'e.g. Tanvir Ahmed')),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: AppLabeledField(
                  label: context.tr('ভাড়াটিয়ার ফোন', 'Tenant Phone'),
                  child: TextField(
                    controller: _tenantPhoneCtrl,
                    keyboardType: TextInputType.phone,
                    onChanged: (_) => setState(() {}),
                    decoration: AppLabeledField.decoration(
                      hint: '018XXXXXXXX',
                      suffixIcon: ContactPickerHelper.buildPickerButton(
                        context: context,
                        phoneController: _tenantPhoneCtrl,
                        nameController: _tenantNameCtrl,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: AppLabeledField(
                  label: context.tr('ভাড়াটিয়ার NID', 'Tenant NID'),
                  child: TextField(
                    controller: _tenantNidCtrl,
                    keyboardType: TextInputType.number,
                    onChanged: (_) => setState(() {}),
                    decoration: AppLabeledField.decoration(hint: '1995XXXXXX'),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          AppLabeledField(
            label: context.tr('বাসার ঠিকানা', 'Property Address'),
            child: TextField(
              controller: _addressCtrl,
              onChanged: (_) => setState(() {}),
              decoration: AppLabeledField.decoration(hint: context.tr('বাড়ি ১২, রোড ৪, মিরপুর ১০, ঢাকা', 'House 12, Road 4, Mirpur 10, Dhaka')),
            ),
          ),
          const SizedBox(height: 10),
          AppLabeledField(
            label: context.tr('ফ্ল্যাট / তলা / রুম নম্বর', 'Flat / Floor / Room'),
            child: TextField(
              controller: _unitCtrl,
              onChanged: (_) => setState(() {}),
              decoration: AppLabeledField.decoration(hint: context.tr('যেমন: ৩য় তলা, ফ্ল্যাট ৩-বি', 'e.g. 3rd Floor, Flat 3B')),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: AppLabeledField(
                  label: context.tr('মাসিক ভাড়া (৳)', 'Monthly Rent (৳)'),
                  child: TextField(
                    controller: _rentCtrl,
                    keyboardType: TextInputType.number,
                    onChanged: (_) => setState(() {}),
                    decoration: AppLabeledField.decoration(hint: '15000'),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: AppLabeledField(
                  label: context.tr('অগ্রিম / জামানত (৳)', 'Advance Deposit (৳)'),
                  child: TextField(
                    controller: _advanceCtrl,
                    keyboardType: TextInputType.number,
                    onChanged: (_) => setState(() {}),
                    decoration: AppLabeledField.decoration(hint: '30000'),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          AppLabeledField(
            label: context.tr('বাসা ছাড়ার নোটিশ সময়', 'Notice Period'),
            child: DropdownButtonFormField<int>(
              isExpanded: true,
              value: _noticeMonths,
              decoration: AppLabeledField.decoration(),
              items: [1, 2, 3]
                  .map((m) => DropdownMenuItem(
                        value: m,
                        child: Text(context.tr('$m মাস পূর্বে', '$m Month(s) Prior')),
                      ))
                  .toList(),
              onChanged: (v) => setState(() => _noticeMonths = v ?? 2),
            ),
          ),
          const SizedBox(height: 10),
          AppLabeledField(
            label: context.tr('ইউটিলিটি বিল শর্ত (ঐচ্ছিক)', 'Utility Bills Note (Optional)'),
            child: TextField(
              controller: _utilitiesCtrl,
              onChanged: (_) => setState(() {}),
              decoration: AppLabeledField.decoration(
                hint: context.tr('যেমন: বিদ্যুৎ, গ্যাস ও সার্ভিস চার্জ আলাদা', 'e.g. Electricity, gas & service charge separate'),
              ),
            ),
          ),
          const SizedBox(height: 18),

          Text(context.tr('চুক্তিপত্র প্রিভিউ', 'Agreement Preview'), style: AppTextStyles.headingSmall),
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.surfaceVariant,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border),
            ),
            child: SelectableText(
              agreementText,
              style: const TextStyle(fontSize: 12.5, height: 1.55),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  icon: const Icon(Icons.copy_rounded, size: 18),
                  label: Text(context.tr('কপি করুন', 'Copy Text')),
                  onPressed: () async {
                    await Clipboard.setData(ClipboardData(text: agreementText));
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(context.trRead(
                            'ভাড়া চুক্তিপত্র কপি হয়েছে! এখন প্রিন্ট বা শেয়ার করতে পারবেন।',
                            'Rent agreement copied! Ready to print or share.',
                          )),
                          backgroundColor: AppColors.success,
                        ),
                      );
                    }
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF25D366),
                    foregroundColor: Colors.white,
                  ),
                  icon: const Icon(Icons.chat_rounded, size: 18),
                  label: Text(context.tr('WhatsApp শেয়ার', 'WhatsApp')),
                  onPressed: () => launchUrl(
                    Uri.https('wa.me', '/', {'text': agreementText}),
                    mode: LaunchMode.externalApplication,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              icon: const Icon(Icons.picture_as_pdf_rounded, size: 19, color: AppColors.primary),
              label: Text(context.tr('PDF প্রিন্ট / ডাউনলোড করুন', 'Print / Export PDF')),
              onPressed: () => _exportPdf(agreementText, isEnglish: isEn),
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}
