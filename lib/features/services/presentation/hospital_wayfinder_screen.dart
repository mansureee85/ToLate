import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../app/app_colors.dart';
import '../../../app/app_text_styles.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/media/app_image_helper.dart';
import '../../../core/media/media_picker.dart';
import '../../../core/services/cloudinary_service.dart';
import '../../../core/widgets/app_labeled_field.dart';
import '../../../core/widgets/voice_input_sheet.dart';
import '../../../data/repositories/auth_repository.dart';
import '../../../data/repositories/hospital_wayfinder_repository.dart';

/// Page 1: Hospital Indoor Ward & Department Finder + Community Contribution Entry.
class HospitalWayfinderScreen extends StatefulWidget {
  const HospitalWayfinderScreen({super.key});

  @override
  State<HospitalWayfinderScreen> createState() =>
      _HospitalWayfinderScreenState();
}

class _HospitalWayfinderScreenState extends State<HospitalWayfinderScreen> {
  final _searchCtrl = TextEditingController();
  String _selectedHospital = 'রাজশাহী মেডিকেল কলেজ হাসপাতাল (RMCH)';
  String _selectedStartGate = HospitalWayfinderRepository.startGates.first;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<HospitalWayfinderRepository>().ensureInitialized();
      }
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _voiceSearchWard() async {
    final spoken = await VoiceInputSheet.dictateText(
      context,
      title: context.trRead('কোন ওয়ার্ড খুঁজছেন বলুন', 'Speak Ward or Department'),
      exampleHint: context.trRead('যেমন: ৩০ নম্বর ওয়ার্ড, ICU, শিশু ওয়ার্ড, ব্লাড ব্যাংক', 'e.g. Ward 30, ICU, Blood Bank'),
      fieldHint: 'Hospital ward number or department name in Bangla',
      samplePhrases: const ['৩০ নম্বর ওয়ার্ড', 'জরুরি বিভাগ', 'শিশু ওয়ার্ড'],
    );
    if (spoken != null && spoken.trim().isNotEmpty && mounted) {
      setState(() => _searchCtrl.text = spoken.trim());
    }
  }

  void _openContributeSheet({HospitalPlace? prefillPlace}) {
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: context.cardBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (_) => _ContributeHospitalPlaceSheet(
        defaultHospital: _selectedHospital,
        prefillPlace: prefillPlace,
      ),
    );
  }

  Color _stripColor(String category) {
    switch (category) {
      case 'emergency':
      case 'icu':
      case 'blood_bank':
        return const Color(0xFFDC2626);
      case 'lab':
      case 'pharmacy':
        return const Color(0xFF7C3AED);
      case 'outdoor':
        return const Color(0xFF059669);
      default:
        return const Color(0xFF0284C7);
    }
  }

  @override
  Widget build(BuildContext context) {
    final repo = context.watch<HospitalWayfinderRepository>();
    final hospitals = repo.hospitalNames;
    if (!hospitals.contains(_selectedHospital) && hospitals.isNotEmpty) {
      _selectedHospital = hospitals.first;
    }

    final q = _searchCtrl.text.trim().toLowerCase();
    final places = repo.placesForHospital(_selectedHospital).where((p) {
      if (q.isEmpty) return true;
      final hay = '${p.name} ${p.wardNumber} ${p.building} ${p.floorLabel} ${p.category}'.toLowerCase();
      return hay.contains(q);
    }).toList();

    return Scaffold(
      backgroundColor: context.scaffoldBg,
      appBar: AppBar(
        foregroundColor: Colors.white,
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF0369A1), Color(0xFF0284C7)],
            ),
          ),
        ),
        title: Text(
          context.tr('হাসপাতাল ওয়ার্ড গাইড', 'Hospital Ward Guide'),
          style: const TextStyle(color: Colors.white, fontSize: 17.5, fontWeight: FontWeight.w800),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Center(
              child: SizedBox(
                height: 34,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFFF59E0B),
                    foregroundColor: const Color(0xFF111827),
                    padding: const EdgeInsets.symmetric(horizontal: 11),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                  ),
                  icon: const Icon(Icons.add_location_alt_rounded, size: 15),
                  label: Text(
                    context.tr('তথ্য যোগ', 'Add Info'),
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
                  ),
                  onPressed: () => _openContributeSheet(),
                ),
              ),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 28),
        children: [
          // 1. Hospital Dropdown Box
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: context.cardBg,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFBAE6FD), width: 1.5),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: _selectedHospital,
                isExpanded: true,
                icon: const Icon(Icons.keyboard_arrow_down_rounded, color: Color(0xFF0284C7)),
                items: hospitals
                    .map((h) => DropdownMenuItem(
                          value: h,
                          child: Row(
                            children: [
                              const Icon(Icons.local_hospital_rounded, color: Color(0xFFDC2626), size: 20),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  h,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w800,
                                    color: context.textPrimary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setState(() => _selectedHospital = v);
                },
              ),
            ),
          ),
          const SizedBox(height: 12),

          // 2. Large Ward Search Box
          SizedBox(
            height: 50,
            child: TextField(
              controller: _searchCtrl,
              onChanged: (_) => setState(() {}),
              style: TextStyle(fontSize: 14, color: context.textPrimary),
              decoration: InputDecoration(
                hintText: context.tr(
                  'ওয়ার্ড নম্বর বা বিভাগ লিখুন (যেমন: ৩০, ICU, শিশু)...',
                  'Search ward number or dept (e.g. 30, ICU)...',
                ),
                hintStyle: TextStyle(fontSize: 13, color: context.textMuted),
                prefixIcon: const Icon(Icons.search_rounded, color: Color(0xFF0284C7)),
                suffixIcon: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (_searchCtrl.text.isNotEmpty)
                      IconButton(
                        icon: const Icon(Icons.close_rounded, size: 18),
                        onPressed: () => setState(() => _searchCtrl.clear()),
                      ),
                    IconButton(
                      icon: const Icon(Icons.mic_rounded, color: AppColors.accent),
                      onPressed: _voiceSearchWard,
                    ),
                  ],
                ),
                filled: true,
                fillColor: context.isDark ? context.cardBg : const Color(0xFFF0F9FF),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: Color(0xFF0284C7), width: 1.5),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: Color(0xFF0284C7), width: 1.2),
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),

          // 3. Starting Point Selector Chips
          Text(
            context.tr('আমি এখন হাসপাতালের কোথায় আছি?', 'Where are you right now?'),
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: context.textPrimary),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: HospitalWayfinderRepository.startGates.map((gate) {
              final selected = _selectedStartGate == gate;
              return ChoiceChip(
                visualDensity: VisualDensity.compact,
                selected: selected,
                selectedColor: const Color(0xFF0284C7),
                label: Text(
                  gate,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: selected ? Colors.white : context.textPrimary,
                  ),
                ),
                onSelected: (_) => setState(() => _selectedStartGate = gate),
              );
            }).toList(),
          ),
          const SizedBox(height: 16),

          // 4. Ward Grid Header
          Row(
            children: [
              Expanded(
                child: Text(
                  context.tr('ওয়ার্ড ও বিভাগ নির্বাচন করুন (${places.length})', 'Select Ward / Department (${places.length})'),
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: context.textPrimary),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          if (places.isEmpty)
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: context.cardBg,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: context.borderCol),
              ),
              child: Column(
                children: [
                  Icon(Icons.search_off_rounded, size: 42, color: context.textMuted),
                  const SizedBox(height: 8),
                  Text(
                    context.tr('এই ওয়ার্ডটি এখনো ডিরেক্টরিতে নেই', 'This ward is not in the directory yet'),
                    style: TextStyle(fontWeight: FontWeight.w800, color: context.textPrimary),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    context.tr(
                      'আপনি যদি এই ওয়ার্ডটির অবস্থান জানেন, তবে "+ তথ্য যোগ" চেপে যুক্ত করুন — অ্যাডমিন যাচাই করেই সবাইকে সাহায্য করবে!',
                      'Know where it is? Tap "+ Add Info" to help future visitors!',
                    ),
                    textAlign: TextAlign.center,
                    style: AppTextStyles.bodySmall.copyWith(color: context.textSecondary),
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(backgroundColor: const Color(0xFF0284C7)),
                    icon: const Icon(Icons.add_location_alt_rounded, size: 17),
                    label: Text(context.tr('ওয়ার্ডের পথ যুক্ত করুন', 'Contribute Ward Route')),
                    onPressed: () => _openContributeSheet(),
                  ),
                ],
              ),
            )
          else
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 2.05,
              ),
              itemCount: places.length,
              itemBuilder: (ctx, i) {
                final place = places[i];
                final strip = _stripColor(place.category);
                return InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => HospitalGuideRouteScreen(
                          place: place,
                          startGate: _selectedStartGate,
                        ),
                      ),
                    );
                  },
                  child: Container(
                    decoration: BoxDecoration(
                      color: context.cardBg,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: context.borderCol),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 5,
                          decoration: BoxDecoration(
                            color: strip,
                            borderRadius: const BorderRadius.horizontal(left: Radius.circular(12)),
                          ),
                        ),
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  place.wardNumber.isNotEmpty
                                      ? (place.category == 'ward' ? 'ওয়ার্ড ${place.wardNumber}' : place.wardNumber)
                                      : place.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w900,
                                    color: context.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${place.floorLabel} • ${place.name}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(fontSize: 11, color: context.textSecondary),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),

          const SizedBox(height: 18),

          // Community Contribution Banner
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFF0284C7).withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFF0284C7).withValues(alpha: 0.3)),
            ),
            child: Row(
              children: [
                const Icon(Icons.volunteer_activism_rounded, color: Color(0xFF0284C7), size: 28),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.tr('নতুন রোগীদের সাহায্য করুন!', 'Help New Visitors Find Wards!'),
                        style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5, color: context.textPrimary),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        context.tr(
                          'আপনার জানা কোনো ওয়ার্ড, ইমার্জেন্সি বা ল্যাবের পথ যোগ করুন — অ্যাডমিন যাচাই করেই ডিরেক্টরিতে যুক্ত করবে।',
                          'Submit any ward or lab location — Admin verifies and adds it to the live directory.',
                        ),
                        style: TextStyle(fontSize: 11.5, color: context.textSecondary),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Page 2: Turn-by-Turn Indoor Hospital Guide with 2D Interactive Mini-Map & Confirmations.
class HospitalGuideRouteScreen extends StatefulWidget {
  final HospitalPlace place;
  final String startGate;

  const HospitalGuideRouteScreen({
    super.key,
    required this.place,
    required this.startGate,
  });

  @override
  State<HospitalGuideRouteScreen> createState() =>
      _HospitalGuideRouteScreenState();
}

class _HospitalGuideRouteScreenState extends State<HospitalGuideRouteScreen> {
  int _currentStep = 0;
  bool _confirmed = false;

  IconData _directionIcon(String dir) {
    switch (dir) {
      case 'right':
        return Icons.turn_right_rounded;
      case 'left':
        return Icons.turn_left_rounded;
      case 'stairs_up':
        return Icons.stairs_rounded;
      case 'lift_up':
        return Icons.elevator_rounded;
      case 'arrive':
        return Icons.flag_rounded;
      default:
        return Icons.straight_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final steps = widget.place.steps;
    final activeStep = steps.isNotEmpty
        ? steps[_currentStep.clamp(0, steps.length - 1)]
        : const WayfindingStep(direction: 'arrive', instruction: 'গন্তব্যে পৌঁছান');
    final isLast = _currentStep >= steps.length - 1;
    final photoProvider = AppImageHelper.provider(widget.place.landmarkPhotoUrl);

    return Scaffold(
      backgroundColor: context.scaffoldBg,
      appBar: AppBar(
        foregroundColor: Colors.white,
        backgroundColor: const Color(0xFF0C4A6E),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${widget.startGate} → ${widget.place.wardNumber.isNotEmpty ? 'ওয়ার্ড ${widget.place.wardNumber}' : widget.place.name}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w800),
            ),
            Text(
              '${widget.place.building} • ${widget.place.floorLabel}',
              style: const TextStyle(color: Color(0xFFBAE6FD), fontSize: 11.5),
            ),
          ],
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 96),
        children: [
          // 1. 2D Interactive Floor Mini-Map (CustomPainter)
          Container(
            height: 170,
            decoration: BoxDecoration(
              color: context.isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: context.borderCol),
            ),
            child: Stack(
              children: [
                Positioned.fill(
                  child: CustomPaint(
                    painter: _IndoorFloorMiniMapPainter(
                      totalSteps: steps.length.clamp(2, 10),
                      activeIndex: _currentStep,
                      isDark: context.isDark,
                    ),
                  ),
                ),
                Positioned(
                  top: 8,
                  left: 10,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0284C7),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      activeStep.floorLabel,
                      style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
                Positioned(
                  bottom: 8,
                  right: 10,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: Colors.black54,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      'ধাপ ${_currentStep + 1} / ${steps.length}',
                      style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // 2. Highlighted Active Step Card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF0284C7), Color(0xFF0369A1)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 54,
                  height: 54,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(_directionIcon(activeStep.direction), color: Colors.white, size: 32),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'ধাপ ${_currentStep + 1} / ${steps.length}  •  ${activeStep.floorLabel}',
                        style: const TextStyle(
                          color: Color(0xFFBAE6FD),
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        activeStep.instruction,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 15.5,
                          fontWeight: FontWeight.w800,
                          height: 1.35,
                        ),
                      ),
                      if (activeStep.landmark.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(
                          'চিহ্ন: ${activeStep.landmark}',
                          style: const TextStyle(color: Color(0xFFE0F2FE), fontSize: 12),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),

          if (photoProvider != null) ...[
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: Image(image: photoProvider, height: 150, width: double.infinity, fit: BoxFit.cover),
            ),
          ],

          const SizedBox(height: 14),

          // 3. Full Step-by-Step Timeline
          Text(
            context.tr('সম্পূর্ণ পথের ধাপসমূহ', 'All Route Steps'),
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: context.textPrimary),
          ),
          const SizedBox(height: 8),
          ...List.generate(steps.length, (i) {
            final s = steps[i];
            final done = i < _currentStep;
            final current = i == _currentStep;
            return InkWell(
              onTap: () => setState(() => _currentStep = i),
              borderRadius: BorderRadius.circular(12),
              child: Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: current ? const Color(0xFF0284C7).withValues(alpha: 0.1) : context.cardBg,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: current ? const Color(0xFF0284C7) : context.borderCol,
                    width: current ? 1.5 : 1,
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CircleAvatar(
                      radius: 13,
                      backgroundColor: done
                          ? const Color(0xFF10B981)
                          : current
                              ? const Color(0xFF0284C7)
                              : context.subtleBg,
                      child: done
                          ? const Icon(Icons.check_rounded, size: 15, color: Colors.white)
                          : Text(
                              '${i + 1}',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w800,
                                color: current ? Colors.white : context.textSecondary,
                              ),
                            ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            s.instruction,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: current ? FontWeight.w800 : FontWeight.w600,
                              color: context.textPrimary,
                            ),
                          ),
                          if (s.landmark.isNotEmpty)
                            Text(
                              s.landmark,
                              style: TextStyle(fontSize: 11.5, color: context.textSecondary),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),

          const SizedBox(height: 10),

          // 4. Community Confirmation & Update Bar
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: context.cardBg,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: context.borderCol),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'তথ্য দিয়েছেন: ${widget.place.contributorName}  •  ✓ ${widget.place.confirmationsCount + (_confirmed ? 1 : 0)} জন নিশ্চিত করেছেন',
                  style: TextStyle(fontSize: 11.5, color: context.textSecondary),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFF059669),
                          side: const BorderSide(color: Color(0xFF059669)),
                        ),
                        icon: Icon(_confirmed ? Icons.thumb_up_rounded : Icons.thumb_up_outlined, size: 16),
                        label: Text(
                          _confirmed ? 'নিশ্চিত করা হয়েছে' : 'পথটি সঠিক ছিল',
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                        ),
                        onPressed: _confirmed
                            ? null
                            : () {
                                setState(() => _confirmed = true);
                                context.read<HospitalWayfinderRepository>().confirmPlaceAccuracy(widget.place.id);
                              },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        icon: const Icon(Icons.edit_location_alt_outlined, size: 16),
                        label: const Text('আপডেট দিন', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                        onPressed: () {
                          showModalBottomSheet<void>(
                            context: context,
                            useRootNavigator: true,
                            isScrollControlled: true,
                            backgroundColor: context.cardBg,
                            shape: const RoundedRectangleBorder(
                              borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
                            ),
                            builder: (_) => _ContributeHospitalPlaceSheet(
                              defaultHospital: widget.place.hospitalName,
                              prefillPlace: widget.place,
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
          decoration: BoxDecoration(
            color: context.cardBg,
            border: Border(top: BorderSide(color: context.borderCol)),
          ),
          child: Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 46,
                  child: OutlinedButton(
                    onPressed: _currentStep > 0 ? () => setState(() => _currentStep--) : null,
                    child: const Text('← আগের ধাপ', style: TextStyle(fontWeight: FontWeight.w700)),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: SizedBox(
                  height: 46,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: isLast ? const Color(0xFF10B981) : const Color(0xFF0284C7),
                      foregroundColor: Colors.white,
                    ),
                    onPressed: () {
                      if (isLast) {
                        Navigator.pop(context);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('অভিনন্দন! আপনি সফলভাবে গন্তব্যে পৌঁছেছেন।'),
                            backgroundColor: AppColors.success,
                          ),
                        );
                      } else {
                        setState(() => _currentStep++);
                      }
                    },
                    child: Text(
                      isLast ? 'পৌঁছে গেছি ✓' : 'পরবর্তী ধাপ →',
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Lightweight 2D schematic indoor route painter (zero heavy SDK overhead).
class _IndoorFloorMiniMapPainter extends CustomPainter {
  final int totalSteps;
  final int activeIndex;
  final bool isDark;

  const _IndoorFloorMiniMapPainter({
    required this.totalSteps,
    required this.activeIndex,
    required this.isDark,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = (isDark ? Colors.white : Colors.black).withValues(alpha: 0.06)
      ..strokeWidth = 1;
    for (double x = 24; x < size.width; x += 28) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
    for (double y = 24; y < size.height; y += 28) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    final pts = <Offset>[];
    final count = totalSteps.clamp(2, 8);
    final marginX = 36.0;
    final usableW = size.width - marginX * 2;
    for (int i = 0; i < count; i++) {
      final t = count == 1 ? 0.5 : i / (count - 1);
      final x = marginX + usableW * t;
      final y = size.height * (i.isEven ? 0.68 : 0.36);
      pts.add(Offset(x, y));
    }

    final pathPaint = Paint()
      ..color = const Color(0xFF0284C7).withValues(alpha: 0.35)
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    final activePaint = Paint()
      ..color = const Color(0xFF0284C7)
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;

    for (int i = 0; i < pts.length - 1; i++) {
      canvas.drawLine(
        pts[i],
        pts[i + 1],
        i < activeIndex ? activePaint : pathPaint,
      );
    }

    for (int i = 0; i < pts.length; i++) {
      final isStart = i == 0;
      final isEnd = i == pts.length - 1;
      final isCurrent = i == activeIndex.clamp(0, pts.length - 1);
      final nodeColor = isStart
          ? const Color(0xFF10B981)
          : isEnd
              ? const Color(0xFFEF4444)
              : isCurrent
                  ? const Color(0xFF0284C7)
                  : const Color(0xFF94A3B8);

      if (isCurrent) {
        canvas.drawCircle(pts[i], 14, Paint()..color = nodeColor.withValues(alpha: 0.25));
      }
      canvas.drawCircle(pts[i], isCurrent ? 8.5 : 6.5, Paint()..color = nodeColor);
      canvas.drawCircle(pts[i], 3, Paint()..color = Colors.white);
    }
  }

  @override
  bool shouldRepaint(covariant _IndoorFloorMiniMapPainter oldDelegate) =>
      oldDelegate.activeIndex != activeIndex || oldDelegate.totalSteps != totalSteps;
}

/// Page 3: Community Hospital Location Contribution Sheet (sends to Admin verification queue).
class _ContributeHospitalPlaceSheet extends StatefulWidget {
  final String defaultHospital;
  final HospitalPlace? prefillPlace;

  const _ContributeHospitalPlaceSheet({
    required this.defaultHospital,
    this.prefillPlace,
  });

  @override
  State<_ContributeHospitalPlaceSheet> createState() =>
      _ContributeHospitalPlaceSheetState();
}

class _ContributeHospitalPlaceSheetState
    extends State<_ContributeHospitalPlaceSheet> {
  late final TextEditingController _hospitalCtrl;
  late final TextEditingController _nameCtrl;
  late final TextEditingController _wardNoCtrl;
  late final TextEditingController _buildingCtrl;
  late final TextEditingController _routeCtrl;
  final MediaPicker _mediaPicker = getPlatformMediaPicker();

  String _category = 'ward';
  int _floorNumber = 0;
  String _startGate = HospitalWayfinderRepository.startGates.first;
  String? _photoUrl;
  bool _isUploading = false;
  bool _isSaving = false;

  static const _floorLabels = [
    'নিচতলা',
    '২য় তলা',
    '৩য় তলা',
    '৪র্থ তলা',
    '৫ম তলা',
    '৬ষ্ঠ তলা',
    '৭ম তলা',
    '৮ম তলা',
  ];

  @override
  void initState() {
    super.initState();
    final p = widget.prefillPlace;
    _hospitalCtrl = TextEditingController(text: p?.hospitalName ?? widget.defaultHospital);
    _nameCtrl = TextEditingController(text: p?.name ?? '');
    _wardNoCtrl = TextEditingController(text: p?.wardNumber ?? '');
    _buildingCtrl = TextEditingController(text: p?.building ?? 'নতুন ভবন');
    _routeCtrl = TextEditingController(
      text: p != null ? p.steps.map((s) => s.instruction).join('। ') : '',
    );
    if (p != null) {
      _category = p.category;
      _floorNumber = p.floorNumber.clamp(0, _floorLabels.length - 1);
      _startGate = p.startGate;
      _photoUrl = p.landmarkPhotoUrl;
    }
  }

  @override
  void dispose() {
    _hospitalCtrl.dispose();
    _nameCtrl.dispose();
    _wardNoCtrl.dispose();
    _buildingCtrl.dispose();
    _routeCtrl.dispose();
    super.dispose();
  }

  Future<void> _dictateRoute() async {
    final spoken = await VoiceInputSheet.dictateText(
      context,
      title: context.trRead('যাওয়ার পথ মুখে বলুন', 'Speak Step-by-Step Route'),
      exampleHint: context.trRead(
        'যেমন: মেইন গেট দিয়ে ঢুকে ডানে গিয়ে ২ নম্বর সিঁড়ি দিয়ে ৩য় তলায় উঠে বামে গেলেই ৩০ নম্বর ওয়ার্ড',
        'Speak directions from the gate to this ward',
      ),
      fieldHint: 'Bangla indoor directions inside a hospital to a ward or emergency',
      samplePhrases: const [
        'মেইন গেট দিয়ে ঢুকে ডানে গিয়ে ২ নম্বর সিঁড়ি দিয়ে ৩য় তলায় উঠে বামে গেলেই ৩০ নম্বর ওয়ার্ড',
      ],
    );
    if (spoken != null && spoken.trim().isNotEmpty && mounted) {
      setState(() => _routeCtrl.text = spoken.trim());
    }
  }

  Future<void> _pickPhoto() async {
    try {
      final picked = await _mediaPicker.pickImage(
        source: MediaSourceType.camera,
        maxWidth: 1000,
        maxHeight: 1000,
        imageQuality: 80,
      );
      if (picked == null || !mounted) return;
      setState(() => _isUploading = true);
      final url = await CloudinaryService.uploadImageBytes(
        bytes: picked.bytes,
        folder: 'tolate/hospitals',
        fileName: 'hosp_${DateTime.now().millisecondsSinceEpoch}.jpg',
      );
      if (mounted) {
        setState(() {
          _photoUrl = url;
          _isUploading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isUploading = false);
    }
  }

  Future<void> _submit() async {
    if (_nameCtrl.text.trim().isEmpty || _routeCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('জায়গার নাম এবং যাওয়ার পথ অবশ্যই লিখুন।'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }
    final user = context.read<AuthRepository>().currentUser;
    final floorLabel = _floorLabels[_floorNumber];
    final steps = HospitalWayfinderRepository.parseStepsFromText(_routeCtrl.text, floorLabel);

    setState(() => _isSaving = true);
    try {
      await context.read<HospitalWayfinderRepository>().submitContribution(
            hospitalName: _hospitalCtrl.text,
            name: _nameCtrl.text,
            wardNumber: _wardNoCtrl.text,
            category: _category,
            building: _buildingCtrl.text,
            floorNumber: _floorNumber,
            floorLabel: floorLabel,
            startGate: _startGate,
            steps: steps,
            landmarkPhotoUrl: _photoUrl,
            submittedByUid: user?.id ?? 'guest',
            submittedByName: user?.displayName ?? 'কমিউনিটি গাইড',
            submittedByPhone: user?.phoneNumber ?? '',
          );
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('ধন্যবাদ! আপনার তথ্য যাচাইয়ের জন্য পাঠানো হয়েছে। অ্যাডমিন অ্যাপ্রুভ করলেই ডিরেক্টরিতে যুক্ত হবে।'),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(18, 14, 18, MediaQuery.of(context).viewInsets.bottom + 18),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade400,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'হাসপাতালের ওয়ার্ড / জায়গার তথ্য যুক্ত করুন',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: context.textPrimary),
            ),
            const SizedBox(height: 12),
            AppLabeledField(
              label: 'হাসপাতালের নাম',
              child: TextField(
                controller: _hospitalCtrl,
                decoration: AppLabeledField.decoration(hint: 'যেমন: রাজশাহী মেডিকেল কলেজ হাসপাতাল (RMCH)'),
              ),
            ),
            const SizedBox(height: 10),
            Text('জায়গার ধরন', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: context.textPrimary)),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: HospitalWayfinderRepository.categoryLabelsBn.entries.map((e) {
                final selected = _category == e.key;
                return ChoiceChip(
                  visualDensity: VisualDensity.compact,
                  selected: selected,
                  selectedColor: const Color(0xFF0284C7),
                  label: Text(
                    e.value,
                    style: TextStyle(
                      fontSize: 11.5,
                      color: selected ? Colors.white : context.textPrimary,
                    ),
                  ),
                  onSelected: (_) => setState(() => _category = e.key),
                );
              }).toList(),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  flex: 2,
                  child: AppLabeledField(
                    label: 'জায়গার / ওয়ার্ডের নাম',
                    child: TextField(
                      controller: _nameCtrl,
                      decoration: AppLabeledField.decoration(hint: 'যেমন: ওয়ার্ড নং ৩০ (মেডিসিন)'),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: AppLabeledField(
                    label: 'ওয়ার্ড নং',
                    child: TextField(
                      controller: _wardNoCtrl,
                      decoration: AppLabeledField.decoration(hint: '৩০'),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: AppLabeledField(
                    label: 'ভবনের নাম',
                    child: TextField(
                      controller: _buildingCtrl,
                      decoration: AppLabeledField.decoration(hint: 'নতুন ভবন'),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: AppLabeledField(
                    label: 'কোন তলা?',
                    child: DropdownButtonFormField<int>(
                      value: _floorNumber,
                      isExpanded: true,
                      decoration: AppLabeledField.decoration(),
                      items: List.generate(
                        _floorLabels.length,
                        (i) => DropdownMenuItem(value: i, child: Text(_floorLabels[i])),
                      ),
                      onChanged: (v) {
                        if (v != null) setState(() => _floorNumber = v);
                      },
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            AppLabeledField(
              label: 'কোন গেট থেকে পথ বলছেন?',
              child: DropdownButtonFormField<String>(
                value: _startGate,
                isExpanded: true,
                decoration: AppLabeledField.decoration(),
                items: HospitalWayfinderRepository.startGates
                    .map((g) => DropdownMenuItem(value: g, child: Text(g)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setState(() => _startGate = v);
                },
              ),
            ),
            const SizedBox(height: 10),
            AppLabeledField(
              label: 'যাওয়ার পথ লিখুন অথবা 🎙️ ভয়েসে বলুন',
              child: TextField(
                controller: _routeCtrl,
                maxLines: 3,
                decoration: AppLabeledField.decoration(
                  hint: 'মেইন গেট দিয়ে ঢুকে ডানে গিয়ে ২ নম্বর সিঁড়ি দিয়ে ৩য় তলায় উঠে বামে গেলেই...',
                  suffixIcon: IconButton(
                    icon: const Icon(Icons.mic_rounded, color: AppColors.accent),
                    onPressed: _dictateRoute,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                OutlinedButton.icon(
                  icon: _isUploading
                      ? const SizedBox(width: 15, height: 15, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.camera_alt_outlined, size: 17),
                  label: const Text('সাইনবোর্ডের ছবি (ঐচ্ছিক)', style: TextStyle(fontSize: 12)),
                  onPressed: _isUploading ? null : _pickPhoto,
                ),
                if (_photoUrl != null) ...[
                  const SizedBox(width: 8),
                  const Icon(Icons.check_circle_rounded, color: AppColors.success),
                ],
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 48,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF0284C7),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: _isSaving ? null : _submit,
                child: _isSaving
                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Text('যাচাইয়ের জন্য পাঠান', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
