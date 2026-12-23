import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../core/constants/brand_colors.dart';
import '../../../../shared/controllers/finance_provider.dart';
import '../../domain/models/monthly_budget_model.dart';

class MonthlyBudgetSetupScreen extends StatefulWidget {
  const MonthlyBudgetSetupScreen({super.key});

  @override
  State<MonthlyBudgetSetupScreen> createState() => _MonthlyBudgetSetupScreenState();
}

class _MonthlyBudgetSetupScreenState extends State<MonthlyBudgetSetupScreen> {
  final _incomeController = TextEditingController();
  final _fixedController = TextEditingController();
  final _megaBazarController = TextEditingController();
  final _variableBudgetController = TextEditingController();

  bool _alertEnabled = true;
  double _warningPercent = 80.0;

  @override
  void initState() {
    super.initState();
    final finance = context.read<FinanceProvider>();
    final b = finance.currentBudget;

    _incomeController.text = b.expectedIncome > 0
        ? b.expectedIncome.toStringAsFixed(0)
        : (finance.thisMonthIncome > 0 ? finance.thisMonthIncome.toStringAsFixed(0) : '');

    _fixedController.text = b.fixedCommitments > 0 ? b.fixedCommitments.toStringAsFixed(0) : '';
    _megaBazarController.text = b.monthlyMegaBazarBudget > 0 ? b.monthlyMegaBazarBudget.toStringAsFixed(0) : '';
    _variableBudgetController.text =
        b.regularDailyExpenseBudget > 0 ? b.regularDailyExpenseBudget.toStringAsFixed(0) : '';

    _alertEnabled = b.alertEnabled;
    _warningPercent = b.warningThresholdPercent;

    _recalculateVariableBudget();
  }

  void _recalculateVariableBudget() {
    final income = double.tryParse(_incomeController.text.trim()) ?? 0.0;
    final fixed = double.tryParse(_fixedController.text.trim()) ?? 0.0;
    final mega = double.tryParse(_megaBazarController.text.trim()) ?? 0.0;

    if (_variableBudgetController.text.isEmpty && income > 0) {
      final remainingForDaily = (income - fixed - mega);
      if (remainingForDaily > 0) {
        _variableBudgetController.text = remainingForDaily.toStringAsFixed(0);
      }
    }
  }

  @override
  void dispose() {
    _incomeController.dispose();
    _fixedController.dispose();
    _megaBazarController.dispose();
    _variableBudgetController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final finance = context.read<FinanceProvider>();
    final income = double.tryParse(_incomeController.text.trim()) ?? 0.0;
    final fixed = double.tryParse(_fixedController.text.trim()) ?? 0.0;
    final mega = double.tryParse(_megaBazarController.text.trim()) ?? 0.0;
    var dailyBudget = double.tryParse(_variableBudgetController.text.trim()) ?? 0.0;

    if (dailyBudget <= 0 && income > 0) {
      dailyBudget = (income - fixed - mega);
    }

    final newBudget = MonthlyBudgetModel(
      monthKey: finance.currentMonthKey,
      expectedIncome: income,
      fixedCommitments: fixed,
      monthlyMegaBazarBudget: mega,
      regularDailyExpenseBudget: dailyBudget > 0 ? dailyBudget : 0.0,
      alertEnabled: _alertEnabled,
      warningThresholdPercent: _warningPercent,
    );

    await finance.updateBudget(newBudget);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('মাসিক বাজেট সফলভাবে সেট করা হয়েছে!'),
          backgroundColor: Color(0xFF15803D),
        ),
      );
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final finance = context.watch<FinanceProvider>();

    return Scaffold(
      appBar: AppBar(
        title: Text('বাজেট গার্ড ও ব্যালেন্স প্ল্যান (${finance.currentMonthKey})'),
        backgroundColor: BrandColors.primary,
        foregroundColor: Colors.white,
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: FilledButton(
            onPressed: _save,
            style: FilledButton.styleFrom(
              backgroundColor: BrandColors.primary,
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
            child: const Text('বাজেট সংরক্ষণ করুন (Save Plan)', style: TextStyle(fontSize: 16)),
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Helpful Guide Box
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFEFF6FF),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFBFDBFE)),
            ),
            child: const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.shield_outlined, color: Color(0xFF2563EB), size: 24),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'মাসিক বাজেট সেট করলে অ্যাপ প্রতিদিনের নিরাপদ খরচ হিসাব রাখবে এবং মাসের ২০ তারিখের আগেই টাকা শেষ হয়ে যাওয়া বা ধার করার ঝুঁকি থাকলে আপনাকে অ্যালার্ম দিবে।',
                    style: TextStyle(fontSize: 13, color: Color(0xFF1E3A8A), height: 1.4),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          // 1. Expected Income
          Card(
            elevation: 1.5,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('১. আনুমানিক আয় / মাসিক বেতন', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                  const SizedBox(height: 4),
                  const Text('মাসে যে বেতন বা নিশ্চিত আয় আসবে', style: TextStyle(fontSize: 12, color: Colors.grey)),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _incomeController,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                      labelText: 'Expected Income (৳)',
                      prefixText: '৳ ',
                      border: OutlineInputBorder(),
                    ),
                    onChanged: (_) => _recalculateVariableBudget(),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // 2. Fixed Commitments
          Card(
            elevation: 1.5,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('২. মাসিক নির্ধারিত খরচ (Fixed Commitments)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                  const SizedBox(height: 4),
                  const Text('যেমন: বাসা ভাড়া, ঋণ/ডিপিএস কিস্তি, বিদ্যুৎ বিল', style: TextStyle(fontSize: 12, color: Colors.grey)),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _fixedController,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                      labelText: 'Fixed Rent / EMI / Bills (৳)',
                      prefixText: '৳ ',
                      border: OutlineInputBorder(),
                    ),
                    onChanged: (_) => _recalculateVariableBudget(),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // 3. Mega Bazar Budget
          Card(
            elevation: 1.5,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.shopping_cart_checkout, color: Colors.indigo, size: 20),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          '৩. এককালীন মাসিক বড় বাজার (Mega Bazar)',
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'মাসের শুরুতে চাল-ডাল-তেলের বড় বাজার। এটি রেগুলার দৈনিক অ্যালার্ম থেকে সম্পূর্ণ মুক্ত থাকবে!',
                    style: TextStyle(fontSize: 12, color: Colors.indigo, height: 1.3),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _megaBazarController,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                      labelText: 'Monthly Mega Bazar Budget (৳)',
                      prefixText: '৳ ',
                      border: OutlineInputBorder(),
                    ),
                    onChanged: (_) => _recalculateVariableBudget(),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // 4. Regular Variable Daily Budget
          Card(
            elevation: 1.5,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('৪. রেগুলার দৈনিক চলন খরচ বাজেট (Daily Variable)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                  const SizedBox(height: 4),
                  const Text('কাঁচাবাজার, মাছ-গোশত, রিকশাভাড়া, চা-নাস্তা ইত্যাদির জন্য মোট বাজেট', style: TextStyle(fontSize: 12, color: Colors.grey)),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _variableBudgetController,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                      labelText: 'Total Regular Variable Budget (৳)',
                      prefixText: '৳ ',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // 5. Alarm Settings
          SwitchListTile(
            title: const Text('বাজেট অ্যালার্ম ও অতিরিক্ত খরচের সতর্কতা', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
            subtitle: const Text('খরচের গতি বেশি হলে বা শেষ ১০ দিন ধারের ঝুঁকি থাকলে অ্যালার্ম দেবে'),
            value: _alertEnabled,
            activeThumbColor: BrandColors.primary,
            onChanged: (val) => setState(() => _alertEnabled = val),
          ),
        ],
      ),
    );
  }
}

