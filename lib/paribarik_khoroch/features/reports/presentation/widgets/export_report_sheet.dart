import 'dart:io';
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../shared/controllers/finance_provider.dart';
import '../../../permissions/presentation/widgets/office_access_guard.dart';
import '../../services/excel_report_generator.dart';
import '../../services/pdf_report_generator.dart';
import '../../services/report_export_filter.dart';

class ExportReportSheet extends StatefulWidget {
  final bool isExcel;
  const ExportReportSheet({super.key, required this.isExcel});

  static void show(BuildContext context, {required bool isExcel}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(18))),
      builder: (_) => ExportReportSheet(isExcel: isExcel),
    );
  }

  @override
  State<ExportReportSheet> createState() => _ExportReportSheetState();
}

class _ExportReportSheetState extends State<ExportReportSheet> {
  ReportPeriod _period = ReportPeriod.selectedMonth;
  ReportScope _scope = ReportScope.all;
  String _person = 'Family';
  DateTime _customStart = DateTime.now().subtract(const Duration(days: 30));
  DateTime _customEnd = DateTime.now();
  bool _busy = false;

  @override
  Widget build(BuildContext context) {
    final finance = context.watch<FinanceProvider>();
    final hasOffice = OfficeAccessGuard.hasOfficeAccess(context);
    final data = ReportExportFilter.build(
      allTransactions: finance.getAllTransactions(),
      selectedDate: finance.selectedDate,
      period: _period,
      scope: _scope,
      hasOfficeAccess: hasOffice,
      personName: _person,
      customStart: _customStart,
      customEnd: _customEnd,
    );

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(widget.isExcel ? 'Excel রিপোর্ট ডাউনলোড' : 'PDF রিপোর্ট ডাউনলোড', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              const Text('১. সময়কাল বেছে নিন:', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
              const SizedBox(height: 6),
              Wrap(spacing: 6, runSpacing: 4, children: [
                _pChip('নির্বাচিত মাস', ReportPeriod.selectedMonth),
                _pChip('গত ৩ মাস', ReportPeriod.last3Months),
                _pChip('গত ৬ মাস', ReportPeriod.last6Months),
                _pChip('পুরো বছর (${finance.selectedDate.year})', ReportPeriod.fullYear),
                _pChip('নিজের তারিখ', ReportPeriod.custom),
              ]),
              if (_period == ReportPeriod.custom) ...[
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  icon: const Icon(Icons.date_range, size: 18),
                  label: Text('${DateFormatter.formatShortDate(_customStart)} ➔ ${DateFormatter.formatShortDate(_customEnd)}'),
                  onPressed: _pickRange,
                ),
              ],
              const SizedBox(height: 12),
              const Text('২. কোন রিপোর্ট নেবেন?', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
              const SizedBox(height: 6),
              Wrap(spacing: 6, runSpacing: 4, children: [
                _sChip('সব হিসাব', ReportScope.all),
                if (hasOffice) _sChip('শুধু অফিস খরচ', ReportScope.officeOnly),
                _sChip('পারিবারিক ও ব্যক্তিগত', ReportScope.familyPersonal),
                _sChip('নির্দিষ্ট ব্যক্তি', ReportScope.personWise),
                _sChip('শুধু আয়', ReportScope.incomeOnly),
              ]),
              if (_scope == ReportScope.personWise) ...[
                const SizedBox(height: 8),
                Builder(builder: (_) {
                  final peopleList = <String>{
                    'Family',
                    ...finance.familyMembers.map((m) => m.name),
                  }.toList();
                  final safePerson = peopleList.contains(_person) ? _person : peopleList.first;
                  return DropdownButtonFormField<String>(
                    initialValue: safePerson,
                    decoration: const InputDecoration(labelText: 'ব্যক্তি সিলেক্ট করুন', isDense: true),
                    items: peopleList.map((p) => DropdownMenuItem(value: p, child: Text(p))).toList(),
                    onChanged: (v) => setState(() => _person = v ?? 'Family'),
                  );
                }),
              ],
              const SizedBox(height: 12),
              Text('পাওয়া গেছে: ${data.transactions.length}টি লেনদেন', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
              const SizedBox(height: 12),
              FilledButton.icon(
                style: FilledButton.styleFrom(backgroundColor: widget.isExcel ? Colors.green.shade700 : Colors.red.shade700, padding: const EdgeInsets.symmetric(vertical: 12)),
                icon: Icon(widget.isExcel ? Icons.table_chart : Icons.picture_as_pdf, size: 18),
                label: Text(_busy ? 'তৈরি হচ্ছে...' : (widget.isExcel ? 'Excel (.xlsx) সেভ করুন' : 'PDF ডাউনলোড / শেয়ার করুন')),
                onPressed: _busy ? null : () => _export(data),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _pChip(String label, ReportPeriod p) => ChoiceChip(label: Text(label, style: const TextStyle(fontSize: 12)), selected: _period == p, onSelected: (_) => setState(() => _period = p));
  Widget _sChip(String label, ReportScope s) => ChoiceChip(label: Text(label, style: const TextStyle(fontSize: 12)), selected: _scope == s, onSelected: (_) => setState(() => _scope = s));

  Future<void> _pickRange() async {
    final res = await showDateRangePicker(context: context, firstDate: DateTime(2020), lastDate: DateTime.now().add(const Duration(days: 365)), initialDateRange: DateTimeRange(start: _customStart, end: _customEnd));
    if (res != null) setState(() { _customStart = res.start; _customEnd = res.end; });
  }

  Future<void> _export(FilteredReportData data) async {
    setState(() => _busy = true);
    try {
      if (!widget.isExcel) {
        final bytes = await PdfReportGenerator.generateMonthlyReport(monthKey: data.periodLabel, totalIncome: data.totalIncome, totalExpense: data.totalExpense, netBalance: data.netBalance, transactions: data.transactions);
        if (mounted) Navigator.pop(context);
        await PdfReportGenerator.shareOrPrintPdf(bytes, 'report_${data.fileTag}.pdf');
      } else {
        final bytes = ExcelReportGenerator.generateMonthlyWorkbook(monthKey: data.periodLabel, totalIncome: data.totalIncome, totalExpense: data.totalExpense, transactions: data.transactions);
        if (bytes != null) await _saveExcel(bytes, 'report_${data.fileTag}.xlsx');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _saveExcel(Uint8List bytes, String fileName) async {
    final saved = await FilePicker.saveFile(dialogTitle: 'Excel রিপোর্ট সেভ করুন', fileName: fileName, type: FileType.custom, allowedExtensions: ['xlsx'], bytes: bytes);
    if (saved == null) {
      final dir = await getApplicationDocumentsDirectory();
      await File('${dir.path}/$fileName').writeAsBytes(bytes);
    }
    if (mounted) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Excel সেভ হয়েছে: $fileName')));
    }
  }
}
