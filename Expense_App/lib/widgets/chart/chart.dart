import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:expense_app/models/expense.dart';

class Chart extends StatelessWidget {
  const Chart({
    super.key,
    required this.expenses,
    required this.timeRangeLabel,
  });

  final List<Expense> expenses;
  final String timeRangeLabel;

  Map<Category, double> get categoryTotals {
    final totals = <Category, double>{};
    for (final expense in expenses) {
      totals[expense.category] =
          (totals[expense.category] ?? 0) + expense.amount;
    }
    return totals;
  }

  double get totalAmount => expenses.fold(0, (sum, e) => sum + e.amount);

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final colorScheme = Theme.of(context).colorScheme;

    if (expenses.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(24),
        child: Text('No expenses yet.', textAlign: TextAlign.center),
      );
    }

    final data = categoryTotals.entries.toList();

    final chartSections = data.map((entry) {
      final color = _categoryColor(entry.key, colorScheme);
      final percent = (entry.value / totalAmount) * 100;

      return PieChartSectionData(
        value: entry.value,
        title: '${percent.toStringAsFixed(0)}%',
        titleStyle: TextStyle(
          color: isDark ? Colors.white : Colors.black,
          fontSize: 12,
          fontWeight: FontWeight.bold,
        ),
        color: color,
        radius: 70,
      );
    }).toList();

    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colorScheme.surfaceVariant.withOpacity(0.3),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            height: 220,
            child: Stack(
              alignment: Alignment.center,
              children: [
                PieChart(
                  PieChartData(
                    sections: chartSections,
                    centerSpaceRadius: 65,
                    sectionsSpace: 2,
                    borderData: FlBorderData(show: false),
                  ),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '\$${totalAmount.toStringAsFixed(2)}',
                      style: TextStyle(
                        color: colorScheme.onSurface,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      timeRangeLabel,
                      style: TextStyle(
                        color: colorScheme.onSurface.withOpacity(0.7),
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: data.map((entry) {
              return Chip(
                backgroundColor: _categoryColor(
                  entry.key,
                  colorScheme,
                ).withOpacity(0.2),
                label: Text(
                  '${entry.key.name[0].toUpperCase()}${entry.key.name.substring(1)}: \$${entry.value.toStringAsFixed(2)}',
                  style: TextStyle(
                    color: colorScheme.onSurface,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Color _categoryColor(Category category, ColorScheme colorScheme) {
    switch (category) {
      case Category.food:
        return Colors.orangeAccent;
      case Category.travel:
        return Colors.lightBlueAccent;
      case Category.leisure:
        return Colors.purpleAccent;
      case Category.work:
        return Colors.greenAccent;
    }
  }
}
