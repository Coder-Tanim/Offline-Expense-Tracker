import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';

/// Widget showing category breakdown pie chart
class CategoryBreakdownChart extends StatelessWidget {
  const CategoryBreakdownChart({super.key});

  @override
  Widget build(BuildContext context) {
    // Sample data - would be populated from repository in production
    final sections = <PieChartSectionData>[
      PieChartSectionData(
        value: 35,
        title: 'Food',
        color: const Color(0xFFFF6B6B),
        radius: 60,
        titleStyle: const TextStyle(color: Colors.white, fontSize: 12),
      ),
      PieChartSectionData(
        value: 25,
        title: 'Transport',
        color: const Color(0xFF4ECDC4),
        radius: 60,
        titleStyle: const TextStyle(color: Colors.white, fontSize: 12),
      ),
      PieChartSectionData(
        value: 20,
        title: 'Shopping',
        color: const Color(0xFF45B7D1),
        radius: 60,
        titleStyle: const TextStyle(color: Colors.white, fontSize: 12),
      ),
      PieChartSectionData(
        value: 15,
        title: 'Other',
        color: const Color(0xFF9CA3AF),
        radius: 60,
        titleStyle: const TextStyle(color: Colors.white, fontSize: 12),
      ),
      PieChartSectionData(
        value: 5,
        title: '',
        color: Colors.transparent,
        radius: 60,
      ),
    ];

    return PieChart(
      PieChartData(
        sections: sections,
        sectionsSpace: 2,
        centerSpaceRadius: 40,
        borderData: FlBorderData(show: false),
      ),
    );
  }
}
