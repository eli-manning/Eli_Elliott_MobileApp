import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:expense_app/models/expense.dart';
import 'package:intl/intl.dart';

class Chart extends StatelessWidget {
  const Chart({super.key, required this.expenses});

  final List<Expense> expenses;

  // Group total expenses by date
  Map<DateTime, double> get groupedByDate {
    final Map<DateTime, double> grouped = {};
    for (final expense in expenses) {
      final date = DateTime(
        expense.date.year,
        expense.date.month,
        expense.date.day,
      );
      grouped[date] = (grouped[date] ?? 0) + expense.amount;
    }

    // Sort by date
    final sortedKeys = grouped.keys.toList()..sort();
    return {for (var k in sortedKeys) k: grouped[k]!};
  }

  @override
Widget build(BuildContext context) {
  if (expenses.isEmpty) {
    return const Center(child: Text('No expenses yet.'));
  }

  final data = groupedByDate.entries.toList();
  final maxY = data.map((e) => e.value).reduce((a, b) => a > b ? a : b);
  final isDark = Theme.of(context).brightness == Brightness.dark;
  final color = isDark
      ? Theme.of(context).colorScheme.secondary
      : Theme.of(context).colorScheme.primary;

  return Container(
    margin: const EdgeInsets.all(16),
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(12),
      gradient: LinearGradient(
        colors: [
          color.withOpacity(0.25),
          color.withOpacity(0.05),
        ],
        begin: Alignment.bottomCenter,
        end: Alignment.topCenter,
      ),
    ),
    // 👇 FIX: Give the LineChart a bounded height
    child: SizedBox(
      height: 220, // or use AspectRatio(aspectRatio: 1.7)
      child: LineChart(
        LineChartData(
          backgroundColor: Colors.transparent,
          gridData: FlGridData(show: true, horizontalInterval: maxY / 4),
          titlesData: FlTitlesData(
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                getTitlesWidget: (val, meta) {
                  final idx = val.toInt();
                  if (idx < 0 || idx >= data.length) return const SizedBox();
                  final date = data[idx].key;
                  return Text(
                    DateFormat.Md().format(date),
                    style: TextStyle(
                      color: isDark ? Colors.white70 : Colors.black54,
                      fontSize: 10,
                    ),
                  );
                },
                interval: 1,
                reservedSize: 32,
              ),
            ),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                interval: maxY / 4,
                getTitlesWidget: (val, meta) => Text(
                  '\$${val.toStringAsFixed(0)}',
                  style: TextStyle(
                    color: isDark ? Colors.white70 : Colors.black54,
                    fontSize: 10,
                  ),
                ),
                reservedSize: 40,
              ),
            ),
            topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
          ),
          borderData: FlBorderData(show: false),
          lineBarsData: [
            LineChartBarData(
              spots: [
                for (int i = 0; i < data.length; i++)
                  FlSpot(i.toDouble(), data[i].value),
              ],
              isCurved: true,
              color: color,
              barWidth: 3,
              dotData: FlDotData(show: true),
              belowBarData: BarAreaData(
                show: true,
                color: color.withOpacity(0.2),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
}
