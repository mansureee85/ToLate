import 'dart:io';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:record/record.dart';
import 'package:uuid/uuid.dart';
import '../../../../app/constants/app_constants.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/brand_colors.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/services/dynamic_ai_rules_service.dart';
import '../../../../core/services/gemini_ai_service.dart';
import '../../../../core/services/voice_feedback_service.dart';
import '../../../../core/services/voice_learning_service.dart';
import '../../../../shared/controllers/finance_provider.dart';
import '../../../../shared/enums/loan_recording_mode.dart';
import '../../../../shared/enums/transaction_type.dart';
import '../../../../shared/enums/transport_mode.dart';
import '../../../../shared/models/loan_model.dart';
import '../../../../shared/models/office_meal_model.dart';
import '../../../../shared/models/receivable_model.dart';
import '../../../../shared/models/transaction_model.dart';
import '../../../../shared/models/transport_route_model.dart';
import '../../../../shared/utils/custom_dropdown_helper.dart';
import '../../../../shared/utils/item_name_normalizer.dart';
import '../../../../shared/widgets/balance_impact_preview_box.dart';
import '../../../bike/presentation/screens/bike_tracker_screen.dart';
import '../../../reports/presentation/screens/electricity_report_screen.dart';
import '../../../loans/presentation/widgets/loan_remaining_preview_box.dart';
import '../../../../shared/widgets/event_name_field.dart';
import '../../../../shared/widgets/transport_location_field.dart';
import '../../voice/voice_ai_parser.dart';
import '../../voice/voice_command_router.dart';
import '../../../charity/domain/charity_calculator.dart';
import '../../../events/domain/event_expense_calculator.dart';
import '../../voice/voice_bank_loan_parser.dart';
import '../../voice/voice_card_benefit_parser.dart';
import '../../voice/voice_farming_parser.dart';
import '../../voice/voice_loan_date_parser.dart';
import '../../voice/voice_loan_parser.dart';
import '../../voice/voice_loan_reason_extractor.dart';
import '../../voice/voice_office_meal_parser.dart';
import '../../voice/voice_office_refund_parser.dart';
import '../../voice/voice_parsed_result.dart';
import '../../voice/voice_split_parser.dart';
import '../../voice/voice_transfer_parser.dart';
import '../../voice/voice_transport_parser.dart';
import '../../voice/voice_quantity_parser.dart';
import '../../voice/voice_school_fee_parser.dart';
import '../../../office/constants/office_colleagues.dart';
import '../../../office/domain/office_farming_calculator.dart';
import '../widgets/office_colleagues_selector.dart';
import '../widgets/office_reimbursable_question_box.dart';
import '../widgets/voice_farming_card.dart';
import '../widgets/voice_fuel_review_card.dart';
import '../widgets/voice_loan_review_card.dart';
import '../widgets/voice_office_meal_card.dart';
import '../widgets/voice_school_fee_card.dart';
import '../widgets/voice_shopping_list_card.dart';
import '../widgets/voice_split_review_card.dart';
import '../widgets/voice_transfer_review_card.dart';
import '../widgets/voice_transport_review_card.dart';

part 'voice_entry_audio_parse.dart';
part 'voice_entry_text_parse.dart';
part 'voice_entry_save.dart';
part 'voice_entry_build.dart';
class VoiceEntrySheet extends StatefulWidget {
  final bool manualMode;
  const VoiceEntrySheet({super.key, this.manualMode = false});

  @override
  State<VoiceEntrySheet> createState() => _VoiceEntrySheetState();
}

class _VoiceEntrySheetState extends State<VoiceEntrySheet> with SingleTickerProviderStateMixin {
  final _inputController = TextEditingController();
  final _amountController = TextEditingController();
  final _cardPurchaseController = TextEditingController();
  final _partialPaidController = TextEditingController();
  final _lenderController = TextEditingController();
  final _installmentController = TextEditingController();
  final _totalInstController = TextEditingController();
  final _paidInstController = TextEditingController();
  final _fromController = TextEditingController();
  final _toController = TextEditingController();
  final _qtyController = TextEditingController();
  final _noteController = TextEditingController();
  final _eventController = TextEditingController();
  String _parsedUnit = 'kg';

  late final AudioRecorder _audioRecorder;
  bool _isRecording = false;
  bool _isProcessingAudio = false;
  String _statusMessage = '';

  late AnimationController _animController;
  late Animation<double> _pulseAnimation;

  // Parsed / Editable form state
  bool _isParsed = false;
  bool _isStandaloneEventCreation = false;
  bool _didSave = false;
  bool _didLogFailure = false;
  Map<String, dynamic>? _initialAiSnapshot;
  VoiceParsedResult? _lastParsedResult;
  DateTime _selectedDate = DateTime.now();
  DateTime _partialPaymentDate = DateTime.now();
  String _parsedForWhom = AppConstants.userSarmin;
  String _parsedCategory = 'Grocery';
  String _parsedPaidBy = AppConstants.accountMansurPocket;
  bool _isOffice = false;
  bool _isReimbursable = false;
  bool _isFuel = false;
  String _fuelPurpose = 'Personal';
  bool _isTransfer = false;
  String _transferToAccount = AppConstants.accountMansurPocket;
  bool _isTransport = false;
  TransportMode _transportMode = TransportMode.auto;
  String? _customTransportModeLabel;
  final TextEditingController _customTransportModeController = TextEditingController();
  final TextEditingController _customTransportPurposeController = TextEditingController();
  final TextEditingController _customCategoryController = TextEditingController();
  String _transportPurpose = 'Personal';
  bool _saveRouteAsFavorite = false;
  List<VoiceSplitItem> _splitItems = [];
  List<String> _selectedColleagues = [];
  VoiceSchoolFeeDraft? _schoolFeeDraft;
  VoiceOfficeMealDraft? _officeMealDraft;
  VoiceFarmingDraft? _farmingDraft;
  String? _matchedReimbursementId;
  TransactionType _transactionType = TransactionType.expense;

  @override
  void initState() {
    super.initState();
    _audioRecorder = AudioRecorder();
    if (widget.manualMode) {
      _isParsed = true;
      _parsedForWhom = 'Family';
      _parsedCategory = 'Grocery';
      _parsedPaidBy = AppConstants.isSarminLockedBuild
          ? AppConstants.accountSarminMoney
          : AppConstants.accountMansurPocket;
    } else {
      DynamicAiRulesService.instance.refresh();
      VoiceLearningService.instance.refresh();
    }

    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.18).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeInOut),
    );
  }

  Map<String, dynamic> _buildParsedSnapshot() => {
    'type': _transactionType.name,
    'amount': _amountController.text.trim(),
    'category': _parsedCategory,
    'forWhom': _parsedForWhom,
    'paidBy': _parsedPaidBy,
    'isOffice': _isOffice,
    'isReimbursable': _isReimbursable,
    'isTransport': _isTransport,
    'from': _fromController.text.trim(),
    'to': _toController.text.trim(),
    'isTransfer': _isTransfer,
    'transferTo': _transferToAccount,
    'splitCount': _splitItems.length,
    'eventName': _eventController.text.trim(),
    'note': _noteController.text.trim(),
  };

  void _applyLearnedMemoryIfMatched(String rawText, String item) {
    if (!_isStandaloneEventCreation &&
        !_isTransfer &&
        _transactionType == TransactionType.expense) {
      final learned = VoiceLearningService.instance.findBestMatch(rawText, item);
      if (learned != null) {
        if (learned.category.isNotEmpty) _parsedCategory = learned.category;
        if (learned.forWhom.isNotEmpty) _parsedForWhom = learned.forWhom;
        if (learned.paidBy.isNotEmpty && !AppConstants.isSarminLockedBuild) {
          _parsedPaidBy = learned.paidBy;
        }
        _isOffice = learned.isOffice;
        _isReimbursable = learned.isReimbursable;
        if (learned.eventName.isNotEmpty && _eventController.text.trim().isEmpty) {
          _eventController.text = learned.eventName;
        }
      }
    }
    _initialAiSnapshot = _buildParsedSnapshot();
  }

  Future<void> _reportWrongParse(BuildContext context) async {
    final transcript = _inputController.text.trim();
    if (transcript.isEmpty) return;
    final noteCtrl = TextEditingController();
    final submitted = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('ভুল ভয়েস রিপোর্ট করুন', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('কথা: "$transcript"', style: const TextStyle(fontSize: 12, color: Colors.black87)),
            const SizedBox(height: 10),
            TextField(
              controller: noteCtrl,
              decoration: const InputDecoration(
                labelText: 'কী হওয়ার কথা ছিল? (ঐচ্ছিক)',
                hintText: 'যেমন: ক্যাটাগরি Food বা Family হবে',
                border: OutlineInputBorder(),
                isDense: true,
              ),
              maxLines: 2,
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('বাতিল')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('পাঠান')),
        ],
      ),
    );
    if (submitted != true) return;
    _didLogFailure = true;
    final ok = await VoiceFeedbackService.instance.logFailure(
      transcript: transcript,
      parsedSnapshot: _buildParsedSnapshot(),
      reason: 'user_reported',
      userNote: noteCtrl.text,
    );
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(ok ? 'রিপোর্ট ফায়ারবেসে পাঠানো হয়েছে—পরবর্তীতে ঠিক করা হবে!' : 'অফলাইনে আছেন—ইন্টারনেট চালু করে চেষ্টা করুন।'),
          backgroundColor: ok ? Colors.teal : Colors.orange,
        ),
      );
    }
  }

  @override
  void dispose() {
    if (!widget.manualMode && !_didSave && !_didLogFailure && _isParsed && _inputController.text.trim().isNotEmpty) {
      VoiceFeedbackService.instance.logFailure(
        transcript: _inputController.text.trim(),
        parsedSnapshot: _buildParsedSnapshot(),
        reason: 'abandoned_unsaved',
      );
    }
    _animController.dispose();
    _audioRecorder.dispose();
    _inputController.dispose();
    _amountController.dispose();
    _cardPurchaseController.dispose();
    _partialPaidController.dispose();
    _lenderController.dispose();
    _installmentController.dispose();
    _totalInstController.dispose();
    _paidInstController.dispose();
    _fromController.dispose();
    _toController.dispose();
    _qtyController.dispose();
    _noteController.dispose();
    _eventController.dispose();
    super.dispose();
  }

  static bool _isOpeningBalancePhrase(String rawText, {String? category}) {
    final lower = rawText.toLowerCase();
    const keywords = [
      'আগে থেকেই', 'আগেই থেকেই', 'আগে থেকে', 'আগে জমা ছিল', 'জমা ছিল',
      'আগের ব্যালেন্স', 'আগের জের', 'ওপেনিং ব্যালেন্স', 'opening balance', 'previous balance',
      'বর্তমান ব্যালেন্স', 'ব্যালেন্স আছে',
    ];
    if (keywords.any(lower.contains)) return true;

    const actionWords = [
      'ফেরত', 'পেয়েছি', 'পেয়েছি', 'পেলাম', 'কিনেছি', 'কিনলাম', 'খরচ',
      'দিয়েছি', 'দিয়েছি', 'দিলাম', 'ভাড়া', 'ভাড়া', 'বেতন', 'স্যালারি',
    ];
    if (actionWords.any(lower.contains)) return false;

    if ((category ?? '').trim().toLowerCase() == 'balance') return true;

    return RegExp(
      r'(পকেটে|ব্যাংকে|অ্যাকাউন্টে|একাউন্টে|বিকাশে|নগদে|রকেটে|কাছে|হাতে).{0,24}(?:আছে|রয়েছে|রয়েছে|জমা আছে)',
    ).hasMatch(lower);
  }

  static String? _detectAccountName(String rawText) {
    final lower = rawText.toLowerCase();
    if (lower.contains('বিকাশ') || lower.contains('bkash')) return AppConstants.accountBkash;
    if (lower.contains('রকেট') || lower.contains('rocket')) return AppConstants.accountRocket;
    if (lower.contains('নগদে') || lower.contains('নগদ অ্যাকাউন্ট') || lower.contains('নগদ ওয়ালেট') || lower.contains('nagad')) {
      return AppConstants.accountNagad;
    }
    if (lower.contains('পূবালী') || lower.contains('পুবালি') || lower.contains('pubali')) {
      return AppConstants.accountPubaliBank;
    }
    if (lower.contains('সারমিন') || lower.contains('শারমিন') || lower.contains('sarmin')) {
      return AppConstants.accountSarminMoney;
    }
    if (lower.contains('পকেট') || lower.contains('pocket') || lower.contains('নগদ') || lower.contains('cash')) {
      return AppConstants.accountMansurPocket;
    }
    return null;
  }

  /// If voice input is a Bike Fuel/Mobil entry or Electricity Recharge, redirect seamlessly to the unified premium sheet!
  void _tryRedirectToPremiumTrackerSheet(String rawText) {
    if (!mounted) return;
    final l = rawText.toLowerCase();
    final amt = double.tryParse(_amountController.text.trim());
    final ltr = double.tryParse(_qtyController.text.trim());
    final isRegularExpense = _transactionType == TransactionType.expense ||
        _transactionType == TransactionType.creditCardPurchase;

    if (_isFuel && !_isTransfer && _splitItems.isEmpty) {
      final isOil = l.contains('মোবিল') || l.contains('mobil') || l.contains('engine oil');
      final fuelType = (l.contains('অকটেন') || l.contains('octane'))
          ? 'octane'
          : ((l.contains('ডিজেল') || l.contains('diesel')) ? 'diesel' : 'petrol');
      final nav = Navigator.of(context);
      final rootCtx = nav.context;
      _didLogFailure = true; // prevent false abandoned log
      nav.pop();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (rootCtx.mounted) {
          BikeTrackerScreen.showEntrySheet(
            rootCtx,
            isOil: isOil,
            initialAmount: amt,
            initialLiters: ltr,
            initialFuelType: fuelType,
            initialPaidBy: _parsedPaidBy,
            initialDate: _selectedDate,
            initialNote: rawText,
          );
        }
      });
      return;
    }

    if (isRegularExpense &&
        !_isTransfer &&
        _splitItems.isEmpty &&
        ItemNameNormalizer.isElectricityText(rawText)) {
      final nav = Navigator.of(context);
      final rootCtx = nav.context;
      _didLogFailure = true;
      nav.pop();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (rootCtx.mounted) {
          ElectricityReportScreen.showAddRechargeSheet(
            rootCtx,
            initialAmount: amt,
            initialPaidBy: _parsedPaidBy,
            initialDate: _selectedDate,
            initialVoiceText: rawText,
          );
        }
      });
    }
  }

  /// Start or Stop Recording using direct hardware mic
  void _update(VoidCallback fn) => setState(fn);

  @override
  Widget build(BuildContext context) => _buildVoiceSheet(context);
}
