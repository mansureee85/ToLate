import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import '../../../../app/constants/app_constants.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../shared/controllers/finance_provider.dart';
import '../../../../shared/enums/transaction_type.dart';
import '../../../../shared/enums/transport_mode.dart';
import '../../../../shared/models/transaction_model.dart';
import '../../../../shared/models/transport_route_model.dart';
import '../../../../shared/widgets/balance_impact_preview_box.dart';
import '../../../../shared/utils/custom_dropdown_helper.dart';
import '../../../../shared/widgets/transport_location_field.dart';
import '../../../ai/smart_entry/widgets/voice_transport_review_card.dart';
import '../widgets/saved_routes_chip_list.dart';

class AddTransportScreen extends StatefulWidget {
  final double? initialFare;
  final DateTime? initialDate;
  final String? initialFrom;
  final String? initialTo;
  final String? initialMode;
  final String? initialPaidBy;
  final String? initialNote;

  const AddTransportScreen({
    super.key,
    this.initialFare,
    this.initialDate,
    this.initialFrom,
    this.initialTo,
    this.initialMode,
    this.initialPaidBy,
    this.initialNote,
  });

  @override
  State<AddTransportScreen> createState() => _AddTransportScreenState();
}

class _AddTransportScreenState extends State<AddTransportScreen> {
  final _fromController = TextEditingController();
  final _toController = TextEditingController();
  final _fareController = TextEditingController();
  final _noteController = TextEditingController();
  final _customModeController = TextEditingController();
  final _customPurposeController = TextEditingController();

  DateTime _selectedDate = DateTime.now();
  TransportMode _selectedMode = TransportMode.van;
  String? _customModeLabel;
  String _selectedForWhom = 'Office';
  String _selectedPurpose = 'Office';
  String _selectedPaidBy = AppConstants.accountMansurPocket;
  bool _isReimbursable = true;
  bool _saveAsFavorite = false;

  @override
  void initState() {
    super.initState();
    if (widget.initialFare != null && widget.initialFare! > 0) {
      _fareController.text = widget.initialFare! % 1 == 0
          ? widget.initialFare!.toInt().toString()
          : widget.initialFare!.toStringAsFixed(2);
    }
    if (widget.initialDate != null) _selectedDate = widget.initialDate!;
    if (widget.initialFrom != null) _fromController.text = widget.initialFrom!;
    if (widget.initialTo != null) _toController.text = widget.initialTo!;
    if (widget.initialMode != null) {
      _selectedMode = TransportMode.values.firstWhere(
        (m) => m.name == widget.initialMode,
        orElse: () => TransportMode.other,
      );
    }
    if (AppConstants.isSarminLockedBuild) {
      _selectedPaidBy = AppConstants.accountSarminMoney;
      _selectedPurpose = 'Personal';
      _selectedForWhom = AppConstants.userSarmin;
      _isReimbursable = false;
    } else if (widget.initialPaidBy != null && widget.initialPaidBy!.isNotEmpty) {
      _selectedPaidBy = widget.initialPaidBy!;
    }
    if (widget.initialNote != null) _noteController.text = widget.initialNote!;
  }

  @override
  void dispose() {
    _fromController.dispose();
    _toController.dispose();
    _fareController.dispose();
    _noteController.dispose();
    _customModeController.dispose();
    _customPurposeController.dispose();
    super.dispose();
  }

  void _applySavedRoute(TransportRouteModel route) {
    setState(() {
      _fromController.text = route.fromLocation;
      _toController.text = route.toLocation;
      _selectedMode = route.transportMode;
      _fareController.text = route.typicalFare.toStringAsFixed(0);
      _selectedPurpose = route.purpose;
      _isReimbursable = route.purpose == 'Office';
      if (route.purpose == 'Office') _selectedForWhom = 'Office';
    });
  }

  Future<void> _saveTransport() async {
    final fare = double.tryParse(_fareController.text.trim()) ?? 0;
    if (fare <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('সঠিক ভাড়া (৳) লিখুন।')),
      );
      return;
    }

    final finance = context.read<FinanceProvider>();
    final from = _fromController.text.trim();
    final to = _toController.text.trim();
    final typedCustomMode = _customModeController.text.trim();
    final effectiveCustomMode = (_selectedMode == TransportMode.other)
        ? (typedCustomMode.isNotEmpty ? typedCustomMode : (_customModeLabel ?? '').trim())
        : '';
    final modeDisplay = effectiveCustomMode.isNotEmpty ? effectiveCustomMode : _selectedMode.displayName;
    final routeDesc = (from.isNotEmpty && to.isNotEmpty)
        ? '$from → $to ($modeDisplay)'
        : '$modeDisplay Fare';

    final resolvedPurpose = (_selectedPurpose == 'Other' && _customPurposeController.text.trim().isNotEmpty)
        ? _customPurposeController.text.trim()
        : _selectedPurpose;

    await finance.addTransaction(TransactionModel(
      id: const Uuid().v4(),
      type: _selectedPaidBy.toLowerCase().contains('card')
          ? TransactionType.creditCardPurchase
          : TransactionType.expense,
      date: _selectedDate,
      amount: fare,
      paidBy: _selectedPaidBy,
      enteredBy: finance.settings.activeUser,
      forWhom: _selectedForWhom,
      category: 'Transport',
      subcategory: resolvedPurpose,
      item: routeDesc,
      note: _noteController.text.trim().isNotEmpty ? _noteController.text.trim() : null,
      isReimbursable: resolvedPurpose == 'Office' && _isReimbursable,
    ));

    if (_selectedPurpose == 'Other' && resolvedPurpose != 'Other') {
      await CustomDropdownHelper.save(finance, 'tr_purpose:', resolvedPurpose);
    }

    await TransportLocationHelper.remember(
      finance,
      from: from,
      to: to,
      customMode: effectiveCustomMode.isNotEmpty ? effectiveCustomMode : null,
    );

    if (_saveAsFavorite && from.isNotEmpty && to.isNotEmpty) {
      await finance.addTransportRoute(TransportRouteModel(
        id: const Uuid().v4(),
        fromLocation: from,
        toLocation: to,
        transportMode: _selectedMode,
        typicalFare: fare,
        purpose: _selectedPurpose,
        isFavorite: true,
      ));
    }

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('✅ ট্রান্সপোর্ট খরচ সেভ হয়েছে!'), backgroundColor: Colors.teal),
      );
      Navigator.pop(context, true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final finance = context.watch<FinanceProvider>();
    final isSarmin = AppConstants.isSarminLockedBuild ||
        finance.settings.activeUser.toLowerCase().contains('sarmin') ||
        finance.settings.activeUser.toLowerCase().contains('sharmin');

    final accountOptions = isSarmin
        ? <String>[AppConstants.accountSarminMoney]
        : <String>{
            ...finance.accounts.map((a) => a.name),
            ...finance.creditCards.map((c) => c.name),
            AppConstants.accountMansurPocket,
            AppConstants.accountPubaliBank,
            AppConstants.cardBrac,
            AppConstants.cardMeghna,
            AppConstants.accountBkash,
            AppConstants.accountNagad,
            AppConstants.accountRocket,
          }.toList();

    final memberOptions = isSarmin
        ? <String>['Family', 'Samia Rahman', 'Saria Rahman', 'Mayaz Rahman', AppConstants.userMansur, AppConstants.userSarmin]
        : <String>{
            'Office',
            'Family',
            ...finance.familyMembers.map((m) => m.name),
            AppConstants.userMansur,
            AppConstants.userSarmin,
          }.toList();

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FA),
      appBar: AppBar(title: const Text('ট্রান্সপোর্ট খরচ (Transport)')),
      body: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          if (finance.transportRoutes.isNotEmpty) ...[
            SavedRoutesChipList(routes: finance.transportRoutes, onRouteSelected: _applySavedRoute),
            const SizedBox(height: 10),
          ],
          VoiceTransportReviewCard(
            fareController: _fareController,
            fromController: _fromController,
            toController: _toController,
            noteController: _noteController,
            customModeController: _customModeController,
            customPurposeController: _customPurposeController,
            selectedDate: _selectedDate,
            onDateChanged: (d) => setState(() => _selectedDate = d),
            mode: _selectedMode,
            customModeLabel: _customModeLabel,
            purpose: _selectedPurpose,
            forWhom: _selectedForWhom,
            memberOptions: memberOptions,
            paidBy: _selectedPaidBy,
            accountOptions: accountOptions,
            saveAsFavorite: _saveAsFavorite,
            isReimbursable: _isReimbursable,
            onModeChanged: (m) => setState(() => _selectedMode = m),
            onCustomModeSelected: (label) => setState(() {
              _customModeLabel = label;
              if (label != null && label.isNotEmpty) _customModeController.clear();
            }),
            onPurposeChanged: (val) => setState(() {
              _selectedPurpose = val;
              _isReimbursable = (val == 'Office');
              if (val == 'Office') {
                _selectedForWhom = 'Office';
              } else if (val == 'Family') {
                _selectedForWhom = 'Family';
              } else if (_selectedForWhom == 'Office') {
                _selectedForWhom = finance.settings.activeUser;
              }
            }),
            onForWhomChanged: (val) => setState(() => _selectedForWhom = val),
            onPaidByChanged: (val) => setState(() => _selectedPaidBy = val),
            onFavoriteChanged: (val) => setState(() => _saveAsFavorite = val),
            onReimbursableChanged: (val) => setState(() => _isReimbursable = val),
          ),
          const SizedBox(height: 8),
          ValueListenableBuilder<TextEditingValue>(
            valueListenable: _fareController,
            builder: (_, val, _) => BalanceImpactPreviewBox(
              finance: finance,
              sourceName: _selectedPaidBy,
              amount: double.tryParse(val.text.trim()) ?? 0,
            ),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _saveTransport,
            icon: const Icon(Icons.check_circle_outline),
            label: const Text('ট্রান্সপোর্ট খরচ সেভ করুন', style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.bold)),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.primary,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}
