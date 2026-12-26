import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:provider/provider.dart';
import '../../../app/app_colors.dart';
import '../../../app/app_text_styles.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/services/phone_ringer_service.dart';
import '../../../core/widgets/app_empty_state.dart';
import '../../../core/widgets/voice_input_sheet.dart';
import '../../../data/models/location_reminder_models.dart';
import '../../../data/repositories/location_reminder_repository.dart';

/// Smart Location-Based Office/Home Checklist Alarms & Mosque Auto-Silent Screen.
class SmartLocationReminderScreen extends StatefulWidget {
  const SmartLocationReminderScreen({super.key});

  @override
  State<SmartLocationReminderScreen> createState() =>
      _SmartLocationReminderScreenState();
}

class _SmartLocationReminderScreenState
    extends State<SmartLocationReminderScreen> with WidgetsBindingObserver {
  bool _hasDndPermission = false;
  bool _isLocating = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _checkDndPermission();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _checkDndPermission();
    }
  }

  Future<void> _checkDndPermission() async {
    final granted = await PhoneRingerService.hasDndPermission();
    if (mounted) {
      setState(() => _hasDndPermission = granted);
    }
  }

  Future<Position?> _acquireCurrentPosition() async {
    setState(() => _isLocating = true);
    try {
      final enabled = await Geolocator.isLocationServiceEnabled();
      if (!enabled) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(context.trRead(
                'ফোনের GPS চালু করুন—লোকেশন সেটিংস ওপেন হচ্ছে...',
                'Turn on GPS — opening location settings...',
              )),
              backgroundColor: AppColors.primary,
            ),
          );
        }
        await Geolocator.openLocationSettings();
        return null;
      }

      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.deniedForever) {
        await Geolocator.openAppSettings();
        return null;
      }
      if (perm == LocationPermission.denied) return null;

      return await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 15),
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(context.trRead(
              'GPS লোকেশন পাওয়া যায়নি। খোলা জায়গায় আবার চেষ্টা করুন।',
              'Could not fetch GPS location. Please try again.',
            )),
            backgroundColor: AppColors.error,
          ),
        );
      }
      return null;
    } finally {
      if (mounted) setState(() => _isLocating = false);
    }
  }

  Future<void> _saveCurrentGpsAsZone(
    LocationZoneType type, {
    LocationZoneModel? existing,
  }) async {
    final nameCtrl = TextEditingController(
      text: existing?.name ??
          (type == LocationZoneType.office
              ? 'আমার অফিস'
              : (type == LocationZoneType.home ? 'আমার বাসা' : 'পাড়ার মসজিদ')),
    );
    double radius = existing?.radiusMeters ?? 60.0;
    String silentMode = existing?.silentMode ?? 'silent';

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(
            existing != null
                ? '${type.labelBn} লোকেশন আপডেট'
                : 'বর্তমান জায়গা ${type.labelBn} হিসেবে সেভ করুন',
            style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: nameCtrl,
                  decoration: InputDecoration(
                    labelText: '${type.labelBn}-এর নাম',
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'জিওফেন্স রেডিয়াস: ${radius.round()} মিটার',
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                ),
                Slider(
                  min: 30,
                  max: 250,
                  divisions: 22,
                  value: radius.clamp(30, 250),
                  label: '${radius.round()} মি.',
                  onChanged: (v) => setDialogState(() => radius = v),
                ),
                if (type == LocationZoneType.mosque) ...[
                  const SizedBox(height: 8),
                  const Text(
                    'মসজিদে ঢুকলে ফোনের মোড:',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                  ),
                  const SizedBox(height: 6),
                  SegmentedButton<String>(
                    segments: const [
                      ButtonSegment(
                        value: 'silent',
                        icon: Icon(Icons.volume_off_rounded, size: 16),
                        label: Text('সাইলেন্ট'),
                      ),
                      ButtonSegment(
                        value: 'vibrate',
                        icon: Icon(Icons.vibration_rounded, size: 16),
                        label: Text('ভাইব্রেট'),
                      ),
                    ],
                    selected: {silentMode},
                    onSelectionChanged: (s) =>
                        setDialogState(() => silentMode = s.first),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('বাতিল'),
            ),
            ElevatedButton.icon(
              icon: const Icon(Icons.my_location_rounded, size: 17),
              label: const Text('GPS নিয়ে সেভ করুন'),
              onPressed: () => Navigator.pop(ctx, true),
            ),
          ],
        ),
      ),
    );

    if (confirmed != true || !mounted) return;
    final pos = await _acquireCurrentPosition();
    if (pos == null || !mounted) return;

    await context.read<LocationReminderRepository>().addOrUpdateZone(
          existingId: existing?.id,
          name: nameCtrl.text.trim().isEmpty ? type.labelBn : nameCtrl.text,
          type: type,
          latitude: pos.latitude,
          longitude: pos.longitude,
          radiusMeters: radius,
          autoSilentEnabled: type == LocationZoneType.mosque,
          silentMode: silentMode,
        );
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '📍 ${nameCtrl.text.trim()} (${radius.round()} মিটার রেডিয়াস) সেভ হয়েছে ও মনিটরিং চালু হয়েছে!',
          ),
          backgroundColor: AppColors.success,
        ),
      );
    }
  }

  /// Parses spoken Bangla/English voice command into a ready-to-save task or zone!
  Future<void> _handleVoiceCommand(LocationZoneType defaultType) async {
    final spoken = await VoiceInputSheet.dictateText(
      context,
      title: context.trRead('ভয়েসে রিমাইন্ডার বলুন', 'Speak Your Reminder'),
      exampleHint: context.trRead(
        'যেমন: অফিসে গিয়ে ৫টি ফাইল চেক করতে হবে প্রতি ১ ঘণ্টা পর পর',
        'e.g. At office check 5 files every 1 hour',
      ),
      fieldHint: 'Bangla/English office or home checklist reminder task',
      samplePhrases: const [
        'অফিসে গিয়ে ৫টি ফাইল সাইন নিতে হবে প্রতি ১ ঘণ্টা পর পর',
        'বাসায় গিয়ে পানির ফিল্টার পরিষ্কার করতে হবে',
        'অফিসে মিটিং নোট পাঠাতে হবে প্রতি ৩০ মিনিট পর পর',
      ],
    );
    if (spoken == null || spoken.trim().isEmpty || !mounted) return;

    final lower = spoken.toLowerCase();
    LocationZoneType detectedType = defaultType;
    if (lower.contains('অফিস') || lower.contains('office')) {
      detectedType = LocationZoneType.office;
    } else if (lower.contains('বাসা') ||
        lower.contains('বাড়ি') ||
        lower.contains('home')) {
      detectedType = LocationZoneType.home;
    } else if (lower.contains('মসজিদ') || lower.contains('mosque')) {
      await _saveCurrentGpsAsZone(LocationZoneType.mosque);
      return;
    }

    // Detect quantity (Bangla or English digits before টি/টা/ফাইল/কাজ/পাতা)
    int qty = 1;
    final normalizedDigits = spoken
        .replaceAll('০', '0')
        .replaceAll('১', '1')
        .replaceAll('২', '2')
        .replaceAll('৩', '3')
        .replaceAll('৪', '4')
        .replaceAll('৫', '5')
        .replaceAll('৬', '6')
        .replaceAll('৭', '7')
        .replaceAll('৮', '8')
        .replaceAll('৯', '9');

    int intervalMin = 60;
    if (normalizedDigits.contains('30 মিনিট') ||
        normalizedDigits.contains('30 min') ||
        spoken.contains('আধা ঘণ্টা')) {
      intervalMin = 30;
    } else if (normalizedDigits.contains('2 ঘণ্টা') ||
        normalizedDigits.contains('2 hour')) {
      intervalMin = 120;
    }

    final qtyMatch = RegExp(r'(\d+)\s*(টি|টা|ফাইল|কাজ|পাতা|file|task|item)', caseSensitive: false)
        .firstMatch(normalizedDigits);
    if (qtyMatch != null) {
      qty = (int.tryParse(qtyMatch.group(1) ?? '1') ?? 1).clamp(1, 999);
    }

    _openAddTaskDialog(
      detectedType,
      initialTitle: spoken.trim(),
      initialQuantity: qty,
      initialIntervalMinutes: intervalMin,
    );
  }

  void _openAddTaskDialog(
    LocationZoneType defaultType, {
    String initialTitle = '',
    int initialQuantity = 1,
    int initialIntervalMinutes = 60,
  }) {
    final titleCtrl = TextEditingController(text: initialTitle);
    final noteCtrl = TextEditingController();
    LocationZoneType selectedType =
        defaultType == LocationZoneType.mosque ? LocationZoneType.office : defaultType;
    int targetQty = initialQuantity.clamp(1, 999);
    int intervalMin = initialIntervalMinutes;
    bool isUrgent = false;

    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final bottomInset = MediaQuery.of(ctx).viewInsets.bottom;
          return SafeArea(
            child: Padding(
              padding: EdgeInsets.fromLTRB(20, 12, 20, bottomInset + 18),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 42,
                        height: 4,
                        decoration: BoxDecoration(
                          color: Colors.grey.shade300,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: AppColors.primaryLight,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            selectedType == LocationZoneType.office
                                ? Icons.work_rounded
                                : Icons.home_rounded,
                            color: AppColors.primary,
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${selectedType.labelBn}-এর নতুন কাজ যোগ',
                                style: const TextStyle(
                                  fontSize: 16.5,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF0F172A),
                                ),
                              ),
                              const Text(
                                'লোকেশনে পৌঁছালেই অটো অ্যালার্ম চালু হবে',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close_rounded, color: AppColors.textMuted),
                          onPressed: () => Navigator.pop(ctx),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    SegmentedButton<LocationZoneType>(
                      segments: const [
                        ButtonSegment(
                          value: LocationZoneType.office,
                          icon: Icon(Icons.work_outline_rounded, size: 16),
                          label: Text('অফিস'),
                        ),
                        ButtonSegment(
                          value: LocationZoneType.home,
                          icon: Icon(Icons.home_outlined, size: 16),
                          label: Text('বাসা'),
                        ),
                      ],
                      selected: {selectedType},
                      onSelectionChanged: (s) =>
                          setSheetState(() => selectedType = s.first),
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'কাজের বিবরণ',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: titleCtrl,
                      maxLines: 2,
                      minLines: 1,
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: const Color(0xFFF8FAFC),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(13),
                          borderSide: const BorderSide(color: Color(0xFF94A3B8), width: 1.3),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(13),
                          borderSide: const BorderSide(color: AppColors.primary, width: 2),
                        ),
                        suffixIcon: IconButton(
                          icon: const Icon(Icons.mic_rounded, color: AppColors.accent),
                          tooltip: 'ভয়েসে বলুন',
                          onPressed: () async {
                            final text = await VoiceInputSheet.dictateText(
                              ctx,
                              title: 'কাজের নাম বলুন',
                              exampleHint: 'কী কাজ করতে হবে বলুন',
                              fieldHint: 'Reminder task title',
                            );
                            if (text != null && text.isNotEmpty) {
                              titleCtrl.text = text;
                            }
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    // Crisp Stepper Card for Work Quantity
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.format_list_numbered_rounded,
                              size: 20, color: AppColors.primary),
                          const SizedBox(width: 10),
                          const Expanded(
                            child: Text(
                              'কাজের পরিমাণ',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 14,
                                color: Color(0xFF0F172A),
                              ),
                            ),
                          ),
                          InkWell(
                            borderRadius: BorderRadius.circular(10),
                            onTap: targetQty > 1
                                ? () => setSheetState(() => targetQty--)
                                : null,
                            child: Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: targetQty > 1
                                    ? AppColors.error.withValues(alpha: 0.1)
                                    : Colors.grey.shade200,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Icon(
                                Icons.remove_rounded,
                                size: 20,
                                color: targetQty > 1 ? AppColors.error : Colors.grey,
                              ),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                            child: Text(
                              '$targetQty',
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w900,
                                color: Color(0xFF0F172A),
                              ),
                            ),
                          ),
                          InkWell(
                            borderRadius: BorderRadius.circular(10),
                            onTap: () => setSheetState(() => targetQty++),
                            child: Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: AppColors.primaryLight,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Icon(
                                Icons.add_rounded,
                                size: 20,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'অ্যালার্মের বিরতি',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: [
                        ChoiceChip(
                          label: const Text('৩০ মিনিট'),
                          selected: intervalMin == 30,
                          onSelected: (_) => setSheetState(() => intervalMin = 30),
                        ),
                        ChoiceChip(
                          label: const Text('প্রতি ১ ঘণ্টা'),
                          selected: intervalMin == 60,
                          onSelected: (_) => setSheetState(() => intervalMin = 60),
                        ),
                        ChoiceChip(
                          label: const Text('প্রতি ২ ঘণ্টা'),
                          selected: intervalMin == 120,
                          onSelected: (_) => setSheetState(() => intervalMin = 120),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      activeThumbColor: AppColors.error,
                      title: const Text(
                        'জরুরি কাজ (Urgent)',
                        style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
                      ),
                      value: isUrgent,
                      onChanged: (v) => setSheetState(() => isUrgent = v),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      height: 48,
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(13),
                          ),
                        ),
                        icon: const Icon(Icons.check_circle_outline_rounded, size: 20),
                        label: const Text(
                          'রিমাইন্ডার সেভ করুন',
                          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                        ),
                        onPressed: () async {
                          if (titleCtrl.text.trim().isEmpty) return;
                          await context.read<LocationReminderRepository>().addTask(
                                zoneType: selectedType,
                                title: titleCtrl.text,
                                note: noteCtrl.text,
                                targetQuantity: targetQty,
                                repeatIntervalMinutes: intervalMin,
                                isUrgent: isUrgent,
                              );
                          if (ctx.mounted) Navigator.pop(ctx);
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  void _showCompletedHistorySheet(LocationReminderRepository repo) {
    final completed = repo.completedTasks;
    showModalBottomSheet(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'সম্পন্ন কাজের তালিকা (${completed.length})',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 12),
              if (completed.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 24),
                  child: Center(child: Text('এখনো কোনো কাজ সম্পন্ন হয়নি।')),
                )
              else
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 360),
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: completed.length,
                    itemBuilder: (_, idx) {
                      final t = completed[idx];
                      return ListTile(
                        dense: true,
                        leading: const Icon(Icons.check_circle, color: AppColors.success),
                        title: Text(
                          t.title,
                          style: const TextStyle(decoration: TextDecoration.lineThrough),
                        ),
                        subtitle: Text('${t.zoneType.labelBn} • ${t.completedQuantity}/${t.targetQuantity}'),
                        trailing: IconButton(
                          icon: const Icon(Icons.undo_rounded, size: 19),
                          tooltip: 'পুনরায় চালু করুন',
                          onPressed: () {
                            repo.toggleTaskCompleted(t.id);
                            Navigator.pop(ctx);
                          },
                        ),
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final repo = context.watch<LocationReminderRepository>();

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        backgroundColor: const Color(0xFFF6F8FA),
        appBar: AppBar(
          title: Text(context.tr('লোকেশন রিমাইন্ডার ও সাইলেন্ট', 'Location Reminders')),
          actions: [
            IconButton(
              icon: const Icon(Icons.history_rounded),
              tooltip: 'সম্পন্ন কাজসমূহ',
              onPressed: () => _showCompletedHistorySheet(repo),
            ),
            IconButton(
              icon: _isLocating
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.my_location_rounded),
              tooltip: 'এখনই লোকেশন চেক করুন',
              onPressed: _isLocating
                  ? null
                  : () async {
                      final pos = await _acquireCurrentPosition();
                      if (pos != null && context.mounted) {
                        await repo.checkLocationNow();
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('📍 GPS লোকেশন আপডেট ও চেক সম্পন্ন হয়েছে!'),
                              duration: Duration(seconds: 2),
                            ),
                          );
                        }
                      }
                    },
            ),
          ],
          bottom: const TabBar(
            labelColor: AppColors.primary,
            indicatorColor: AppColors.primary,
            tabs: [
              Tab(icon: Icon(Icons.work_outline_rounded, size: 18), text: 'অফিস'),
              Tab(icon: Icon(Icons.home_outlined, size: 18), text: 'বাসা'),
              Tab(icon: Icon(Icons.mosque_outlined, size: 18), text: 'মসজিদ'),
            ],
          ),
        ),
        body: Column(
          children: [
            // Live Geofence Status + 1-Tap Voice Command Strip
            Container(
              color: Colors.white,
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
              child: Column(
                children: [
                  Row(
                    children: [
                      Icon(
                        repo.mosqueSilentActive
                            ? Icons.volume_off_rounded
                            : (repo.isMonitoring
                                ? Icons.radar_rounded
                                : Icons.location_off_outlined),
                        color: repo.mosqueSilentActive
                            ? Colors.indigo
                            : (repo.isMonitoring ? AppColors.success : AppColors.textMuted),
                        size: 22,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              repo.mosqueSilentActive
                                  ? '🕌 মসজিদ অটো-সাইলেন্ট চালু আছে'
                                  : (repo.isMonitoring
                                      ? 'লাইভ GPS জিওফেন্সিং সক্রিয়'
                                      : 'লোকেশন মনিটরিং বন্ধ আছে'),
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                              ),
                            ),
                            Text(
                              repo.isMonitoring
                                  ? 'নির্ধারিত এরিয়ায় ঢুকলেই অ্যালার্ম / সাইলেন্ট স্বয়ংক্রিয় কাজ করবে'
                                  : 'অটো-অ্যালার্ম ও মসজিদ সাইলেন্টের জন্য চালু করুন',
                              style: AppTextStyles.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      Switch(
                        activeThumbColor: AppColors.primary,
                        value: repo.isMonitoring,
                        onChanged: (val) async {
                          if (val) {
                            final ok = await repo.startMonitoring();
                            if (!ok && context.mounted) {
                              await Geolocator.openLocationSettings();
                            }
                          } else {
                            await repo.stopMonitoring();
                          }
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.accent,
                        padding: const EdgeInsets.symmetric(vertical: 10),
                      ),
                      icon: const Icon(Icons.mic_rounded, size: 18),
                      label: const Text(
                        'ভয়েস দিয়ে রিমাইন্ডার বা জোন সেট করুন',
                        style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                      ),
                      onPressed: () => _handleVoiceCommand(LocationZoneType.office),
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: TabBarView(
                children: [
                  _buildChecklistZoneTab(repo, LocationZoneType.office),
                  _buildChecklistZoneTab(repo, LocationZoneType.home),
                  _buildMosqueSilentTab(repo),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildChecklistZoneTab(
    LocationReminderRepository repo,
    LocationZoneType type,
  ) {
    final zones = repo.zonesByType(type);
    final zone = zones.isNotEmpty ? zones.first : null;
    final tasks = repo.pendingTasksByType(type);
    final dist = zone != null ? repo.distanceToZone(zone) : null;

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        // Zone GPS Card
        Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: AppColors.primaryLight,
                      child: Icon(
                        type == LocationZoneType.office
                            ? Icons.work_rounded
                            : Icons.home_rounded,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            zone?.name ?? '${type.labelBn}-এর লোকেশন সেট করা নেই',
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 14.5,
                            ),
                          ),
                          Text(
                            zone == null
                                ? '${type.labelBn}-এ দাঁড়িয়ে বর্তমান GPS লোকেশন সেভ করুন'
                                : (zone.isCurrentlyInside
                                    ? '✅ আপনি এখন ${type.labelBn}-এর ভেতরে আছেন (${zone.radiusMeters.round()} মি.)'
                                    : (dist != null
                                        ? '📍 ${dist < 1000 ? "${dist.round()} মিটার" : "${(dist / 1000).toStringAsFixed(1)} কি.মি."} দূরে • রেডিয়াস ${zone.radiusMeters.round()} মি.'
                                        : 'রেডিয়াস: ${zone.radiusMeters.round()} মিটার')),
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: (zone?.isCurrentlyInside ?? false)
                                  ? AppColors.success
                                  : AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        icon: const Icon(Icons.add_location_alt_rounded, size: 17),
                        label: Text(
                          zone == null
                              ? 'বর্তমান লোকেশন সেভ'
                              : 'লোকেশন আপডেট',
                          style: const TextStyle(fontSize: 12.5),
                        ),
                        onPressed: () =>
                            _saveCurrentGpsAsZone(type, existing: zone),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ElevatedButton.icon(
                        icon: const Icon(Icons.add_task_rounded, size: 17),
                        label: const Text(
                          'নতুন কাজ যোগ',
                          style: TextStyle(fontSize: 12.5),
                        ),
                        onPressed: () => _openAddTaskDialog(type),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),

        // Tasks List
        if (tasks.isEmpty)
          AppEmptyState(
            icon: Icons.checklist_rounded,
            title: '${type.labelBn}-এর কোনো বাকি কাজ নেই',
            message:
                'নতুন কাজ যোগ করুন—${type.labelBn}-এ পৌঁছালেই প্রতি ১ ঘণ্টা পর পর অ্যালার্ম দিয়ে মনে করিয়ে দেবে!',
          )
        else
          ...tasks.map((task) => _buildTaskCard(repo, task)),
      ],
    );
  }

  Widget _buildTaskCard(
    LocationReminderRepository repo,
    LocationTaskModel task,
  ) {
    final isSnoozed =
        task.snoozedUntil != null && DateTime.now().isBefore(task.snoozedUntil!);

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Checkbox(
                  value: task.isCompleted,
                  activeColor: AppColors.primary,
                  onChanged: (_) => repo.toggleTaskCompleted(task.id),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                task.title,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14.5,
                                ),
                              ),
                            ),
                            if (task.isUrgent)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: AppColors.error.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: const Text(
                                  'জরুরি',
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.error,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        if (task.note != null && task.note!.isNotEmpty) ...[
                          const SizedBox(height: 3),
                          Text(task.note!, style: AppTextStyles.bodySmall),
                        ],
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          children: [
                            _miniTag(
                              Icons.alarm_rounded,
                              'প্রতি ${task.repeatIntervalMinutes} মি.',
                              AppColors.primary,
                            ),
                            if (isSnoozed)
                              _miniTag(
                                Icons.snooze_rounded,
                                'স্নুজ চালু',
                                Colors.orange.shade800,
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            // Progress bar
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: task.progress,
                minHeight: 6,
                backgroundColor: Colors.grey.shade200,
                valueColor: const AlwaysStoppedAnimation<Color>(AppColors.primary),
              ),
            ),
            const SizedBox(height: 8),
            // Quantity Controls: Both Completed (+/-) AND Total Target (+/-)
            Wrap(
              spacing: 8,
              runSpacing: 6,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('সম্পন্ন: ', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                    _qtyBtn(Icons.remove, () => repo.adjustCompletedQuantity(task.id, -1)),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: Text(
                        '${task.completedQuantity}/${task.targetQuantity}',
                        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
                      ),
                    ),
                    _qtyBtn(Icons.add, () => repo.adjustCompletedQuantity(task.id, 1)),
                  ],
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('পরিমাণ: ', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                    _qtyBtn(Icons.remove, () => repo.adjustTargetQuantity(task.id, -1)),
                    const SizedBox(width: 4),
                    _qtyBtn(Icons.add, () => repo.adjustTargetQuantity(task.id, 1)),
                  ],
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextButton.icon(
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      icon: const Icon(Icons.snooze_rounded, size: 16),
                      label: const Text('১ ঘণ্টা স্নুজ', style: TextStyle(fontSize: 11.5)),
                      onPressed: () {
                        repo.snoozeTask(task.id, minutes: 60);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('⏰ ১ ঘণ্টার জন্য স্নুজ করা হয়েছে।')),
                        );
                      },
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(Icons.delete_outline_rounded, color: AppColors.error, size: 19),
                      onPressed: () => repo.deleteTask(task.id),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMosqueSilentTab(LocationReminderRepository repo) {
    final mosques = repo.zonesByType(LocationZoneType.mosque);

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        if (!_hasDndPermission)
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.amber.shade50,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.amber.shade300),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.notifications_paused_rounded, color: Colors.amber),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'অটো-সাইলেন্ট অনুমতি প্রয়োজন (Do Not Disturb)',
                        style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                const Text(
                  'মসজিদে ঢুকলে ফোন অটো সাইলেন্ট এবং বের হলে নরমাল করতে একবার "ToLate"-এর Do Not Disturb পারমিশন চালু করুন।',
                  style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                ),
                const SizedBox(height: 10),
                ElevatedButton.icon(
                  icon: const Icon(Icons.settings_rounded, size: 17),
                  label: const Text('অনুমতি চালু করুন'),
                  onPressed: () => PhoneRingerService.openDndSettings(),
                ),
              ],
            ),
          ),

        Row(
          children: [
            Expanded(
              child: ElevatedButton.icon(
                icon: const Icon(Icons.add_location_alt_rounded, size: 18),
                label: const Text('বর্তমান জায়গা মসজিদ সেভ করুন'),
                onPressed: () => _saveCurrentGpsAsZone(LocationZoneType.mosque),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                icon: const Icon(Icons.volume_off_rounded, size: 17),
                label: const Text('টেস্ট সাইলেন্ট', style: TextStyle(fontSize: 12)),
                onPressed: () async {
                  final res = await PhoneRingerService.setRingerMode('silent');
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          res == 'silent'
                              ? '🔇 ফোন সাইলেন্ট মোডে গেছে!'
                              : '📳 ভাইব্রেট মোডে গেছে (পূর্ণ সাইলেন্টের জন্য DND অনুমতি দিন)',
                        ),
                      ),
                    );
                  }
                },
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton.icon(
                icon: const Icon(Icons.volume_up_rounded, size: 17),
                label: const Text('নরমাল রিং', style: TextStyle(fontSize: 12)),
                onPressed: () async {
                  await PhoneRingerService.setRingerMode('normal');
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('🔊 ফোন নরমাল রিং মোডে ফিরেছে!')),
                    );
                  }
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        if (mosques.isEmpty)
          const AppEmptyState(
            icon: Icons.mosque_outlined,
            title: 'কোনো মসজিদের লোকেশন সেভ করা নেই',
            message:
                'মসজিদে গিয়ে ১-ট্যাপে লোকেশন সেভ করুন—এরপর ওই এরিয়ায় ঢুকলেই ফোন অটো সাইলেন্ট হবে ও বের হলে নরমাল হয়ে যাবে!',
          )
        else
          ...mosques.map((m) {
            final dist = repo.distanceToZone(m);
            return Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        CircleAvatar(
                          backgroundColor: m.isCurrentlyInside
                              ? Colors.indigo.shade100
                              : AppColors.primaryLight,
                          child: Icon(
                            Icons.mosque_rounded,
                            color: m.isCurrentlyInside ? Colors.indigo : AppColors.primary,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                m.name,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 14.5,
                                ),
                              ),
                              Text(
                                m.isCurrentlyInside
                                    ? '🔇 ভেতরে আছেন — অটো-সাইলেন্ট সক্রিয়'
                                    : (dist != null
                                        ? '📍 ${dist < 1000 ? "${dist.round()} মিটার" : "${(dist / 1000).toStringAsFixed(1)} কি.মি."} দূরে • রেডিয়াস ${m.radiusMeters.round()} মি.'
                                        : 'রেডিয়াস: ${m.radiusMeters.round()} মিটার'),
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: m.isCurrentlyInside
                                      ? Colors.indigo
                                      : AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Switch(
                          activeThumbColor: AppColors.primary,
                          value: m.isActive,
                          onChanged: (_) => repo.toggleZoneActive(m.id),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        ChoiceChip(
                          label: const Text('সাইলেন্ট', style: TextStyle(fontSize: 12)),
                          selected: m.silentMode == 'silent',
                          onSelected: (_) => repo.updateZoneSilentMode(m.id, 'silent'),
                        ),
                        const SizedBox(width: 8),
                        ChoiceChip(
                          label: const Text('ভাইব্রেট', style: TextStyle(fontSize: 12)),
                          selected: m.silentMode == 'vibrate',
                          onSelected: (_) => repo.updateZoneSilentMode(m.id, 'vibrate'),
                        ),
                        const Spacer(),
                        IconButton(
                          icon: const Icon(Icons.edit_location_alt_outlined, size: 20),
                          tooltip: 'লোকেশন আপডেট',
                          onPressed: () => _saveCurrentGpsAsZone(
                            LocationZoneType.mosque,
                            existing: m,
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete_outline_rounded, color: AppColors.error, size: 20),
                          tooltip: 'মুছে ফেলুন',
                          onPressed: () => repo.deleteZone(m.id),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          }),
      ],
    );
  }

  Widget _qtyBtn(IconData icon, VoidCallback onTap) {
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: AppColors.surfaceVariant,
          borderRadius: BorderRadius.circular(7),
          border: Border.all(color: AppColors.border),
        ),
        child: Icon(icon, size: 16, color: AppColors.primary),
      ),
    );
  }

  Widget _miniTag(IconData icon, String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
