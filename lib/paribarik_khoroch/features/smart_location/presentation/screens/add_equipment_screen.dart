import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../models/equipment_inspection_model.dart';
import '../../services/smart_location_service.dart';

/// Full-screen professional Equipment registration & edit form.
class AddEquipmentScreen extends StatefulWidget {
  final EquipmentItemModel? editing;
  const AddEquipmentScreen({super.key, this.editing});

  @override
  State<AddEquipmentScreen> createState() => _AddEquipmentScreenState();
}

class _AddEquipmentScreenState extends State<AddEquipmentScreen> {
  static const _quickNames = ['ব্যাটারি ব্যাংক', 'ট্রান্সফরমার', 'জেনারেটর', 'সার্কিট ব্রেকার', 'ফিডার প্যানেল', 'মিটার', 'UPS / ইনভার্টার'];
  static const _quickCheckPoints = ['ভোল্টেজ', 'কারেন্ট', 'তাপমাত্রা', 'অয়েল লেভেল', 'লুজ কানেকশন', 'ব্যাটারি গ্র্যাভিটি', 'শব্দ / ভাইব্রেশন'];
  static const _cycles = [
    ('daily', 'প্রতিদিন'),
    ('weekly', 'সাপ্তাহিক'),
    ('biweekly', '১৫ দিন'),
    ('monthly', 'মাসিক'),
    ('asNeeded', 'প্রয়োজন অনুযায়ী'),
  ];
  static const _addNewOption = '+ অন্যান্য (নতুন লিখুন)';

  late String _selectedName;
  late final TextEditingController _codeCtrl;
  late final TextEditingController _locCtrl;
  final _customPointCtrl = TextEditingController();

  late String _category;
  late int _totalUnits;
  late String _cycle;
  late List<String> _checkPoints;
  String? _photoPath;

  @override
  void initState() {
    super.initState();
    final e = widget.editing;
    _selectedName = e?.name ?? _quickNames.first;
    _codeCtrl = TextEditingController(text: e?.equipmentCode ?? '');
    _locCtrl = TextEditingController(text: e?.location ?? '');
    _category = e?.category ?? 'Substation';
    _totalUnits = e?.totalUnits ?? 1;
    _cycle = e?.inspectionCycle ?? 'daily';
    _checkPoints = List<String>.from(e?.checkPoints ?? const ['ভোল্টেজ', 'তাপমাত্রা']);
    _photoPath = e?.referencePhotoPath;
  }

  @override
  void dispose() {
    _codeCtrl.dispose();
    _locCtrl.dispose();
    _customPointCtrl.dispose();
    super.dispose();
  }

  Future<void> _promptNewName() async {
    final ctrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('নতুন Equipment-এর নাম লিখুন', style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.bold)),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'যেমন: স্টেপ-ডাউন ট্রান্সফরমার, পাম্প-২', border: OutlineInputBorder(), isDense: true),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('বাতিল')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('যোগ করুন')),
        ],
      ),
    );
    if (ok == true && ctrl.text.trim().isNotEmpty) {
      setState(() => _selectedName = ctrl.text.trim());
    }
  }

  Future<void> _promptNewCategory() async {
    final ctrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('নতুন ক্যাটাগরি লিখুন', style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.bold)),
        content: TextField(controller: ctrl, autofocus: true, decoration: const InputDecoration(hintText: 'যেমন: Solar, HVAC, Cooling', border: OutlineInputBorder(), isDense: true)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('বাতিল')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('যোগ করুন')),
        ],
      ),
    );
    if (ok == true && ctrl.text.trim().isNotEmpty) {
      setState(() => _category = ctrl.text.trim());
    }
  }

  Future<void> _pickPhoto(ImageSource src) async {
    final img = await ImagePicker().pickImage(source: src, imageQuality: 70);
    if (img != null && mounted) setState(() => _photoPath = img.path);
  }

  Future<void> _save() async {
    final name = _selectedName.trim();
    if (name.isEmpty || name == _addNewOption) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Equipment-এর নাম সিলেক্ট করুন।')));
      return;
    }
    final svc = SmartLocationService.instance;
    if (widget.editing == null) {
      await svc.addEquipment(
        name: name,
        category: _category,
        equipmentCode: _codeCtrl.text,
        location: _locCtrl.text,
        totalUnits: _totalUnits,
        inspectionCycle: _cycle,
        checkPoints: _checkPoints,
        referencePhotoPath: _photoPath,
      );
    } else {
      await svc.updateEquipment(
        widget.editing!.copyWith(
          name: name,
          category: _category,
          equipmentCode: _codeCtrl.text.trim(),
          location: _locCtrl.text.trim(),
          totalUnits: _totalUnits,
          inspectionCycle: _cycle,
          checkPoints: _checkPoints,
          referencePhotoPath: _photoPath,
        ),
      );
    }
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final svc = SmartLocationService.instance;
    final savedLocs = svc.savedEquipmentLocations;
    final savedNames = svc.equipments.map((e) => e.name.trim()).where((e) => e.isNotEmpty);
    final nameOptions = <String>{..._quickNames, ...savedNames, _selectedName, _addNewOption}.toList();
    final cats = <String>{...svc.savedEquipmentCategories, _category, _addNewOption}.toList();
    const accent = Color(0xFF00796B);

    return Scaffold(
      backgroundColor: const Color(0xFFF3F6FA),
      appBar: AppBar(
        title: Padding(
          padding: const EdgeInsets.only(right: 44),
          child: Text(widget.editing == null ? 'নতুন Equipment রেজিস্ট্রেশন' : 'Equipment এডিট করুন', style: const TextStyle(fontSize: 15.5)),
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
          decoration: BoxDecoration(color: Colors.white, border: Border(top: BorderSide(color: Colors.grey.shade200))),
          child: FilledButton.icon(
            onPressed: _save,
            style: FilledButton.styleFrom(backgroundColor: accent, padding: const EdgeInsets.symmetric(vertical: 13), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
            icon: const Icon(Icons.check_circle_outline),
            label: Text(widget.editing == null ? 'Equipment সেভ করুন' : 'পরিবর্তন সেভ করুন', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14.5)),
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          // 1. Name Dropdown + Category + Code + Location
          _card(
            title: '১. Equipment-এর পরিচয়',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DropdownButtonFormField<String>(
                  value: nameOptions.contains(_selectedName) ? _selectedName : nameOptions.first,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: 'Equipment-এর নাম *',
                    prefixIcon: const Icon(Icons.precision_manufacturing_outlined, color: accent),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    isDense: true,
                  ),
                  items: nameOptions
                      .map((n) => DropdownMenuItem(
                            value: n,
                            child: Text(
                              n,
                              overflow: TextOverflow.ellipsis,
                              style: n == _addNewOption ? const TextStyle(color: Colors.indigo, fontWeight: FontWeight.bold) : null,
                            ),
                          ))
                      .toList(),
                  onChanged: (v) {
                    if (v == null) return;
                    if (v == _addNewOption) {
                      _promptNewName();
                    } else {
                      setState(() => _selectedName = v);
                    }
                  },
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      flex: 6,
                      child: DropdownButtonFormField<String>(
                        value: cats.contains(_category) ? _category : cats.first,
                        isExpanded: true,
                        decoration: InputDecoration(labelText: 'ক্যাটাগরি', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)), isDense: true),
                        items: cats
                            .map((c) => DropdownMenuItem(
                                  value: c,
                                  child: Text(c, overflow: TextOverflow.ellipsis, style: c == _addNewOption ? const TextStyle(color: Colors.indigo, fontWeight: FontWeight.bold) : null),
                                ))
                            .toList(),
                        onChanged: (v) {
                          if (v == null) return;
                          if (v == _addNewOption) {
                            _promptNewCategory();
                          } else {
                            setState(() => _category = v);
                          }
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      flex: 4,
                      child: TextField(
                        controller: _codeCtrl,
                        decoration: InputDecoration(labelText: 'কোড / ID', hintText: 'TRF-01', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)), isDense: true),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _locCtrl,
                  decoration: InputDecoration(
                    labelText: 'অবস্থান / সাইট / রুম',
                    hintText: 'যেমন: কন্ট্রোল রুম, সাব-স্টেশন ইয়ার্ড',
                    prefixIcon: const Icon(Icons.location_on_outlined, color: accent),
                    suffixIcon: savedLocs.isEmpty
                        ? null
                        : PopupMenuButton<String>(
                            icon: const Icon(Icons.arrow_drop_down),
                            onSelected: (v) => setState(() => _locCtrl.text = v),
                            itemBuilder: (_) => savedLocs.map((l) => PopupMenuItem(value: l, child: Text(l))).toList(),
                          ),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    isDense: true,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // 2. Total Units & Inspection Schedule
          _card(
            title: '২. মোট সংখ্যা ও পরিদর্শনের সময়সূচি',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('মোট ইউনিট / সংখ্যা', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5)),
                        Text('যেমন: ১২টি ব্যাটারি সেল বা ৪টি ব্রেকার', style: TextStyle(fontSize: 11, color: Colors.grey)),
                      ],
                    ),
                    Container(
                      decoration: BoxDecoration(color: accent.withOpacity(0.08), borderRadius: BorderRadius.circular(24)),
                      child: Row(
                        children: [
                          IconButton(icon: Icon(Icons.remove, color: _totalUnits > 1 ? accent : Colors.grey), onPressed: _totalUnits > 1 ? () => setState(() => _totalUnits--) : null),
                          Text('$_totalUnits', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: accent)),
                          IconButton(icon: const Icon(Icons.add, color: accent), onPressed: () => setState(() => _totalUnits++)),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                const Text('পরিদর্শনের বিরতি (Inspection Cycle):', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12.5)),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: _cycles.map((c) {
                    final sel = _cycle == c.$1;
                    return ChoiceChip(
                      label: Text(c.$2, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: sel ? Colors.white : Colors.black87)),
                      selected: sel,
                      selectedColor: accent,
                      visualDensity: VisualDensity.compact,
                      onSelected: (_) => setState(() => _cycle = c.$1),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // 3. Custom Checkpoints / Reading Parameters
          _card(
            title: '৩. পরিদর্শনের চেক পয়েন্ট / রিডিং',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: _quickCheckPoints.map((pt) {
                    final sel = _checkPoints.contains(pt);
                    return FilterChip(
                      label: Text(pt, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: sel ? Colors.white : Colors.black87)),
                      selected: sel,
                      selectedColor: Colors.indigo,
                      checkmarkColor: Colors.white,
                      visualDensity: VisualDensity.compact,
                      onSelected: (v) => setState(() => v ? _checkPoints.add(pt) : _checkPoints.remove(pt)),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _customPointCtrl,
                        decoration: InputDecoration(
                          hintText: 'নিজের চেক পয়েন্ট লিখুন (যেমন: ফ্রিকোয়েন্সি)',
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                          isDense: true,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton.tonal(
                      onPressed: () {
                        final v = _customPointCtrl.text.trim();
                        if (v.isNotEmpty && !_checkPoints.contains(v)) {
                          setState(() {
                            _checkPoints.add(v);
                            _customPointCtrl.clear();
                          });
                        }
                      },
                      child: const Text('+ যোগ'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // 4. Reference Photo
          _card(
            title: '৪. Equipment / নেমপ্লেটের ছবি (ঐচ্ছিক)',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(child: OutlinedButton.icon(onPressed: () => _pickPhoto(ImageSource.camera), icon: const Icon(Icons.camera_alt_outlined, size: 18), label: const Text('ক্যামেরা'))),
                    const SizedBox(width: 10),
                    Expanded(child: OutlinedButton.icon(onPressed: () => _pickPhoto(ImageSource.gallery), icon: const Icon(Icons.photo_library_outlined, size: 18), label: const Text('গ্যালারি'))),
                  ],
                ),
                if (_photoPath != null && File(_photoPath!).existsSync()) ...[
                  const SizedBox(height: 10),
                  ClipRRect(borderRadius: BorderRadius.circular(12), child: Image.file(File(_photoPath!), height: 150, width: double.infinity, fit: BoxFit.cover)),
                ],
              ],
            ),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _card({required String title, required Widget child}) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.grey.shade200)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5, color: Color(0xFF00695C))),
            const SizedBox(height: 10),
            child,
          ],
        ),
      );
}
