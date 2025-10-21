import 'package:flutter/material.dart';

class NewMealsPage extends StatefulWidget {
  const NewMealsPage({super.key});

  @override
  State<NewMealsPage> createState() => _NewMealsPageState();
}

class _NewMealsPageState extends State<NewMealsPage> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _ingredientsController = TextEditingController();
  final _stepsController = TextEditingController();
  bool _isGlutenFree = false;
  bool _isLactoseFree = false;
  bool _isVegan = false;
  bool _isVegetarian = false;

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _ingredientsController.dispose();
    _stepsController.dispose();
    super.dispose();
  }

  void _saveMeal() {
    final isValid = _formKey.currentState?.validate() ?? false;
    if (!isValid) {
      return;
    }

    final snackBar = SnackBar(
      content: Text(
        'Saved "${_titleController.text.trim()}" successfully!',
      ),
    );

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(snackBar);


    // Placeholder for future submission logic.
    _formKey.currentState?.save();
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
            tooltip: 'Save meal',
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
