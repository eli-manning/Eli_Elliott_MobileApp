import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:meals/data/dummy_data.dart';
import 'package:meals/models/meal.dart';
import 'package:meals/providers/meals_provider.dart';

class NewMealsPage extends ConsumerStatefulWidget {
  const NewMealsPage({super.key});

  @override
  ConsumerState<NewMealsPage> createState() => _NewMealsPageState();
}

class _NewMealsPageState extends ConsumerState<NewMealsPage> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _ingredientsController = TextEditingController();
  final _stepsController = TextEditingController();
  final _imageUrlController = TextEditingController();
  final _durationController = TextEditingController();
  bool _isGlutenFree = false;
  bool _isLactoseFree = false;
  bool _isVegan = false;
  bool _isVegetarian = false;
  final Set<String> _selectedCategoryIds = {};
  Complexity _selectedComplexity = Complexity.simple;
  Affordability _selectedAffordability = Affordability.affordable;

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _ingredientsController.dispose();
    _stepsController.dispose();
    _imageUrlController.dispose();
    _durationController.dispose();
    super.dispose();
  }

  void _saveMeal() {
    final isValid = _formKey.currentState?.validate() ?? false;
    if (!isValid) {
      return;
    }

    final ingredients = _ingredientsController.text
        .split(',')
        .map((ingredient) => ingredient.trim())
        .where((ingredient) => ingredient.isNotEmpty)
        .toList();

    final steps = _stepsController.text
        .split(RegExp(r'\r?\n'))
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty)
        .toList();

    final meal = Meal(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      categories: _selectedCategoryIds.toList(),
      title: _titleController.text.trim(),
      imageUrl: _imageUrlController.text.trim(),
      ingredients: ingredients,
      steps: steps,
      duration: int.parse(_durationController.text.trim()),
      complexity: _selectedComplexity,
      affordability: _selectedAffordability,
      isGlutenFree: _isGlutenFree,
      isLactoseFree: _isLactoseFree,
      isVegan: _isVegan,
      isVegetarian: _isVegetarian,
    );

    ref.read(mealsProvider.notifier).addMeal(meal);

    final snackBar = SnackBar(
      content: Text('Saved "${_titleController.text.trim()}" successfully!'),
    );

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(snackBar);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Create Meal'),
        actions: [
          IconButton(
            onPressed: _saveMeal,
            icon: const Icon(Icons.check),
          ),
        ],
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  style: const TextStyle(color: Colors.white),
                  controller: _titleController,
                  decoration: const InputDecoration(
                    labelText: 'Meal title',
                    border: OutlineInputBorder(),
                  ),
                  textInputAction: TextInputAction.next,
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Please enter a meal title';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                FormField<Set<String>>(
                  validator: (value) {
                    if (_selectedCategoryIds.isEmpty) {
                      return 'Select at least one category';
                    }
                    return null;
                  },
                  builder: (state) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Categories',
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(color: Colors.white),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final category in availableCategories)
                              FilterChip(
                                label: Text(category.title),
                                selected: _selectedCategoryIds.contains(
                                  category.id,
                                ),
                                onSelected: (isSelected) {
                                  setState(() {
                                    if (isSelected) {
                                      _selectedCategoryIds.add(category.id);
                                    } else {
                                      _selectedCategoryIds.remove(category.id);
                                    }
                                    state.didChange(_selectedCategoryIds);
                                  });
                                },
                              ),
                          ],
                        ),
                        if (state.hasError)
                          Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Text(
                              state.errorText!,
                              style: TextStyle(
                                color: Theme.of(context).colorScheme.error,
                                fontSize: 12,
                              ),
                            ),
                          ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 16),
                TextFormField(
                  style: const TextStyle(color: Colors.white),
                  controller: _imageUrlController,
                  decoration: const InputDecoration(
                    labelText: 'Image URL',
                    border: OutlineInputBorder(),
                  ),
                  textInputAction: TextInputAction.next,
                  keyboardType: TextInputType.url,
                  validator: (value) {
                    final trimmed = value?.trim() ?? '';
                    if (trimmed.isEmpty) {
                      return 'Please provide an image URL';
                    }
                    final uri = Uri.tryParse(trimmed);
                    if (uri == null ||
                        (!uri.hasScheme ||
                            !(uri.scheme == 'http' || uri.scheme == 'https')) ||
                        !uri.hasAuthority) {
                      return 'Enter a valid URL';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                TextFormField(
                  style: const TextStyle(color: Colors.white),
                  controller: _durationController,
                  decoration: const InputDecoration(
                    labelText: 'Duration (minutes)',
                    border: OutlineInputBorder(),
                  ),
                  textInputAction: TextInputAction.next,
                  keyboardType: TextInputType.number,
                  validator: (value) {
                    final trimmed = value?.trim() ?? '';
                    if (trimmed.isEmpty) {
                      return 'Enter the duration in minutes';
                    }
                    final parsed = int.tryParse(trimmed);
                    if (parsed == null || parsed <= 0) {
                      return 'Enter a positive number';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<Complexity>(
                  value: _selectedComplexity,
                  decoration: const InputDecoration(
                    labelText: 'Complexity',
                    border: OutlineInputBorder(),
                  ),
                  items: [
                    for (final complexity in Complexity.values)
                      DropdownMenuItem(
                        value: complexity,
                        child: Text(
                          style: const TextStyle(color: Colors.white),
                          '${complexity.name[0].toUpperCase()}${complexity.name.substring(1)}',
                        ),
                      ),
                  ],
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => _selectedComplexity = value);
                    }
                  },
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<Affordability>(
                  value: _selectedAffordability,
                  decoration: const InputDecoration(
                    labelText: 'Affordability',
                    border: OutlineInputBorder(),
                  ),
                  items: [
                    for (final affordability in Affordability.values)
                      DropdownMenuItem(
                        value: affordability,
                        child: Text(
                          style: const TextStyle(color: Colors.white),
                          '${affordability.name[0].toUpperCase()}${affordability.name.substring(1)}',
                        ),
                      ),
                  ],
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => _selectedAffordability = value);
                    }
                  },
                ),
                const SizedBox(height: 16),
                TextFormField(
                  style: const TextStyle(color: Colors.white),
                  controller: _descriptionController,
                  decoration: const InputDecoration(
                    labelText: 'Description',
                    border: OutlineInputBorder(),
                  ),
                  textInputAction: TextInputAction.newline,
                  keyboardType: TextInputType.multiline,
                  maxLines: 3,
                  validator: (value) {
                    if (value == null || value.trim().length < 10) {
                      return 'Provide at least 10 characters';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                TextFormField(
                  style: const TextStyle(color: Colors.white),
                  controller: _ingredientsController,
                  decoration: const InputDecoration(
                    labelText: 'Ingredients',
                    helperText: 'List ingredients separated by commas',
                    border: OutlineInputBorder(),
                  ),
                  textInputAction: TextInputAction.newline,
                  keyboardType: TextInputType.multiline,
                  maxLines: 3,
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Add at least one ingredient';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                TextFormField(
                  style: const TextStyle(color: Colors.white),
                  controller: _stepsController,
                  decoration: const InputDecoration(
                    labelText: 'Preparation steps',
                    helperText: 'Provide cooking instructions',
                    border: OutlineInputBorder(),
                  ),
                  textInputAction: TextInputAction.newline,
                  keyboardType: TextInputType.multiline,
                  maxLines: 4,
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Describe the preparation steps';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 24),
                SwitchListTile(
                  value: _isGlutenFree,
                  onChanged: (isChecked) {
                    setState(() => _isGlutenFree = isChecked);
                  },
                  title: const Text('Gluten-free'),
                  subtitle: const Text('Mark meal as gluten-free'),
                ),
                const SizedBox(height: 24),
                SwitchListTile(
                  value: _isLactoseFree,
                  onChanged: (isChecked) {
                    setState(() => _isLactoseFree = isChecked);
                  },
                  title: const Text('Lactose-free'),
                  subtitle: const Text('Mark meal as lactose-free'),
                ),
                const SizedBox(height: 24),
                SwitchListTile(
                  value: _isVegan,
                  onChanged: (isChecked) {
                    setState(() => _isVegan = isChecked);
                  },
                  title: const Text('Vegan'),
                  subtitle: const Text('Mark meal as vegan'),
                ),
                const SizedBox(height: 24),
                SwitchListTile(
                  value: _isVegetarian,
                  onChanged: (isChecked) {
                    setState(() => _isVegetarian = isChecked);
                  },
                  title: const Text('Vegetarian'),
                  subtitle: const Text('Mark meal as vegetarian'),
                ),
                const SizedBox(height: 24),
                FilledButton.icon(
                  onPressed: _saveMeal,
                  icon: const Icon(Icons.save),
                  label: const Text('Save Meal'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
