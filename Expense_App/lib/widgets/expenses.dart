import 'package:expense_app/widgets/counter.dart';
import 'package:expense_app/widgets/expenses_list/expenses_list.dart';
import 'package:expense_app/widgets/new_expense.dart';
import 'package:flutter/material.dart';
import '../models/expense.dart';
import 'chart/chart.dart';
import 'package:expense_app/models/time_range.dart';

class Expenses extends StatefulWidget {
  const Expenses({super.key});

  @override
  State<Expenses> createState() {
    return _ExpensesState();
  }
}

class _ExpensesState extends State<Expenses> {
  TimeRange _timeRange = TimeRange.all;
  final Set<Category> _selectedCategories = {};

  List<Expense> get filteredExpenses {
    Iterable<Expense> filtered = _registeredExpenses;

    if (_timeRange != TimeRange.all) {
      final start = _timeRange.startDate();
      filtered = filtered.where((e) => !e.date.isBefore(start));
    }

    if (_selectedCategories.isNotEmpty) {
      filtered = filtered.where(
        (e) => _selectedCategories.contains(e.category),
      );
    }

    return filtered.toList();
  }

  final List<Expense> _registeredExpenses = [
    Expense(
      title: 'This Week - Flutter Course',
      amount: 19.99,
      date: DateTime.now().subtract(const Duration(days: 2)),
      category: Category.work,
    ),
    Expense(
      title: 'This Week - Cinema',
      amount: 15.69,
      date: DateTime.now().subtract(const Duration(days: 3)),
      category: Category.leisure,
    ),

    Expense(
      title: 'Last Month - Groceries',
      amount: 154.23,
      date: DateTime.now().subtract(const Duration(days: 25)),
      category: Category.food,
    ),
    Expense(
      title: 'Last Month - Gas',
      amount: 79.99,
      date: DateTime.now().subtract(const Duration(days: 40)),
      category: Category.travel,
    ),
    Expense(
      title: 'One Year Ago - Laptop Repair',
      amount: 90.00,
      date: DateTime.now().subtract(const Duration(days: 330)),
      category: Category.work,
    ),
    Expense(
      title: 'Over a Year Ago - Old Headphones',
      amount: 49.99,
      date: DateTime.now().subtract(const Duration(days: 450)),
      category: Category.leisure,
    ),
  ];

  void _openAddExpenseOverlay() {
    showModalBottomSheet(
      useSafeArea: true,
      isScrollControlled: true,
      context: context,
      builder: (ctx) => NewExpense(onAddExpense: _addExpense),
    );
  }

  void _addExpense(Expense expense) {
    setState(() {
      _registeredExpenses.add(expense);
    });
  }

  void _removeExpense(Expense expense) {
    final expenseIndex = _registeredExpenses.indexOf(expense);
    setState(() {
      _registeredExpenses.remove(expense);
    });
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Expense deleted.'),
        duration: const Duration(seconds: 3),
        action: SnackBarAction(
          label: 'Undo',
          onPressed: () {
            setState(() {
              _registeredExpenses.insert(expenseIndex, expense);
            });
          },
        ),
      ),
    );
  }

  String _timeRangeText() {
    switch (_timeRange) {
      case TimeRange.all:
        return 'All time';
      case TimeRange.week:
        return 'Last week';
      case TimeRange.month:
        return 'Last month';
      case TimeRange.year:
        return 'Last year';
    }
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;

    Widget mainContent = const Center(
      child: Text('No expenses found. Start adding some!'),
    );
    if (filteredExpenses.isNotEmpty) {
      mainContent = ExpensesList(
        expenses: filteredExpenses,
        onRemoveExpense: _removeExpense,
      );
    }
    return Scaffold(
      appBar: AppBar(
        centerTitle: false,
        title: const Text('Flutter Expense Tracker'),
        actions: [
          PopupMenuButton<TimeRange>(
            initialValue: _timeRange,
            onSelected: (value) => setState(() => _timeRange = value),
            itemBuilder: (ctx) => const [
              PopupMenuItem(value: TimeRange.all, child: Text('All time')),
              PopupMenuItem(value: TimeRange.week, child: Text('Last week')),
              PopupMenuItem(value: TimeRange.month, child: Text('Last month')),
              PopupMenuItem(value: TimeRange.year, child: Text('Last year')),
            ],
            icon: const Icon(Icons.filter_alt),
          ),
          IconButton(onPressed: _openAddExpenseOverlay, icon: Icon(Icons.add)),
        ],
      ),
      body: width < 600
          ? Column(
              children: [
                Chart(expenses: filteredExpenses, timeRangeLabel:  _timeRangeText(),),

                Wrap(
                  spacing: 8,
                  children: Category.values.map((category) {
                    final isSelected = _selectedCategories.contains(category);
                    return FilterChip(
                      label: Text(
                        category.name[0].toUpperCase() +
                            category.name.substring(1),
                      ),
                      selected: isSelected,
                      onSelected: (selected) {
                        setState(() {
                          if (selected) {
                            _selectedCategories.add(category);
                          } else {
                            _selectedCategories.remove(category);
                          }
                        });
                      },
                    );
                  }).toList(),
                ),
                Counter(
                  count: filteredExpenses.length,
                  label: _timeRangeText(),
                ),
                // Text(
                //   'Purchases Made(${_timeRangeText()}): ${_timeFilteredExpenses.length}',
                //   style: Theme.of(context).textTheme.titleLarge,
                // ),
                Expanded(child: mainContent),
              ],
            )
          : Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Chart(expenses: filteredExpenses, timeRangeLabel: _timeRangeText(),),
                        const SizedBox(height: 12),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 40),
                          child: Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            alignment: WrapAlignment.start,
                            children: Category.values.map((category) {
                              final isSelected = _selectedCategories.contains(
                                category,
                              );
                              return FilterChip(
                                label: Text(
                                  category.name[0].toUpperCase() +
                                      category.name.substring(1),
                                  style: TextStyle(
                                    color: isSelected
                                        ? Theme.of(
                                            context,
                                          ).colorScheme.onPrimary
                                        : Theme.of(
                                            context,
                                          ).colorScheme.onSurface,
                                  ),
                                ),
                                selected: isSelected,
                                selectedColor: Theme.of(
                                  context,
                                ).colorScheme.primary,
                                backgroundColor: Theme.of(
                                  context,
                                ).colorScheme.surfaceContainerHighest,
                                onSelected: (selected) {
                                  setState(() {
                                    selected
                                        ? _selectedCategories.add(category)
                                        : _selectedCategories.remove(category);
                                  });
                                },
                              );
                            }).toList(),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // COUNTER
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                        child: Counter(
                          count: filteredExpenses.length,
                          label: _timeRangeText(),
                        ),
                      ),
                      Expanded(child: mainContent),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}
