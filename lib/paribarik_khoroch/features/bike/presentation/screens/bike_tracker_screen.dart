import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../../../app/constants/app_constants.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../shared/controllers/finance_provider.dart';
import '../../models/bike_tracker_models.dart';
import '../../services/bike_tracker_service.dart';

class BikeTrackerScreen extends StatefulWidget {
  const BikeTrackerScreen({super.key});

  /// Shared premium Fuel / Engine Oil sheet — called from BOTH Bike Tracker manual buttons AND Voice Entry!
  static Future<void> showEntrySheet(
    BuildContext context, {
    required bool isOil,
    double? initialAmount,
    double? initialLiters,
    String initialFuelType = 'petrol', // 'petrol' | 'octane' | 'diesel'
    String? initialPaidBy,
    DateTime? initialDate,
    String? initialNote,
  }) async {
    final service = BikeTrackerService.instance;
    await service.init();
    if (!context.mounted) return;
    final picker = ImagePicker();
    final finance = context.read<FinanceProvider>();
    final accounts = <String>{
      ...finance.accounts.map((a) => a.name),
      ...finance.creditCards.map((c) => c.name),
      AppConstants.accountMansurPocket,
    }.toList();

    String fuelType = initialFuelType;
    double rateFor(String type) => switch (type) {
          'octane' => service.profile.octanePricePerLiter,
          'diesel' => service.profile.dieselPricePerLiter,
          _ => service.profile.petrolPricePerLiter,
        };
    String labelFor(String type) => switch (type) {
          'octane' => 'অকটেন',
          'diesel' => 'ডিজেল',
          _ => 'পেট্রোল',
        };

    double currentRate = rateFor(fuelType);
    double? computedInitAmt = initialAmount;
    double? computedInitLtr = initialLiters;
    if (!isOil) {
      if ((computedInitAmt == null || computedInitAmt <= 0) &&
          computedInitLtr != null &&
          computedInitLtr > 0 &&
          currentRate > 0) {
        computedInitAmt = computedInitLtr * currentRate;
      } else if ((computedInitLtr == null || computedInitLtr <= 0) &&
          computedInitAmt != null &&
          computedInitAmt > 0 &&
          currentRate > 0) {
        computedInitLtr = computedInitAmt / currentRate;
      }
    }

    final odoCtrl = TextEditingController();
    final amtCtrl = TextEditingController(
      text: (computedInitAmt != null && computedInitAmt > 0)
          ? (computedInitAmt % 1 == 0 ? computedInitAmt.toInt().toString() : computedInitAmt.toStringAsFixed(0))
          : '',
    );
    final rateCtrl = TextEditingController(
      text: currentRate % 1 == 0 ? currentRate.toInt().toString() : currentRate.toStringAsFixed(1),
    );
    final ltrCtrl = TextEditingController(
      text: isOil
          ? '1'
          : (computedInitLtr != null && computedInitLtr > 0
              ? (computedInitLtr % 1 == 0 ? computedInitLtr.toInt().toString() : computedInitLtr.toStringAsFixed(2))
              : ''),
    );
    final noteCtrl = TextEditingController(text: initialNote ?? '');
    bool lastEditedWasLiters = initialLiters != null && initialLiters > 0 && (initialAmount == null || initialAmount <= 0);
    String paidBy = (initialPaidBy != null && accounts.contains(initialPaidBy))
        ? initialPaidBy
        : (accounts.contains(AppConstants.accountMansurPocket) ? AppConstants.accountMansurPocket : accounts.first);
    DateTime pickedDate = initialDate ?? DateTime.now();
    String? photoPath;
    bool readingMeter = false;
    String? photoStatusMsg;
    bool photoStatusOk = false;
    bool addToLedger = true;

    InputDecoration premiumField(String label, {String? hint, String? prefixText, String? suffixText, IconData? icon, Color accent = const Color(0xFF0F172A)}) =>
        InputDecoration(
          labelText: label,
          hintText: hint,
          prefixText: prefixText,
          suffixText: suffixText,
          prefixIcon: icon != null ? Icon(icon, size: 19, color: accent) : null,
          filled: true,
          fillColor: Colors.white,
          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.blueGrey.shade200)),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.blueGrey.shade200)),
          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: accent, width: 1.6)),
        );

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) {
          final accent = isOil ? const Color(0xFFB45309) : const Color(0xFF0369A1);

          void recalcFromAmount() {
            if (isOil) return;
            lastEditedWasLiters = false;
            final a = double.tryParse(amtCtrl.text.trim()) ?? 0;
            final r = double.tryParse(rateCtrl.text.trim()) ?? 0;
            if (a > 0 && r > 0) {
              ltrCtrl.text = (a / r).toStringAsFixed(2);
            }
          }

          void recalcFromLiters() {
            if (isOil) return;
            lastEditedWasLiters = true;
            final l = double.tryParse(ltrCtrl.text.trim()) ?? 0;
            final r = double.tryParse(rateCtrl.text.trim()) ?? 0;
            if (l > 0 && r > 0) {
              final total = l * r;
              amtCtrl.text = total % 1 == 0 ? total.toInt().toString() : total.toStringAsFixed(0);
            }
          }

          void recalcOnRateChange() {
            if (lastEditedWasLiters) {
              recalcFromLiters();
            } else {
              recalcFromAmount();
            }
          }

          Future<void> pickMeterPhoto(ImageSource src) async {
            final img = await picker.pickImage(source: src, imageQuality: 85);
            if (img == null) return;
            setS(() {
              photoPath = img.path;
              readingMeter = true;
              photoStatusMsg = null;
              photoStatusOk = false;
            });
            final km = await BikeTrackerService.readOdometerFromImage(File(img.path));
            if (ctx.mounted) {
              setS(() {
                readingMeter = false;
                if (km != null && km > 0) {
                  final formatted = km % 1 == 0 ? km.toInt().toString() : km.toStringAsFixed(1);
                  odoCtrl.text = formatted;
                  photoStatusOk = true;
                  photoStatusMsg = 'মিটার রিডিং শনাক্ত হয়েছে: $formatted km';
                } else {
                  photoStatusOk = false;
                  photoStatusMsg = 'এটি বাইকের মিটারের ছবি নয় বা রিডিং স্পষ্ট নয় — পরিষ্কার মিটারের ছবি তুলুন অথবা নিচে হাতে লিখুন।';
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
                      gradient: LinearGradient(
                        colors: isOil ? const [Color(0xFF78350F), Color(0xFFB45309)] : const [Color(0xFF0F172A), Color(0xFF0369A1)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(9),
                          decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.16), borderRadius: BorderRadius.circular(12)),
                          child: Icon(
                            isOil ? Icons.oil_barrel_rounded : Icons.local_gas_station_rounded,
                            color: isOil ? const Color(0xFFFDE68A) : const Color(0xFF38BDF8),
                            size: 24,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                isOil ? 'মোবিল চেঞ্জ এন্ট্রি' : 'বাইকে তেল ভরার এন্ট্রি',
                                style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.bold, color: Colors.white),
                              ),
                              Text(
                                '${service.profile.bikeName} • মিটারের ছবি দিলে AI রিডিং পড়ে নেবে',
                                style: const TextStyle(fontSize: 11.5, color: Color(0xFFE2E8F0)),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (initialNote != null && initialNote.trim().isNotEmpty) ...[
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
                              'ভয়েস: "${initialNote.trim()}"',
                              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: Color(0xFF9A3412)),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),

                  // SEGMENT 1: Meter Photo & Odometer Reading
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: accent.withValues(alpha: 0.25)),
                      boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 8, offset: const Offset(0, 2))],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.speed_rounded, size: 19, color: accent),
                            const SizedBox(width: 6),
                            Text('১. মিটারের ছবি ও কিলোমিটার রিডিং', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: accent)),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: FilledButton.tonalIcon(
                                onPressed: readingMeter ? null : () => pickMeterPhoto(ImageSource.camera),
                                icon: Icon(Icons.camera_alt_rounded, size: 18, color: accent),
                                label: Text('ছবি তুলুন', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: accent)),
                                style: FilledButton.styleFrom(
                                  backgroundColor: accent.withValues(alpha: 0.10),
                                  padding: const EdgeInsets.symmetric(vertical: 11),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: FilledButton.tonalIcon(
                                onPressed: readingMeter ? null : () => pickMeterPhoto(ImageSource.gallery),
                                icon: Icon(Icons.photo_library_outlined, size: 18, color: accent),
                                label: Text('গ্যালারি', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: accent)),
                                style: FilledButton.styleFrom(
                                  backgroundColor: accent.withValues(alpha: 0.10),
                                  padding: const EdgeInsets.symmetric(vertical: 11),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                ),
                              ),
                            ),
                          ],
                        ),
                        if (photoPath != null && File(photoPath!).existsSync()) ...[
                          const SizedBox(height: 10),
                          Stack(
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: Image.file(File(photoPath!), height: 115, width: double.infinity, fit: BoxFit.cover),
                              ),
                              Positioned(
                                top: 6,
                                right: 6,
                                child: InkWell(
                                  onTap: () => setS(() {
                                    photoPath = null;
                                    photoStatusMsg = null;
                                    photoStatusOk = false;
                                  }),
                                  child: Container(
                                    padding: const EdgeInsets.all(5),
                                    decoration: const BoxDecoration(color: Colors.black87, shape: BoxShape.circle),
                                    child: const Icon(Icons.close_rounded, color: Colors.white, size: 16),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                        if (readingMeter) ...[
                          const SizedBox(height: 10),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                            decoration: BoxDecoration(color: Colors.blue.shade50, borderRadius: BorderRadius.circular(10)),
                            child: const Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)),
                                SizedBox(width: 10),
                                Text('Gemini AI মিটারের কিলোমিটার পড়ছে...', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: Color(0xFF0369A1))),
                              ],
                            ),
                          ),
                        ] else if (photoStatusMsg != null) ...[
                          const SizedBox(height: 10),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
                            decoration: BoxDecoration(
                              color: photoStatusOk ? const Color(0xFFDCFCE7) : const Color(0xFFFEE2E2),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: photoStatusOk ? const Color(0xFF16A34A) : const Color(0xFFDC2626)),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  photoStatusOk ? Icons.check_circle_rounded : Icons.warning_amber_rounded,
                                  size: 19,
                                  color: photoStatusOk ? const Color(0xFF15803D) : const Color(0xFFB91C1C),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    photoStatusMsg!,
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: photoStatusOk ? const Color(0xFF14532D) : const Color(0xFF991B1B),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                        const SizedBox(height: 12),
                        TextField(
                          controller: odoCtrl,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                          decoration: premiumField(
                            'মিটার রিডিং (কিমি)',
                            hint: service.latestOdometerKm > 0 ? 'আগের: ${service.latestOdometerKm.toStringAsFixed(0)} km' : 'যেমন: 24580',
                            suffixText: 'km',
                            icon: Icons.speed_rounded,
                            accent: accent,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),

                  // SEGMENT 2: Fuel Type (Petrol/Octane), Rate/Ltr, Cost & Auto-Calculated Liters
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFF0F172A).withValues(alpha: 0.16)),
                      boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 8, offset: const Offset(0, 2))],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Row(
                          children: [
                            Icon(Icons.payments_outlined, size: 19, color: Color(0xFF0F172A)),
                            SizedBox(width: 6),
                            Text('২. খরচ, তেলের দর ও পরিমাণ', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: Color(0xFF0F172A))),
                          ],
                        ),
                        if (!isOil) ...[
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              ('petrol', 'পেট্রোল'),
                              ('octane', 'অকটেন'),
                              ('diesel', 'ডিজেল'),
                            ].map((opt) {
                              final sel = fuelType == opt.$1;
                              return Expanded(
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 3),
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(10),
                                    onTap: () => setS(() {
                                      fuelType = opt.$1;
                                      currentRate = rateFor(fuelType);
                                      rateCtrl.text = currentRate % 1 == 0
                                          ? currentRate.toInt().toString()
                                          : currentRate.toStringAsFixed(1);
                                      recalcOnRateChange();
                                    }),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
                                      alignment: Alignment.center,
                                      decoration: BoxDecoration(
                                        color: sel ? const Color(0xFF0F172A) : const Color(0xFFF1F5F9),
                                        borderRadius: BorderRadius.circular(10),
                                        border: Border.all(
                                          color: sel ? const Color(0xFF0F172A) : Colors.blueGrey.shade200,
                                        ),
                                      ),
                                      child: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        child: Text(
                                          opt.$2,
                                          style: TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.bold,
                                            color: sel ? Colors.white : const Color(0xFF0F172A),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                        ],
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              flex: 3,
                              child: TextField(
                                controller: amtCtrl,
                                onChanged: (_) => setS(recalcFromAmount),
                                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                                decoration: premiumField('মোট টাকা *', prefixText: '৳ '),
                              ),
                            ),
                            if (!isOil) ...[
                              const SizedBox(width: 8),
                              Expanded(
                                flex: 2,
                                child: TextField(
                                  controller: rateCtrl,
                                  onChanged: (_) => setS(recalcOnRateChange),
                                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                                  decoration: premiumField('দর/লি.', prefixText: '৳'),
                                ),
                              ),
                            ],
                            const SizedBox(width: 8),
                            Expanded(
                              flex: 2,
                              child: TextField(
                                controller: ltrCtrl,
                                onChanged: (_) => setS(recalcFromLiters),
                                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                                decoration: premiumField('লিটার', suffixText: 'L'),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),

                  // SEGMENT 3: Date & Payment Account (Full-Width Single-Line!)
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFF0F172A).withValues(alpha: 0.16)),
                      boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 8, offset: const Offset(0, 2))],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Row(
                          children: [
                            Icon(Icons.account_balance_wallet_outlined, size: 19, color: Color(0xFF0F172A)),
                            SizedBox(width: 6),
                            Text('৩. তারিখ ও পেমেন্ট মাধ্যম', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: Color(0xFF0F172A))),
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
                            decoration: premiumField('তারিখ (Date)', icon: Icons.calendar_today_rounded),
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
                          decoration: premiumField('Paid By / পেমেন্ট মাধ্যম', icon: Icons.account_balance_wallet_outlined),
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
                        const SizedBox(height: 6),
                        CheckboxListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          activeColor: const Color(0xFF0F172A),
                          value: addToLedger,
                          title: const Text('মূল খরচের খাতায় (Fuel / Bike) অটো সেভ করুন', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
                          onChanged: (v) => setS(() => addToLedger = v ?? true),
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
                    icon: const Icon(Icons.check_circle_outline, size: 21),
                    label: Text(isOil ? 'মোবিল চেঞ্জ সেভ করুন' : 'তেল ভরার হিসাব সেভ করুন', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15.5)),
                    onPressed: () async {
                      final km = double.tryParse(odoCtrl.text.trim()) ?? 0;
                      final amt = double.tryParse(amtCtrl.text.trim()) ?? 0;
                      final ltr = double.tryParse(ltrCtrl.text.trim());
                      final newRate = double.tryParse(rateCtrl.text.trim()) ?? 0;
                      if (amt <= 0 && km <= 0) {
                        setS(() {
                          photoStatusOk = false;
                          photoStatusMsg = 'অনুগ্রহ করে টাকা অথবা মিটার কিলোমিটার (km) লিখুন।';
                        });
                        return;
                      }
                      // Persist updated Petrol / Octane / Diesel rate automatically
                      if (!isOil && newRate > 0) {
                        final prof = service.profile;
                        if (fuelType == 'octane' && newRate != prof.octanePricePerLiter) {
                          await service.updateProfile(prof.copyWith(octanePricePerLiter: newRate));
                        } else if (fuelType == 'diesel' && newRate != prof.dieselPricePerLiter) {
                          await service.updateProfile(prof.copyWith(dieselPricePerLiter: newRate));
                        } else if (fuelType == 'petrol' && newRate != prof.petrolPricePerLiter) {
                          await service.updateProfile(prof.copyWith(petrolPricePerLiter: newRate));
                        }
                      }
                      await service.addEntry(
                        finance: finance,
                        type: isOil ? 'oil' : 'fuel',
                        date: pickedDate,
                        odometerKm: km,
                        amount: amt,
                        liters: ltr,
                        paidBy: paidBy,
                        photoPath: photoPath,
                        note: noteCtrl.text.trim().isNotEmpty ? noteCtrl.text.trim() : (isOil ? 'মোবিল চেঞ্জ' : labelFor(fuelType)),
                        alsoAddToLedger: addToLedger,
                      );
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
  State<BikeTrackerScreen> createState() => _BikeTrackerScreenState();
}

class _BikeTrackerScreenState extends State<BikeTrackerScreen> {
  final _service = BikeTrackerService.instance;

  @override
  void initState() {
    super.initState();
    _service.addListener(_onUpdate);
    _service.init();
  }

  void _onUpdate() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _service.removeListener(_onUpdate);
    super.dispose();
  }

  void _openEditProfileDialog() {
    final prof = _service.profile;
    final nameCtrl = TextEditingController(text: prof.bikeName);
    int interval = prof.oilChangeIntervalKm;
    final customKmCtrl = TextEditingController(text: '$interval');
    final isPreset = const [1000, 1200, 1500, 2500].contains(interval);
    int selectedChoice = isPreset ? interval : -1;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: const Text('বাইক প্রোফাইল সেটিংস', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'বাইকের নাম',
                    hintText: 'যেমন: Bajaj Platina 110',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 14),
                const Text('কত কিলোমিটার পর পর মোবিল চেঞ্জ করবেন?', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    (1000, '১,০০০ কিমি (মিনারেল)'),
                    (1200, '১,২০০ কিমি'),
                    (1500, '১,৫০০ কিমি (সেমি)'),
                    (2500, '২,৫০০ কিমি (সিনথেটিক)'),
                    (-1, 'কাস্টম কিমি'),
                  ].map((item) {
                    final sel = selectedChoice == item.$1;
                    return ChoiceChip(
                      label: Text(item.$2, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: sel ? Colors.white : Colors.black87)),
                      selected: sel,
                      selectedColor: const Color(0xFF0F172A),
                      onSelected: (_) => setS(() => selectedChoice = item.$1),
                    );
                  }).toList(),
                ),
                if (selectedChoice == -1) ...[
                  const SizedBox(height: 10),
                  TextField(
                    controller: customKmCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'কাস্টম কিলোমিটার লিখুন',
                      hintText: 'যেমন: 1800',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('বাতিল')),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: const Color(0xFF0F172A)),
              onPressed: () async {
                final name = nameCtrl.text.trim().isNotEmpty ? nameCtrl.text.trim() : 'Bajaj Platina 110';
                final km = selectedChoice == -1
                    ? (int.tryParse(customKmCtrl.text.trim()) ?? 1200).clamp(300, 10000)
                    : selectedChoice;
                await _service.updateProfile(prof.copyWith(bikeName: name, oilChangeIntervalKm: km));
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('সেভ করুন'),
            ),
          ],
        ),
      ),
    );
  }

  void _openAddEntrySheet({required bool isOil}) {
    BikeTrackerScreen.showEntrySheet(context, isOil: isOil);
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

  @override
  Widget build(BuildContext context) {
    final prof = _service.profile;
    final fuel = _service.fuelLogs; // chronological
    final lastOil = _service.lastOilChange;
    final oilDriven = _service.kmSinceLastOilChange;
    final oilRemaining = _service.remainingKmForOilChange;
    final oilProgress = (oilDriven / prof.oilChangeIntervalKm).clamp(0.0, 1.0);
    final isOilAlert = lastOil != null && oilRemaining <= 100;

    // Build completed refill-to-refill cycles ONLY when next refill exists!
    final cycles = <_FuelCycle>[];
    for (int i = 0; i < fuel.length; i++) {
      final cur = fuel[i];
      if (i + 1 < fuel.length) {
        final next = fuel[i + 1];
        final kmDist = (next.odometerKm - cur.odometerKm).clamp(0.0, 100000.0);
        final days = DateTime(next.date.year, next.date.month, next.date.day)
            .difference(DateTime(cur.date.year, cur.date.month, cur.date.day))
            .inDays
            .clamp(1, 3650);
        cycles.add(_FuelCycle(entry: cur, endDate: next.date, endKm: next.odometerKm, kmDriven: kmDist, days: days, isOngoing: false));
      } else {
        cycles.add(_FuelCycle(entry: cur, endDate: null, endKm: null, kmDriven: 0, days: 0, isOngoing: true));
      }
    }

    final completed = cycles.where((c) => !c.isOngoing && c.kmDriven > 0).toList();
    final totalCompletedKm = completed.fold(0.0, (s, c) => s + c.kmDriven);
    final totalCompletedLtr = completed.fold(0.0, (s, c) => s + (c.entry.liters ?? 0));
    final totalCompletedAmt = completed.fold(0.0, (s, c) => s + c.entry.amount);
    final avgMileage = totalCompletedLtr > 0 ? totalCompletedKm / totalCompletedLtr : 0.0;
    final avgCostPerKm = totalCompletedKm > 0 ? totalCompletedAmt / totalCompletedKm : 0.0;
    final totalFuelSpent = fuel.fold(0.0, (s, e) => s + e.amount);

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FA),
      appBar: AppBar(
        title: Text(prof.bikeName, style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.bold)),
        backgroundColor: const Color(0xFF0F172A),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            tooltip: 'বাইকের নাম ও মোবিল লিমিট বদলান',
            icon: const Icon(Icons.settings_outlined),
            onPressed: _openEditProfileDialog,
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 8, 14, 10),
          decoration: BoxDecoration(color: Colors.white, border: Border(top: BorderSide(color: Colors.grey.shade200))),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _openAddEntrySheet(isOil: true),
                  icon: const Icon(Icons.oil_barrel_outlined, size: 18, color: Color(0xFFB45309)),
                  label: const Text('মোবিল চেঞ্জ', style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFFB45309))),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    side: const BorderSide(color: Color(0xFFB45309)),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: FilledButton.icon(
                  onPressed: () => _openAddEntrySheet(isOil: false),
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF0F172A),
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  icon: const Icon(Icons.camera_alt_rounded, size: 18, color: Color(0xFF38BDF8)),
                  label: const Text('তেল ভরুন (মিটার ছবি)', style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 24),
        children: [
          // High-Contrast Bike Summary Hero Card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF0F172A), Color(0xFF1E293B)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.two_wheeler_rounded, color: Color(0xFF38BDF8), size: 26),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(prof.bikeName, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                          Text(
                            _service.latestOdometerKm > 0
                                ? 'সর্বশেষ মিটার: ${_service.latestOdometerKm.toStringAsFixed(0)} কিমি • মোট তেল খরচ: ৳${totalFuelSpent.toStringAsFixed(0)}'
                                : 'প্রথমবার তেল ভরার মিটার ছবি যোগ করুন',
                            style: const TextStyle(color: Color(0xFFCBD5E1), fontSize: 11.5),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (completed.isNotEmpty)
                  Row(
                    children: [
                      Expanded(child: _heroBox('আসল গড় মাইলেজ', avgMileage > 0 ? '${avgMileage.toStringAsFixed(1)} কিমি/লি.' : 'লিটার দিন')),
                      const SizedBox(width: 10),
                      Expanded(child: _heroBox('প্রতি কিমি খরচ', '৳${avgCostPerKm.toStringAsFixed(2)} / কিমি')),
                    ],
                  )
                else
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(10)),
                    child: const Text(
                      'পরপর ২ বার তেল ভরার মিটারের ছবি দিলেই আপনার বাইকের আসল মাইলেজ (কিমি/লিটার) ও প্রতি কিমি খরচ অটোমেটিক হিসাব হবে।',
                      style: TextStyle(color: Color(0xFFE2E8F0), fontSize: 12),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Engine Oil (Mobil) Tracker Card
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: isOilAlert ? Colors.red.shade400 : Colors.amber.shade300, width: isOilAlert ? 1.6 : 1),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 18,
                      backgroundColor: isOilAlert ? Colors.red.shade50 : const Color(0xFFFEF3C7),
                      child: Icon(Icons.oil_barrel_rounded, color: isOilAlert ? Colors.red.shade700 : const Color(0xFFB45309), size: 20),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'মোবিল চেঞ্জ ট্র্যাকার (${prof.oilChangeIntervalKm} কিমি লিমিট)',
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF0F172A)),
                          ),
                          Text(
                            lastOil == null
                                ? 'সর্বশেষ মোবিল চেঞ্জের মিটার রিডিং যোগ করুন'
                                : 'সর্বশেষ: ${lastOil.odometerKm.toStringAsFixed(0)} km (${DateFormatter.formatShortDate(lastOil.date)})',
                            style: const TextStyle(fontSize: 11.5, color: Color(0xFF475569)),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                if (lastOil != null) ...[
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: oilProgress,
                      minHeight: 8,
                      backgroundColor: Colors.grey.shade200,
                      color: isOilAlert ? Colors.red.shade700 : const Color(0xFF047857),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('চলেছে: ${oilDriven.toStringAsFixed(0)} / ${prof.oilChangeIntervalKm} কিমি', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                      Text(
                        oilRemaining <= 0
                            ? '🚨 ${oilRemaining.abs().toStringAsFixed(0)} কিমি ওভার!'
                            : 'আর ${oilRemaining.toStringAsFixed(0)} কিমি বাকি',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.bold,
                          color: isOilAlert ? Colors.red.shade700 : const Color(0xFF065F46),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),

          const Text(
            'তেল ভরার ইতিহাস ও মাইলেজ সাইকেল',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14.5, color: Color(0xFF0F172A)),
          ),
          const SizedBox(height: 8),

          if (cycles.isEmpty)
            Container(
              padding: const EdgeInsets.all(26),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
              child: const Center(
                child: Text('নিচের "তেল ভরুন (মিটার ছবি)" বাটনে ট্যাপ করে প্রথম এন্ট্রি দিন।', textAlign: TextAlign.center, style: TextStyle(color: Colors.grey)),
              ),
            )
          else
            ...cycles.reversed.map((c) {
              final mileage = (!c.isOngoing && (c.entry.liters ?? 0) > 0) ? c.kmDriven / c.entry.liters! : 0.0;
              final costKm = (!c.isOngoing && c.kmDriven > 0) ? c.entry.amount / c.kmDriven : 0.0;
              final hasImg = c.entry.photoPath != null && File(c.entry.photoPath!).existsSync();
              return Card(
                margin: const EdgeInsets.only(bottom: 10),
                elevation: 0,
                color: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: BorderSide(color: c.isOngoing ? const Color(0xFF0369A1).withValues(alpha: 0.35) : Colors.grey.shade200),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(13),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '৳${c.entry.amount.toStringAsFixed(0)}${c.entry.liters != null ? ' (${c.entry.liters!.toStringAsFixed(2)} ltr)' : ''}',
                                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5, color: Color(0xFF0F172A)),
                                ),
                                Text(
                                  c.isOngoing
                                      ? '${DateFormatter.formatShortDate(c.entry.date)} • মিটার: ${c.entry.odometerKm.toStringAsFixed(0)} km'
                                      : '${DateFormatter.formatShortDate(c.entry.date)} → ${DateFormatter.formatShortDate(c.endDate!)} (${c.entry.odometerKm.toStringAsFixed(0)} → ${c.endKm!.toStringAsFixed(0)} km)',
                                  style: const TextStyle(fontSize: 11.5, color: Color(0xFF475569)),
                                ),
                              ],
                            ),
                          ),
                          if (hasImg)
                            IconButton(
                              tooltip: 'মিটারের ছবি দেখুন',
                              icon: const Icon(Icons.photo_camera_back_rounded, color: Color(0xFF0369A1)),
                              onPressed: () => _viewPhoto(c.entry.photoPath!),
                            ),
                          IconButton(
                            icon: const Icon(Icons.delete_outline, size: 19, color: Colors.redAccent),
                            onPressed: () => _service.deleteLog(c.entry.id),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      if (c.isOngoing)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(color: const Color(0xFFE0F2FE), borderRadius: BorderRadius.circular(8)),
                          child: const Text('চলমান • পরবর্তী রিফিল দিলে কত কিমি ও মাইলেজ হলো তা দেখাবে', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: Color(0xFF0369A1))),
                        )
                      else
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            _pill('${c.kmDriven.toStringAsFixed(0)} কিমি চলেছে', const Color(0xFFDCFCE7), const Color(0xFF166534)),
                            _pill('${c.days} দিন', const Color(0xFFE0E7FF), const Color(0xFF3730A3)),
                            if (mileage > 0) _pill('${mileage.toStringAsFixed(1)} কিমি/লি.', const Color(0xFFFEF3C7), const Color(0xFF92400E)),
                            if (costKm > 0) _pill('৳${costKm.toStringAsFixed(2)}/কিমি', const Color(0xFFF1F5F9), const Color(0xFF0F172A)),
                          ],
                        ),
                    ],
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _heroBox(String label, String value) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(12)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(color: Color(0xFFCBD5E1), fontSize: 11)),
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

class _FuelCycle {
  final BikeLogEntry entry;
  final DateTime? endDate;
  final double? endKm;
  final double kmDriven;
  final int days;
  final bool isOngoing;

  const _FuelCycle({
    required this.entry,
    required this.endDate,
    required this.endKm,
    required this.kmDriven,
    required this.days,
    required this.isOngoing,
  });
}
