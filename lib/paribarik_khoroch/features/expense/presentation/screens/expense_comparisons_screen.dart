import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../app/routes/app_routes.dart';
import '../../../../core/constants/brand_colors.dart';
import '../../../../shared/controllers/finance_provider.dart';
import '../../../../shared/utils/item_name_normalizer.dart';
import '../../../bike/presentation/screens/bike_tracker_screen.dart';
import '../../../reports/presentation/screens/electricity_report_screen.dart';
import '../../../smart_location/presentation/screens/personal_grooming_screen.dart';
import '../controllers/expense_comparisons_controller.dart';
import '../widgets/comparison_app_bar.dart';
import '../widgets/comparison_month_selector.dart';
import '../widgets/comparison_tab_bar.dart';
import '../widgets/comparison_total_card.dart';
import '../widgets/comparison_item_card.dart';
import '../widgets/comparison_category_card.dart';
import '../widgets/comparison_person_card.dart';
import '../widgets/comparison_source_card.dart';
import '../widgets/comparison_empty_state.dart';
import '../widgets/comparison_loading_skeleton.dart';
import '../widgets/comparison_error_state.dart';
import 'expense_item_transactions_screen.dart';

class ExpenseComparisonsScreen extends StatefulWidget {
  const ExpenseComparisonsScreen({super.key});

  @override
  State<ExpenseComparisonsScreen> createState() => _ExpenseComparisonsScreenState();
}

class _ExpenseComparisonsScreenState extends State<ExpenseComparisonsScreen> {
  ExpenseComparisonsController? _controller;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final financeProvider = context.read<FinanceProvider>();
    if (_controller == null || _controller!.financeProvider != financeProvider) {
      _controller?.removeListener(_onControllerUpdate);
      _controller = ExpenseComparisonsController(financeProvider: financeProvider);
      _controller!.addListener(_onControllerUpdate);
    }
  }

  void _onControllerUpdate() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _controller?.removeListener(_onControllerUpdate);
    _controller?.dispose();
    super.dispose();
  }

  Widget _buildTabBody(ExpenseComparisonsController controller) {
    if (controller.isLoading) {
      return const ComparisonLoadingSkeleton();
    }

    if (controller.errorMessage != null) {
      return ComparisonErrorState(
        onRetry: controller.retry,
        message: controller.errorMessage,
      );
    }

    if (controller.currentExpenses.isEmpty && controller.previousExpenses.isEmpty) {
      return ComparisonEmptyState(
        onAddExpense: () {
          Navigator.pushNamed(context, AppRoutes.addExpense);
        },
      );
    }

    switch (controller.selectedTabIndex) {
      case 0: // Total
        return ComparisonTotalCard(
          currentDate: controller.selectedDate,
          previousDate: controller.previousDate,
          currentAmount: controller.currentTotal,
          previousAmount: controller.previousTotal,
          trendPoints: controller.getTrendPoints(),
        );

      case 1: // Item
        final items = controller.getItemComparisons();
        if (items.isEmpty) {
          return const Center(child: Text('No item comparison data'));
        }
        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: items.length,
          separatorBuilder: (context, index) => const SizedBox(height: 10),
          itemBuilder: (context, index) {
            final entry = items[index];
            return ComparisonItemCard(
              itemName: entry.itemName,
              category: entry.category,
              currentAmount: entry.currentAmount,
              previousAmount: entry.previousAmount,
              currentDate: controller.selectedDate,
              previousDate: controller.previousDate,
              onSeeTransactions: () {
                if (entry.itemName == ItemNameNormalizer.electricityItem) {
                  Navigator.push(context, MaterialPageRoute(builder: (_) => const ElectricityReportScreen()));
                  return;
                }
                if (entry.itemName == ItemNameNormalizer.groomingItem) {
                  Navigator.push(context, MaterialPageRoute(builder: (_) => const PersonalGroomingScreen()));
                  return;
                }
                if (entry.itemName == ItemNameNormalizer.bikeFuelItem) {
                  Navigator.push(context, MaterialPageRoute(builder: (_) => const BikeTrackerScreen()));
                  return;
                }
                final txs = controller.getTransactionsForItem(entry.itemName);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ExpenseItemTransactionsScreen(
                      itemName: entry.itemName,
                      transactions: txs,
                    ),
                  ),
                );
              },
            );
          },
        );

      case 2: // Category
        final cats = controller.getCategoryComparisons();
        if (cats.isEmpty) {
          return const Center(child: Text('No category comparison data'));
        }
        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: cats.length,
          separatorBuilder: (context, index) => const SizedBox(height: 10),
          itemBuilder: (context, index) {
            final entry = cats[index];
            return ComparisonCategoryCard(
              category: entry.title,
              currentAmount: entry.currentAmount,
              previousAmount: entry.previousAmount,
              currentDate: controller.selectedDate,
              previousDate: controller.previousDate,
            );
          },
        );

      case 3: // Person
        final persons = controller.getPersonComparisons();
        if (persons.isEmpty) {
          return const Center(child: Text('No person comparison data'));
        }
        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: persons.length,
          separatorBuilder: (context, index) => const SizedBox(height: 10),
          itemBuilder: (context, index) {
            final entry = persons[index];
            return ComparisonPersonCard(
              personName: entry.title,
              currentAmount: entry.currentAmount,
              previousAmount: entry.previousAmount,
              currentDate: controller.selectedDate,
              previousDate: controller.previousDate,
            );
          },
        );

      case 4: // Source
        final sources = controller.getSourceComparisons();
        if (sources.isEmpty) {
          return const Center(child: Text('No payment source comparison data'));
        }
        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: sources.length,
          separatorBuilder: (context, index) => const SizedBox(height: 10),
          itemBuilder: (context, index) {
            final entry = sources[index];
            return ComparisonSourceCard(
              sourceName: entry.title,
              currentAmount: entry.currentAmount,
              previousAmount: entry.previousAmount,
              currentDate: controller.selectedDate,
              previousDate: controller.previousDate,
            );
          },
        );

      default:
        return const SizedBox.shrink();
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    if (controller == null) {
      return const Scaffold(body: ComparisonLoadingSkeleton());
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FB),
      appBar: ComparisonAppBar(
        onSearchTap: () {
          Navigator.pushNamed(context, AppRoutes.search);
        },
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ComparisonMonthSelector(
            selectedDate: controller.selectedDate,
            onMonthChanged: controller.setMonth,
          ),
          ComparisonTabBar(
            selectedIndex: controller.selectedTabIndex,
            onTabSelected: controller.setTabIndex,
          ),
          const Divider(height: 1, color: BrandColors.divider),
          Expanded(
            child: _buildTabBody(controller),
          ),
        ],
      ),
    );
  }
}
