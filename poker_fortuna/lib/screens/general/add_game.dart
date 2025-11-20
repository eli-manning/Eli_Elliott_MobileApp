import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../db_helpers/db_games.dart';
import '../../main.dart';

class AddGame extends ConsumerStatefulWidget {
  const AddGame({super.key});

  @override
  ConsumerState<AddGame> createState() => _AddGameState();
}

class _AddGameState extends ConsumerState<AddGame> {
  final _formKey = GlobalKey<FormState>();
  bool _isSaving = false;
  bool _allowRebuys = true;

  String _gameName = '';
  double? _minBuyIn;
  int? _maxPlayers;
  double? _smallBlind;
  double? _bigBlind;
  String _notes = '';

  String? _validateRequiredText(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Please enter a value.';
    }
    if (value.trim().length < 3) {
      return 'Must be at least 3 characters.';
    }
    return null;
  }

  String? _validatePositiveNumber(
    String? value, {
    bool allowDecimal = false,
    num minValue = 0,
  }) {
    if (value == null || value.trim().isEmpty) {
      return 'Please enter a value.';
    }
    final parsed = allowDecimal
        ? double.tryParse(value.trim())
        : int.tryParse(value.trim());
    if (parsed == null) {
      return 'Enter a valid number.';
    }
    if (parsed <= minValue) {
      return 'Must be greater than $minValue.';
    }
    return null;
  }

  Future<void> _handleSubmit() async {
    final form = _formKey.currentState;
    if (form == null) return;
    if (!form.validate()) return;
    form.save();

    if (_smallBlind != null &&
        _bigBlind != null &&
        _bigBlind! <= _smallBlind!) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Big blind should be larger than the small blind.'),
        ),
      );
      return;
    }

    final profile = ref.read(providerUserProfile);
    if (profile.uid.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('You must be signed in to create a game.'),
        ),
      );
      return;
    }
    //if game name already taken, give error message, no helper function
    if (await DbGames.gameNameExists(_gameName)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Game name is already taken. Please choose another name.',
          ),
        ),
      );
      return;
    }

    setState(() {
      _isSaving = true;
    });

    try {
      final gameId = await DbGames.createGame(
        profile: profile,
        name: _gameName,
        minBuyIn: _minBuyIn,
        maxPlayers: _maxPlayers,
        smallBlind: _smallBlind,
        bigBlind: _bigBlind,
        allowRebuys: _allowRebuys,
        notes: _notes.isEmpty ? null : _notes,
      );

      if (!mounted) return;
      Navigator.of(context).pop(gameId);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Could not create game: $e')));
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Create Poker Game')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  decoration: const InputDecoration(labelText: 'Game name'),
                  maxLength: 60,
                  initialValue: 'Home Game',
                  textCapitalization: TextCapitalization.words,
                  validator: _validateRequiredText,
                  onSaved: (value) => _gameName = value!.trim(),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  decoration: const InputDecoration(
                    labelText: 'Minimum buy-in (\$)',
                  ),
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  initialValue: '50',
                  validator: (value) =>
                      _validatePositiveNumber(value, allowDecimal: true),
                  onSaved: (value) => _minBuyIn = double.parse(value!.trim()),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  decoration: const InputDecoration(
                    labelText: 'Maximum players',
                  ),
                  keyboardType: TextInputType.number,
                  initialValue: '9',
                  validator: (value) =>
                      _validatePositiveNumber(value, minValue: 1),
                  onSaved: (value) => _maxPlayers = int.parse(value!.trim()),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        decoration: const InputDecoration(
                          labelText: 'Small blind (\$)',
                        ),
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        initialValue: '1',
                        validator: (value) =>
                            _validatePositiveNumber(value, allowDecimal: true),
                        onSaved: (value) =>
                            _smallBlind = double.parse(value!.trim()),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        decoration: const InputDecoration(
                          labelText: 'Big blind (\$)',
                        ),
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        initialValue: '2',
                        validator: (value) =>
                            _validatePositiveNumber(value, allowDecimal: true),
                        onSaved: (value) =>
                            _bigBlind = double.parse(value!.trim()),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                SwitchListTile(
                  value: _allowRebuys,
                  onChanged: (value) {
                    setState(() {
                      _allowRebuys = value;
                    });
                  },
                  title: const Text('Allow rebuys'),
                  contentPadding: EdgeInsets.zero,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  decoration: const InputDecoration(
                    labelText: 'Table notes (optional)',
                  ),
                  maxLines: 3,
                  maxLength: 200,
                  onSaved: (value) => _notes = value?.trim() ?? '',
                ),
                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: _isSaving
                          ? null
                          : () {
                              Navigator.of(context).maybePop();
                            },
                      child: const Text('Cancel'),
                    ),
                    const SizedBox(width: 12),
                    FilledButton(
                      onPressed: _isSaving ? null : _handleSubmit,
                      child: _isSaving
                          ? const SizedBox(
                              height: 18,
                              width: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text('Create game'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
