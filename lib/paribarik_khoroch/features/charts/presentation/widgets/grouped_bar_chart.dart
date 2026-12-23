import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../../../core/constants/app_colors.dart';

class GroupedBarChart extends StatelessWidget {
  final Map<String, double> currentData;
  final Map<String, double> previousData;

  const GroupedBarChart({
    super.key,
    required this.currentData,
    required this.previousData,
  });

  @override
  Widget build(BuildContext context) {
    final keys = {...currentData.keys, ...previousData.keys}.take(4).toList();
    if (keys.isEmpty) {
      return const SizedBox(
        height: 160,
        child: Center(child: Text('No data for comparison chart.', style: TextStyle(color: Colors.grey))),
      );
    }

    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(width: 10, height: 10, color: Colors.grey.shade400),
            const SizedBox(width: 4),
            const Text('Previous Month', style: TextStyle(fontSize: 11, color: AppColors.textSecondary)),
            const SizedBox(width: 16),
            Container(width: 10, height: 10, color: AppColors.primary),
            const SizedBox(width: 4),
            const Text('Current Month', style: TextStyle(fontSize: 11, color: AppColors.textSecondary)),
          ],
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 180,
          child: BarChart(
            BarChartData(
              alignment: BarChartAlignment.spaceAround,
              borderData: FlBorderData(show: false),
              titlesData: FlTitlesData(
                leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    getTitlesWidget: (val, meta) {
                      final idx = val.toInt();
                      if (idx >= 0 && idx < keys.length) {
                        final label = keys[idx];
                        return Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(label.length > 5 ? label.substring(0, 5) : label, style: const TextStyle(fontSize: 10)),
                        );
                      }
                      return const SizedBox.shrink();
                    },
                  ),
                ),
              ),
              barGroups: keys.asMap().entries.map((e) {
                final prev = previousData[e.value] ?? 0.0;
                final curr = currentData[e.value] ?? 0.0;
                return BarChartGroupData(
                  x: e.key,
                  barRods: [
                    BarChartRodData(toY: prev, color: Colors.grey.shade400, width: 10),
                    BarChartRodData(toY: curr, color: AppColors.primary, width: 10),
                  ],
                );
              }).toList(),
            ),
          ),
        ),
      ],
    );
  }
}

