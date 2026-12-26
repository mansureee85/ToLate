import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:image_picker/image_picker.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../models/equipment_inspection_model.dart';
import '../../services/smart_location_service.dart';
import 'add_equipment_screen.dart';

class EquipmentInspectionScreen extends StatefulWidget {
  const EquipmentInspectionScreen({super.key});

  @override
  State<EquipmentInspectionScreen> createState() => _EquipmentInspectionScreenState();
}

class _EquipmentInspectionScreenState extends State<EquipmentInspectionScreen> {
  final _service = SmartLocationService.instance;
  final _pdfKey = GlobalKey();
  bool _exporting = false;

  @override
  void initState() {
    super.initState();
    _service.addListener(_refresh);
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _service.removeListener(_refresh);
    super.dispose();
  }

  Future<void> _exportInspectionPdf() async {
    final boundary = _pdfKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
    if (boundary == null) return;
    setState(() => _exporting = true);
    try {
      final img = await boundary.toImage(pixelRatio: 2.0);
      final byteData = await img.toByteData(format: ui.ImageByteFormat.png);
      img.dispose();
      if (byteData == null) return;
      final doc = pw.Document();
      final pdfImg = pw.MemoryImage(byteData.buffer.asUint8List());
      doc.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(16),
          build: (_) => pw.Align(alignment: pw.Alignment.topCenter, child: pw.Image(pdfImg, fit: pw.BoxFit.fitWidth)),
        ),
      );
      final bytes = await doc.save();
      await Printing.sharePdf(bytes: bytes, filename: 'Equipment_Inspection_${DateFormatter.formatShortDate(DateTime.now()).replaceAll(' ', '_')}.pdf');
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  Future<void> _openInspectSheet(EquipmentItemModel eq) async {
    String status = eq.lastStatus == 'faulty' ? 'faulty' : 'ok';
    int checkedUnits = eq.checkedUnits > 0 ? eq.checkedUnits : eq.totalUnits;
    final noteCtrl = TextEditingController(text: eq.lastNote);
    final readingCtrls = {
      for (final pt in eq.checkPoints) pt: TextEditingController(text: eq.lastReadings[pt] ?? ''),
    };
    String? photoPath = eq.lastPhotoPath;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => Padding(
          padding: EdgeInsets.fromLTRB(16, 14, 16, MediaQuery.of(ctx).viewInsets.bottom + 20),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('পরিদর্শন: ${eq.name}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                          Text('${eq.category}${eq.equipmentCode.isNotEmpty ? ' • ${eq.equipmentCode}' : ''}${eq.location.isNotEmpty ? ' • ${eq.location}' : ''}', style: const TextStyle(fontSize: 11.5, color: Colors.grey)),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (eq.totalUnits > 1) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(color: Colors.teal.shade50, borderRadius: BorderRadius.circular(12)),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('পরীক্ষিত ইউনিট (মোট ${eq.totalUnits}টি):', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5)),
                        Row(
                          children: [
                            IconButton(visualDensity: VisualDensity.compact, icon: const Icon(Icons.remove_circle_outline), onPressed: checkedUnits > 0 ? () => setS(() => checkedUnits--) : null),
                            Text('$checkedUnits / ${eq.totalUnits}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF00796B))),
                            IconButton(visualDensity: VisualDensity.compact, icon: const Icon(Icons.add_circle_outline), onPressed: checkedUnits < eq.totalUnits ? () => setS(() => checkedUnits++) : null),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
                Row(
                  children: [
                    Expanded(
                      child: ChoiceChip(
                        label: const Text('ঠিক আছে (OK) ✓', style: TextStyle(fontWeight: FontWeight.bold)),
                        selected: status == 'ok',
                        selectedColor: Colors.green.shade100,
                        onSelected: (_) => setS(() => status = 'ok'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ChoiceChip(
                        label: const Text('সমস্যা আছে (Faulty) ⚠', style: TextStyle(fontWeight: FontWeight.bold)),
                        selected: status == 'faulty',
                        selectedColor: Colors.red.shade100,
                        onSelected: (_) => setS(() => status = 'faulty'),
                      ),
                    ),
                  ],
                ),
                if (readingCtrls.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  const Text('চেক পয়েন্ট রিডিং:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5)),
                  const SizedBox(height: 6),
                  ...readingCtrls.entries.map((entry) => Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: TextField(
                          controller: entry.value,
                          decoration: InputDecoration(labelText: entry.key, hintText: 'রিডিং বা স্ট্যাটাস লিখুন (যেমন: OK / 12.8V)', border: const OutlineInputBorder(), isDense: true),
                        ),
                      )),
                ],
                const SizedBox(height: 6),
                TextField(controller: noteCtrl, maxLines: 2, decoration: const InputDecoration(labelText: 'সার্বিক মন্তব্য', hintText: 'কোনো পর্যবেক্ষণ থাকলে লিখুন', border: OutlineInputBorder(), isDense: true)),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () async {
                          final img = await ImagePicker().pickImage(source: ImageSource.camera, imageQuality: 70);
                          if (img != null) setS(() => photoPath = img.path);
                        },
                        icon: const Icon(Icons.camera_alt_outlined, size: 18),
                        label: const Text('ছবি তুলুন'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () async {
                          final img = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 70);
                          if (img != null) setS(() => photoPath = img.path);
                        },
                        icon: const Icon(Icons.photo_library_outlined, size: 18),
                        label: const Text('গ্যালারি'),
                      ),
                    ),
                  ],
                ),
                if (photoPath != null && File(photoPath!).existsSync()) ...[
                  const SizedBox(height: 8),
                  ClipRRect(borderRadius: BorderRadius.circular(10), child: Image.file(File(photoPath!), height: 130, fit: BoxFit.cover)),
                ],
                const SizedBox(height: 14),
                FilledButton.icon(
                  onPressed: () async {
                    final readings = <String, String>{};
                    for (final e in readingCtrls.entries) {
                      if (e.value.text.trim().isNotEmpty) readings[e.key] = e.value.text.trim();
                    }
                    await _service.recordInspection(
                      equipmentId: eq.id,
                      status: status,
                      checkedUnits: checkedUnits,
                      readings: readings,
                      note: noteCtrl.text,
                      photoPath: photoPath,
                    );
                    if (ctx.mounted) Navigator.pop(ctx);
                  },
                  style: FilledButton.styleFrom(backgroundColor: const Color(0xFF00796B), padding: const EdgeInsets.symmetric(vertical: 12)),
                  icon: const Icon(Icons.check_circle_outline),
                  label: const Text('পরিদর্শন সেভ করুন', style: TextStyle(fontWeight: FontWeight.bold)),
                ),
                if (eq.history.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  Text('পূর্বের পরিদর্শন হিস্ট্রি (${eq.history.length}টি):', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5)),
                  ...eq.history.take(5).map((h) {
                    final dt = DateTime.tryParse(h.dateIso);
                    final dtStr = dt != null ? '${DateFormatter.formatShortDate(dt)} ${TimeOfDay.fromDateTime(dt).format(ctx)}' : h.dateIso;
                    final rStr = h.readings.entries.map((e) => '${e.key}: ${e.value}').join(', ');
                    return ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(h.status == 'ok' ? Icons.check_circle : Icons.warning_amber_rounded, color: h.status == 'ok' ? Colors.green : Colors.red, size: 18),
                      title: Text(rStr.isNotEmpty ? rStr : (h.note.isEmpty ? (h.status == 'ok' ? 'স্বাভাবিক (OK)' : 'ত্রুটিপূর্ণ') : h.note), style: const TextStyle(fontSize: 12)),
                      subtitle: Text('$dtStr • ${h.checkedUnits}টি ইউনিট', style: const TextStyle(fontSize: 10.5)),
                    );
                  }),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final list = _service.equipments;
    final checked = list.where((e) => e.isChecked).length;
    final pending = list.length - checked;
    final faulty = list.where((e) => e.lastStatus == 'faulty').length;

    return Scaffold(
      backgroundColor: const Color(0xFFF3F6FA),
      appBar: AppBar(
        title: const Text('Equipment Inspection', style: TextStyle(fontSize: 15.5)),
        actions: [
          if (list.isNotEmpty) ...[
            IconButton(
              tooltip: 'PDF রিপোর্ট শেয়ার',
              icon: _exporting
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                  : const Icon(Icons.picture_as_pdf_outlined),
              onPressed: _exporting ? null : _exportInspectionPdf,
            ),
            IconButton(
              tooltip: 'নতুন চক্র রিসেট',
              icon: const Icon(Icons.restart_alt),
              onPressed: () => _service.resetAllEquipmentChecks(),
            ),
          ],
          const SizedBox(width: 44),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 8, 14, 10),
          decoration: BoxDecoration(color: Colors.white, border: Border(top: BorderSide(color: Colors.grey.shade200))),
          child: FilledButton.icon(
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AddEquipmentScreen())),
            style: FilledButton.styleFrom(backgroundColor: const Color(0xFF00796B), padding: const EdgeInsets.symmetric(vertical: 13), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
            icon: const Icon(Icons.add_circle_outline),
            label: const Text('নতুন Equipment যোগ করুন', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(14),
        child: RepaintBoundary(
          key: _pdfKey,
          child: Container(
            color: const Color(0xFFF3F6FA),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    _statBox('মোট', '${list.length}', Colors.indigo),
                    const SizedBox(width: 8),
                    _statBox('পরীক্ষিত', '$checked', Colors.green.shade700),
                    const SizedBox(width: 8),
                    _statBox('বাকি', '$pending', Colors.orange.shade800),
                    const SizedBox(width: 8),
                    _statBox('ত্রুটি', '$faulty', Colors.red.shade700),
                  ],
                ),
                const SizedBox(height: 14),
                if (list.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(26),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
                    child: Column(
                      children: [
                        Icon(Icons.precision_manufacturing_outlined, size: 44, color: Colors.teal.shade300),
                        const SizedBox(height: 8),
                        const Text('কোনো Equipment যোগ করা হয়নি', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14.5)),
                        const SizedBox(height: 4),
                        const Text('নিচের বাটনে ট্যাপ করে ব্যাটারি ব্যাংক, ট্রান্সফরমার, জেনারেটর বা ব্রেকার যোগ করুন।', textAlign: TextAlign.center, style: TextStyle(color: Colors.grey, fontSize: 12)),
                      ],
                    ),
                  )
                else
                  ...list.map(_buildEquipmentCard),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEquipmentCard(EquipmentItemModel eq) {
    final c = eq.lastStatus == 'ok' ? Colors.green.shade700 : (eq.lastStatus == 'faulty' ? Colors.red.shade700 : Colors.orange.shade800);
    final label = eq.lastStatus == 'ok' ? 'OK ✓' : (eq.lastStatus == 'faulty' ? 'Faulty ⚠' : 'বাকি');
    final dt = eq.lastInspectedIso != null ? DateTime.tryParse(eq.lastInspectedIso!) : null;
    final ratio = eq.totalUnits > 0 ? (eq.checkedUnits / eq.totalUnits).clamp(0.0, 1.0) : 0.0;

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: BorderSide(color: c.withOpacity(0.32))),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => _openInspectSheet(eq),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(backgroundColor: c.withOpacity(0.12), child: Icon(Icons.precision_manufacturing_rounded, color: c, size: 20)),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(child: Text(eq.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14.5))),
                            if (eq.equipmentCode.isNotEmpty)
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(color: Colors.indigo.shade50, borderRadius: BorderRadius.circular(6)),
                                child: Text(eq.equipmentCode, style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.indigo.shade800)),
                              ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${eq.category} • ${eq.cycleBangla}${eq.location.isNotEmpty ? ' • ${eq.location}' : ''}',
                          style: TextStyle(fontSize: 11, color: Colors.grey.shade700),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(color: c.withOpacity(0.12), borderRadius: BorderRadius.circular(10)),
                    child: Text(label, style: TextStyle(color: c, fontWeight: FontWeight.bold, fontSize: 11)),
                  ),
                ],
              ),
              if (eq.totalUnits > 1) ...[
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(value: ratio, minHeight: 5, backgroundColor: c.withOpacity(0.14), valueColor: AlwaysStoppedAnimation(c)),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text('${eq.checkedUnits}/${eq.totalUnits} ইউনিট', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: c)),
                  ],
                ),
              ],
              if (eq.lastReadings.isNotEmpty || eq.lastNote.isNotEmpty || dt != null) ...[
                const SizedBox(height: 6),
                Text(
                  [
                    if (eq.lastReadings.isNotEmpty) eq.lastReadings.entries.map((e) => '${e.key}: ${e.value}').join(' | '),
                    if (eq.lastNote.isNotEmpty) eq.lastNote,
                    if (dt != null) DateFormatter.formatShortDate(dt),
                  ].join(' • '),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 11, color: Colors.grey.shade800),
                ),
              ],
              const SizedBox(height: 6),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton.icon(
                    onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => AddEquipmentScreen(editing: eq))),
                    icon: const Icon(Icons.edit_outlined, size: 15),
                    label: const Text('এডিট', style: TextStyle(fontSize: 11.5)),
                    style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
                  ),
                  TextButton.icon(
                    onPressed: () => _openInspectSheet(eq),
                    icon: const Icon(Icons.fact_check_outlined, size: 15),
                    label: const Text('পরিদর্শন করুন', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold)),
                    style: TextButton.styleFrom(foregroundColor: const Color(0xFF00796B), visualDensity: VisualDensity.compact),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(Icons.delete_outline, size: 18, color: Colors.redAccent),
                    onPressed: () => _service.deleteEquipment(eq.id),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _statBox(String label, String val, Color c) => Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: c.withOpacity(0.3))),
          child: Column(
            children: [
              Text(val, style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: c)),
              Text(label, style: TextStyle(fontSize: 10.5, color: Colors.grey.shade700, fontWeight: FontWeight.w600)),
            ],
          ),
        ),
      );
}
