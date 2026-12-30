import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import '../../../../app/constants/app_constants.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../shared/controllers/finance_provider.dart';
import '../../../../shared/enums/transaction_type.dart';
import '../../../../shared/models/transaction_model.dart';
import '../../../../shared/utils/item_name_normalizer.dart';
import '../../../expense/data/models/expense_model.dart';
import '../../../expense/presentation/screens/expense_edit_screen.dart';
import '../../services/electricity_meter_service.dart';

class ElectricityReportScreen extends StatefulWidget {
  const ElectricityReportScreen({super.key});

  /// Shared premium Electricity Recharge + Meter Photo sheet — called from BOTH manual button AND Voice Entry!
  static Future<void> showAddRechargeSheet(
    BuildContext context, {
    double? initialAmount,
    String? initialPaidBy,
    DateTime? initialDate,
    String? initialVoiceText,
  }) async {
    final meterService = ElectricityMeterService.instance;
    await meterService.init();
    if (!context.mounted) return;
    final picker = ImagePicker();
    final finance = context.read<FinanceProvider>();
    final accounts = <String>{
      ...finance.accounts.map((a) => a.name),
      ...finance.creditCards.map((c) => c.name),
      AppConstants.accountMansurPocket,
    }.toList();

    final amtCtrl = TextEditingController(
      text: (initialAmount != null && initialAmount > 0)
          ? (initialAmount % 1 == 0 ? initialAmount.toInt().toString() : initialAmount.toStringAsFixed(2))
          : '',
    );
    final kwhCtrl = TextEditingController();
    String paidBy = (initialPaidBy != null && accounts.contains(initialPaidBy))
        ? initialPaidBy
        : (accounts.contains(AppConstants.accountMansurPocket) ? AppConstants.accountMansurPocket : accounts.first);
    DateTime pickedDate = initialDate ?? DateTime.now();
    String? photoPath;
    bool reading = false;
    String? photoStatusMsg;
    bool photoStatusOk = false;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) {
          Future<void> pickPhoto(ImageSource src) async {
            final img = await picker.pickImage(source: src, imageQuality: 85);
            if (img == null) return;
            setS(() {
              photoPath = img.path;
              reading = true;
              photoStatusMsg = null;
              photoStatusOk = false;
            });
            final kwh = await ElectricityMeterService.readKwhFromImage(File(img.path));
            if (ctx.mounted) {
              setS(() {
                reading = false;
                if (kwh != null && kwh > 0) {
                  kwhCtrl.text = kwh.toStringAsFixed(2);
                  photoStatusOk = true;
                  photoStatusMsg = 'মিটার রিডিং শনাক্ত হয়েছে: ${kwh.toStringAsFixed(2)} kWh';
                } else {
                  photoStatusOk = false;
                  photoStatusMsg = 'এটি বিদ্যুৎ মিটারের ছবি নয় বা kWh স্পষ্ট নয় — পরিষ্কার ছবি তুলুন অথবা হাতে লিখুন।';
                }
              });
            }
          }

          return Container(
            decoration: const BoxDecoration(
              color: Color(0xFFF3F6FA),
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            padding: EdgeInsets.fromLTRB(16, 10, 16, MediaQuery.of(ctx).viewInsets.bottom + 18),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(child: Container(width: 44, height: 4.5, decoration: BoxDecoration(color: Colors.grey.shade400, borderRadius: BorderRadius.circular(4)))),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(colors: [Color(0xFF0F172A), Color(0xFF1E3A8A)]),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Row(
                      children: [
                        CircleAvatar(backgroundColor: Colors.white12, child: Icon(Icons.bolt_rounded, color: Color(0xFFFBBF24))),
                        SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('নতুন বিদ্যুৎ রিচার্জ (মিটার ছবি সহ)', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
                              Text('মিটারের ছবি দিলে AI অটো kWh রিডিং পড়ে নেবে', style: TextStyle(fontSize: 11.5, color: Color(0xFFE2E8F0))),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (initialVoiceText != null && initialVoiceText.trim().isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF7ED),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFFDBA74)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.mic_rounded, size: 18, color: Color(0xFFEA580C)),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'ভয়েস: "${initialVoiceText.trim()}"',
                              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: Color(0xFF9A3412)),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.blueGrey.shade100)),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: FilledButton.tonalIcon(
                                onPressed: reading ? null : () => pickPhoto(ImageSource.camera),
                                icon: const Icon(Icons.camera_alt_rounded, size: 17, color: Color(0xFF1E3A8A)),
                                label: const Text('ছবি তুলুন', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF1E3A8A))),
                                style: FilledButton.styleFrom(backgroundColor: const Color(0xFFDBEAFE), padding: const EdgeInsets.symmetric(vertical: 11)),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: FilledButton.tonalIcon(
                                onPressed: reading ? null : () => pickPhoto(ImageSource.gallery),
                                icon: const Icon(Icons.photo_library_outlined, size: 17, color: Color(0xFF1E3A8A)),
                                label: const Text('গ্যালারি', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF1E3A8A))),
                                style: FilledButton.styleFrom(backgroundColor: const Color(0xFFDBEAFE), padding: const EdgeInsets.symmetric(vertical: 11)),
                              ),
                            ),
                          ],
                        ),
                        if (photoPath != null && File(photoPath!).existsSync()) ...[
                          const SizedBox(height: 10),
                          Stack(
                            children: [
                              ClipRRect(borderRadius: BorderRadius.circular(12), child: Image.file(File(photoPath!), height: 110, width: double.infinity, fit: BoxFit.cover)),
                              Positioned(
                                top: 6,
                                right: 6,
                                child: InkWell(
                                  onTap: () => setS(() { photoPath = null; photoStatusMsg = null; photoStatusOk = false; }),
                                  child: Container(padding: const EdgeInsets.all(5), decoration: const BoxDecoration(color: Colors.black87, shape: BoxShape.circle), child: const Icon(Icons.close_rounded, color: Colors.white, size: 16)),
                                ),
                              ),
                            ],
                          ),
                        ],
                        if (reading) ...[
                          const SizedBox(height: 10),
                          const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)),
                              SizedBox(width: 8),
                              Text('Gemini AI মিটারের kWh পড়ছে...', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: Color(0xFF1E3A8A))),
                            ],
                          ),
                        ] else if (photoStatusMsg != null) ...[
                          const SizedBox(height: 10),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
                            decoration: BoxDecoration(
                              color: photoStatusOk ? const Color(0xFFDCFCE7) : const Color(0xFFFEE2E2),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: photoStatusOk ? const Color(0xFF16A34A) : const Color(0xFFDC2626)),
                            ),
                            child: Row(
                              children: [
                                Icon(photoStatusOk ? Icons.check_circle_rounded : Icons.warning_amber_rounded, size: 18, color: photoStatusOk ? const Color(0xFF15803D) : const Color(0xFFB91C1C)),
                                const SizedBox(width: 8),
                                Expanded(child: Text(photoStatusMsg!, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: photoStatusOk ? const Color(0xFF14532D) : const Color(0xFF991B1B)))),
                              ],
                            ),
                          ),
                        ],
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: amtCtrl,
                                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                                decoration: InputDecoration(labelText: 'রিচার্জ টাকা *', prefixText: '৳ ', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12))),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: TextField(
                                controller: kwhCtrl,
                                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                                decoration: InputDecoration(labelText: 'মিটার (kWh)', hintText: '2868.29', suffixText: 'kWh', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12))),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: () async {
                            final p = await showDatePicker(
                              context: ctx,
                              initialDate: pickedDate,
                              firstDate: DateTime(2020),
                              lastDate: DateTime.now().add(const Duration(days: 30)),
                            );
                            if (p != null) setS(() => pickedDate = p);
                          },
                          child: InputDecorator(
                            decoration: InputDecoration(
                              labelText: 'তারিখ (Date)',
                              prefixIcon: const Icon(Icons.calendar_today_rounded, size: 18, color: Color(0xFF0F172A)),
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            child: Text(
                              DateFormatter.formatShortDate(pickedDate),
                              maxLines: 1,
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        DropdownButtonFormField<String>(
                          value: paidBy,
                          isExpanded: true,
                          decoration: InputDecoration(
                            labelText: 'Paid By / পেমেন্ট মাধ্যম',
                            prefixIcon: const Icon(Icons.account_balance_wallet_outlined, size: 18, color: Color(0xFF0F172A)),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          items: accounts
                              .map((a) => DropdownMenuItem(
                                    value: a,
                                    child: Text(a, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
                                  ))
                              .toList(),
                          onChanged: (v) {
                            if (v != null) setS(() => paidBy = v);
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF0F172A),
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    icon: const Icon(Icons.check_circle_outline),
                    label: const Text('বিদ্যুৎ রিচার্জ সেভ করুন', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15.5)),
                    onPressed: () async {
                      final amt = double.tryParse(amtCtrl.text.trim()) ?? 0;
                      if (amt <= 0) {
                        setS(() {
                          photoStatusOk = false;
                          photoStatusMsg = 'সেভ করার আগে সঠিক রিচার্জ টাকা লিখুন।';
                        });
                        return;
                      }
                      final kwh = double.tryParse(kwhCtrl.text.trim()) ?? 0;
                      final txId = const Uuid().v4();
                      final isCard = paidBy.toLowerCase().contains('card');
                      await finance.addTransaction(TransactionModel(
                        id: txId,
                        type: isCard ? TransactionType.creditCardPurchase : TransactionType.expense,
                        date: pickedDate,
                        amount: amt,
                        paidBy: paidBy,
                        enteredBy: finance.settings.activeUser,
                        forWhom: 'Family',
                        category: 'Bills',
                        subcategory: 'Electricity',
                        item: ItemNameNormalizer.electricityItem,
                        note: kwh > 0 ? 'মিটার রিডিং: ${kwh.toStringAsFixed(2)} kWh' : 'প্রিপেইড বিদ্যুৎ রিচার্জ',
                      ));
                      if (kwh > 0) {
                        await meterService.setReading(txId, kwh, photoPath: photoPath);
                      }
                      if (ctx.mounted) Navigator.pop(ctx);
                    },
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  State<ElectricityReportScreen> createState() => _ElectricityReportScreenState();
}

class _ElectricityReportScreenState extends State<ElectricityReportScreen> {
  final _meterService = ElectricityMeterService.instance;
  final _picker = ImagePicker();
  late String _periodKey;

  @override
  void initState() {
    super.initState();
    _periodKey = 'year_${DateTime.now().year}';
    _meterService.addListener(_onMeterUpdate);
    _meterService.init();
  }

  void _onMeterUpdate() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _meterService.removeListener(_onMeterUpdate);
    super.dispose();
  }

  void _editTx(TransactionModel tx) {
    final finance = context.read<FinanceProvider>();
    final model = ExpenseModel(
      id: tx.id,
      date: tx.date,
      forWhom: tx.forWhom ?? 'Family',
      category: tx.category ?? 'Bills',
      subCategory: tx.subcategory,
      item: tx.item ?? ItemNameNormalizer.electricityItem,
      quantity: tx.quantity,
      unit: tx.unit,
      unitPrice: tx.unitPrice,
      amount: tx.amount,
      paidBy: tx.paidBy,
      note: tx.note,
      enteredBy: tx.enteredBy,
      isReimbursable: tx.isReimbursable,
      createdAt: tx.createdAt,
      updatedAt: tx.updatedAt,
    );
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => ExpenseEditScreen(expense: model)),
    ).then((_) => finance.init());
  }

  void _viewPhoto(String path) {
    if (!File(path).existsSync()) return;
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.black,
        child: InteractiveViewer(child: Image.file(File(path), fit: BoxFit.contain)),
      ),
    );
  }

  void _openAttachMeterSheet(TransactionModel tx) {
    final existing = _meterService.readingOf(tx.id);
    final kwhCtrl = TextEditingController(
      text: existing != null && existing.kwh > 0 ? existing.kwh.toStringAsFixed(2) : '',
    );
    String? photoPath = existing?.photoPath;
    bool reading = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) {
          Future<void> pickPhoto(ImageSource src) async {
            final img = await _picker.pickImage(source: src, imageQuality: 85);
            if (img == null) return;
            setS(() {
              photoPath = img.path;
              reading = true;
            });
            final kwh = await ElectricityMeterService.readKwhFromImage(File(img.path));
            if (ctx.mounted) {
              setS(() {
                reading = false;
                if (kwh != null && kwh > 0) kwhCtrl.text = kwh.toStringAsFixed(2);
              });
            }
          }

          return Container(
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
            ),
            padding: EdgeInsets.fromLTRB(18, 14, 18, MediaQuery.of(ctx).viewInsets.bottom + 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('বিদ্যুৎ মিটার রিডিং (kWh) যুক্ত করুন', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                Text('রিচার্জ: ৳${tx.amount.toStringAsFixed(0)} • ${DateFormatter.formatShortDate(tx.date)}', style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: reading ? null : () => pickPhoto(ImageSource.camera),
                        icon: const Icon(Icons.camera_alt_rounded, size: 17),
                        label: const Text('মিটার ছবি তুলুন', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5)),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: reading ? null : () => pickPhoto(ImageSource.gallery),
                        icon: const Icon(Icons.photo_library_outlined, size: 17),
                        label: const Text('গ্যালারি থেকে দিন', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5)),
                      ),
                    ),
                  ],
                ),
                if (reading) ...[
                  const SizedBox(height: 10),
                  const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)),
                      SizedBox(width: 8),
                      Text('Gemini AI মিটারের kWh পড়ছে...', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
                    ],
                  ),
                ],
                const SizedBox(height: 12),
                TextField(
                  controller: kwhCtrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'মিটার রিডিং (kWh)',
                    hintText: 'যেমন: 2868.29',
                    suffixText: 'kWh',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 14),
                FilledButton.icon(
                  style: FilledButton.styleFrom(backgroundColor: const Color(0xFF0F172A), padding: const EdgeInsets.symmetric(vertical: 13)),
                  icon: const Icon(Icons.check_circle_outline),
                  label: const Text('রিডিং সেভ করুন', style: TextStyle(fontWeight: FontWeight.bold)),
                  onPressed: () async {
                    final kwh = double.tryParse(kwhCtrl.text.trim()) ?? 0;
                    if (kwh <= 0) return;
                    await _meterService.setReading(tx.id, kwh, photoPath: photoPath);
                    if (ctx.mounted) Navigator.pop(ctx);
                  },
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  void _openAddRechargeSheet() {
    ElectricityReportScreen.showAddRechargeSheet(context);
  }

  @override
  Widget build(BuildContext context) {
    final finance = context.watch<FinanceProvider>();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    final allElectricity = finance
        .getAllTransactions()
        .where((t) =>
            (t.type == TransactionType.expense || t.type == TransactionType.creditCardPurchase) &&
            ItemNameNormalizer.isElectricity(t))
        .toList()
      ..sort((a, b) => a.date.compareTo(b.date));

    final availableYears = <int>{
      now.year,
      2027,
      ...allElectricity.map((t) => t.date.year),
    }.toList()
      ..sort((a, b) => b.compareTo(a));

    final filtered = allElectricity.where((t) {
      if (_periodKey == 'all') return true;
      if (_periodKey == 'today') {
        return t.date.year == today.year && t.date.month == today.month && t.date.day == today.day;
      }
      if (_periodKey == 'month') {
        return t.date.year == now.year && t.date.month == now.month;
      }
      if (_periodKey.startsWith('year_')) {
        final y = int.tryParse(_periodKey.substring(5)) ?? now.year;
        return t.date.year == y;
      }
      return true;
    }).toList();

    final totalSpent = filtered.fold(0.0, (s, t) => s + t.amount);

    final cycles = <_ElectricityCycle>[];
    for (int i = 0; i < filtered.length; i++) {
      final cur = filtered[i];
      final curDay = DateTime(cur.date.year, cur.date.month, cur.date.day);
      final curReading = _meterService.readingOf(cur.id);
      if (i + 1 < filtered.length) {
        final next = filtered[i + 1];
        final nextDay = DateTime(next.date.year, next.date.month, next.date.day);
        final nextReading = _meterService.readingOf(next.id);
        final days = nextDay.difference(curDay).inDays.clamp(1, 3650);
        final unitsUsed = (curReading != null && nextReading != null && nextReading.kwh > curReading.kwh)
            ? (nextReading.kwh - curReading.kwh)
            : null;
        cycles.add(_ElectricityCycle(
          tx: cur,
          endDate: nextDay,
          daysLasted: days,
          isOngoing: false,
          startReading: curReading,
          endKwh: nextReading?.kwh,
          unitsUsed: unitsUsed,
        ));
      } else {
        final daysSoFar = today.difference(curDay).inDays.clamp(0, 3650);
        cycles.add(_ElectricityCycle(
          tx: cur,
          endDate: null,
          daysLasted: daysSoFar,
          isOngoing: true,
          startReading: curReading,
        ));
      }
    }

    final completedCycles = cycles.where((c) => !c.isOngoing).toList();
    final completedSpent = completedCycles.fold(0.0, (s, c) => s + c.tx.amount);
    final completedDays = completedCycles.fold(0, (s, c) => s + c.daysLasted);
    final hasCompletedCycle = completedCycles.isNotEmpty && completedDays > 0;
    final dailyAvg = hasCompletedCycle ? completedSpent / completedDays : 0.0;
    final monthlyAvg = hasCompletedCycle ? dailyAvg * 30.0 : 0.0;

    final displayCycles = cycles.reversed.toList();

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FA),
      appBar: AppBar(
        title: const Text('বিদ্যুৎ বিল ও রিচার্জ রিপোর্ট', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        backgroundColor: const Color(0xFF0F172A),
        foregroundColor: Colors.white,
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: const Color(0xFF0F172A),
        foregroundColor: Colors.white,
        icon: const Icon(Icons.camera_alt_rounded, color: Color(0xFFFBBF24)),
        label: const Text('রিচার্জ + মিটার ছবি', style: TextStyle(fontWeight: FontWeight.bold)),
        onPressed: _openAddRechargeSheet,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 88),
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                ...availableYears.map((y) => _chip('year_$y', '$y সাল')),
                _chip('month', 'এই মাস'),
                _chip('today', 'আজ'),
                _chip('all', 'সব সময়'),
              ],
            ),
          ),
          const SizedBox(height: 12),

          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF0F172A), Color(0xFF1E3A8A)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(18),
              boxShadow: [BoxShadow(color: const Color(0xFF0F172A).withValues(alpha: 0.25), blurRadius: 10, offset: const Offset(0, 4))],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(7),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFBBF24).withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.bolt_rounded, color: Color(0xFFFBBF24), size: 22),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'মোট বিদ্যুৎ রিচার্জ (${filtered.length} বার)',
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14.5),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  '৳${totalSpent.toStringAsFixed(0)}',
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 30),
                ),
                const SizedBox(height: 12),
                if (hasCompletedCycle) ...[
                  Row(
                    children: [
                      Expanded(child: _metricBox('মাসিক গড় বিল', '৳${monthlyAvg.toStringAsFixed(0)} / মাস')),
                      const SizedBox(width: 10),
                      Expanded(child: _metricBox('দৈনিক গড় খরচ', '৳${dailyAvg.toStringAsFixed(1)} / দিন')),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.10), borderRadius: BorderRadius.circular(10)),
                    child: Text(
                      'সম্পন্ন সাইকেল: ${DateFormatter.formatShortDate(completedCycles.first.tx.date)} → ${DateFormatter.formatShortDate(completedCycles.last.endDate!)} (মোট $completedDays দিন) = ৳${completedSpent.toStringAsFixed(0)}',
                      style: const TextStyle(color: Color(0xFFFDE68A), fontSize: 11.5, fontWeight: FontWeight.w600),
                    ),
                  ),
                ] else
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                    decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.10), borderRadius: BorderRadius.circular(10)),
                    child: const Text(
                      'পরবর্তী রিচার্জে মিটারের ছবি দিলেই আগের রিচার্জে কতদিন ও কত ইউনিট (kWh) চলেছে এবং আসল মাসিক গড় অটো হিসাব হবে।',
                      style: TextStyle(color: Color(0xFFE2E8F0), fontSize: 12, height: 1.35),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          const Text(
            'রিচার্জ ও মিটার ইতিহাস (ট্যাপ করে এডিট করুন)',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF0F172A)),
          ),
          const SizedBox(height: 8),

          if (displayCycles.isEmpty)
            Container(
              padding: const EdgeInsets.all(28),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
              child: const Center(
                child: Text('নিচের "রিচার্জ + মিটার ছবি" বাটনে ট্যাপ করে প্রথম এন্ট্রি দিন।', textAlign: TextAlign.center, style: TextStyle(color: Colors.grey)),
              ),
            )
          else
            ...displayCycles.map((c) {
              final perDay = (!c.isOngoing && c.daysLasted > 0) ? c.tx.amount / c.daysLasted : 0.0;
              final units = c.unitsUsed;
              final ratePerUnit = (units != null && units > 0) ? c.tx.amount / units : null;
              final unitsPerDay = (units != null && c.daysLasted > 0) ? units / c.daysLasted : null;
              final hasPhoto = c.startReading?.photoPath != null && File(c.startReading!.photoPath!).existsSync();

              return Card(
                margin: const EdgeInsets.only(bottom: 10),
                elevation: 0,
                color: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: BorderSide(color: c.isOngoing ? const Color(0xFF1E3A8A).withValues(alpha: 0.35) : Colors.grey.shade200, width: c.isOngoing ? 1.3 : 1),
                ),
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => _editTx(c.tx),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(8),
                                    decoration: BoxDecoration(color: const Color(0xFFFEF3C7), borderRadius: BorderRadius.circular(10)),
                                    child: const Icon(Icons.bolt_rounded, color: Color(0xFFB45309), size: 20),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          '৳${c.tx.amount.toStringAsFixed(0)} রিচার্জ',
                                          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: Color(0xFF0F172A)),
                                        ),
                                        Text(
                                          c.isOngoing
                                              ? 'তারিখ: ${DateFormatter.formatShortDate(c.tx.date)}'
                                              : '${DateFormatter.formatShortDate(c.tx.date)} → ${DateFormatter.formatShortDate(c.endDate!)}',
                                          style: const TextStyle(fontSize: 12, color: Color(0xFF475569)),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (hasPhoto)
                              IconButton(
                                tooltip: 'মিটারের ছবি দেখুন',
                                icon: const Icon(Icons.photo_camera_back_rounded, color: Color(0xFF1E3A8A), size: 20),
                                onPressed: () => _viewPhoto(c.startReading!.photoPath!),
                              ),
                            IconButton(
                              tooltip: 'মিটার রিডিং (kWh) দিন/বদলান',
                              icon: const Icon(Icons.electric_meter_outlined, color: Color(0xFF0F172A), size: 20),
                              onPressed: () => _openAttachMeterSheet(c.tx),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            _pill(
                              c.isOngoing
                                  ? (c.daysLasted == 0 ? 'আজ রিচার্জ • চলমান' : 'চলমান (${c.daysLasted} দিন)')
                                  : '${c.daysLasted} দিন চলেছে',
                              c.isOngoing ? const Color(0xFFDBEAFE) : const Color(0xFFDCFCE7),
                              c.isOngoing ? const Color(0xFF1E3A8A) : const Color(0xFF166534),
                            ),
                            if (c.startReading != null && c.startReading!.kwh > 0)
                              _pill(
                                c.endKwh != null
                                    ? '${c.startReading!.kwh.toStringAsFixed(1)} → ${c.endKwh!.toStringAsFixed(1)} kWh'
                                    : 'মিটার: ${c.startReading!.kwh.toStringAsFixed(2)} kWh',
                                const Color(0xFFF1F5F9),
                                const Color(0xFF0F172A),
                              ),
                            if (units != null)
                              _pill('${units.toStringAsFixed(1)} ইউনিট খরচ', const Color(0xFFFEF3C7), const Color(0xFF92400E)),
                            if (unitsPerDay != null)
                              _pill('${unitsPerDay.toStringAsFixed(1)} ইউনিট/দিন', const Color(0xFFE0E7FF), const Color(0xFF3730A3)),
                            if (ratePerUnit != null)
                              _pill('৳${ratePerUnit.toStringAsFixed(2)} / ইউনিট', const Color(0xFFFCE7F3), const Color(0xFF9D174D)),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('পেমেন্ট: ${c.tx.paidBy}', style: const TextStyle(fontSize: 11.5, color: Color(0xFF64748B))),
                            Text(
                              c.isOngoing
                                  ? (c.startReading == null ? 'মিটার আইকনে ট্যাপ করে kWh দিন' : 'পরের রিচার্জে ইউনিট ও গড় হিসাব হবে')
                                  : 'দৈনিক ৳${perDay.toStringAsFixed(1)} • মাসে ~৳${(perDay * 30).toStringAsFixed(0)}',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: c.isOngoing ? const Color(0xFF475569) : const Color(0xFF0F172A),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _chip(String key, String label) {
    final sel = _periodKey == key;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5, color: sel ? Colors.white : const Color(0xFF0F172A))),
        selected: sel,
        selectedColor: const Color(0xFF0F172A),
        backgroundColor: Colors.white,
        onSelected: (_) => setState(() => _periodKey = key),
      ),
    );
  }

  Widget _metricBox(String label, String value) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(12)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(color: Color(0xFFCBD5E1), fontSize: 11.5)),
            const SizedBox(height: 2),
            Text(value, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14.5)),
          ],
        ),
      );

  Widget _pill(String text, Color bg, Color fg) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(20)),
        child: Text(text, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: fg)),
      );
}

class _ElectricityCycle {
  final TransactionModel tx;
  final DateTime? endDate;
  final int daysLasted;
  final bool isOngoing;
  final ElectricityMeterReading? startReading;
  final double? endKwh;
  final double? unitsUsed;

  const _ElectricityCycle({
    required this.tx,
    required this.endDate,
    required this.daysLasted,
    required this.isOngoing,
    this.startReading,
    this.endKwh,
    this.unitsUsed,
  });
}
