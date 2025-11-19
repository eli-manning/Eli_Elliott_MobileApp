import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../db_helpers/db_games.dart';
import '../../db_helpers/firestore_keys.dart';

class GameEditScreen extends ConsumerStatefulWidget {
  const GameEditScreen({super.key, required this.gameId});

  final String gameId;

  @override
  ConsumerState<GameEditScreen> createState() => _GameEditScreenState();
}

class _GameEditScreenState extends ConsumerState<GameEditScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _minBuyInController = TextEditingController();
  final _maxPlayersController = TextEditingController();
  final _smallBlindController = TextEditingController();
  final _bigBlindController = TextEditingController();
  final _notesController = TextEditingController();

  bool _isLoading = true;
  bool _isSaving = false;
  bool _allowRebuys = true;
  String? _ownerId;
  List<_PlayerOption> _playerOptions = const [];

  @override
  void initState() {
    super.initState();
    _loadGame();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _minBuyInController.dispose();
    _maxPlayersController.dispose();
    _smallBlindController.dispose();
    _bigBlindController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _loadGame() async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection(FS_COL_GAMES)
          .doc(widget.gameId)
          .get();
      final data = doc.data();
      if (!mounted) return;

      if (data == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Unable to load game settings.')),
        );
        Navigator.of(context).pop();
        return;
      }

      final name = (data[FS_KEY_GAME_NAME] as String?) ?? '';
      final notes = (data[FS_KEY_GAME_NOTES] as String?) ?? '';
      final minBuyIn = (data[FS_KEY_GAME_MIN_BUY_IN] as num?)?.toDouble();
      final maxPlayers = (data[FS_KEY_GAME_MAX_PLAYERS] as num?)?.toInt();
      final smallBlind = (data[FS_KEY_GAME_SMALL_BLIND_AMOUNT] as num?)?.toDouble();
      final bigBlind = (data[FS_KEY_GAME_BIG_BLIND_AMOUNT] as num?)?.toDouble();
      final allowRebuys =
          (data[FS_KEY_GAME_ALLOW_REBUYS] as bool?) ?? _allowRebuys;

      _nameController.text = name;
      _notesController.text = notes;
      if (minBuyIn != null) {
        _minBuyInController.text = minBuyIn.toStringAsFixed(2);
      }
      if (maxPlayers != null) {
        _maxPlayersController.text = maxPlayers.toString();
      }
      if (smallBlind != null) {
        _smallBlindController.text = smallBlind.toStringAsFixed(2);
      }
      if (bigBlind != null) {
        _bigBlindController.text = bigBlind.toStringAsFixed(2);
      }

      final ownerId =
          (data[FS_KEY_OWNER] as String?) ?? (data[FS_KEY_CREATED_BY] as String?) ?? '';
      final players = _parsePlayers(data[FS_KEY_PLAYERS]);

      final hasOwner = players.any((p) => p.id == ownerId);
      if (ownerId.isNotEmpty && !hasOwner) {
        players.add(
          _PlayerOption(
            id: ownerId,
            displayName: 'Owner ($ownerId)',
          ),
        );
      }

      setState(() {
        _allowRebuys = allowRebuys;
        _ownerId = ownerId.isEmpty ? null : ownerId;
        _playerOptions = players;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Unable to load game: $e')),
      );
      Navigator.of(context).pop();
    }
  }

  List<_PlayerOption> _parsePlayers(dynamic rawPlayers) {
    final players = <_PlayerOption>[];

    if (rawPlayers is List) {
      for (final entry in rawPlayers) {
        if (entry is! Map) continue;
        final map = Map<String, dynamic>.from(entry.cast<String, dynamic>());
        final id = (map[FS_KEY_PLAYER_USER_ID] as String?) ?? '';
        if (id.isEmpty) continue;
        if ((map[FS_KEY_PLAYER_ACTIVE] as bool?) != true) continue;
        players.add(
          _PlayerOption(
            id: id,
            displayName: (map[FS_KEY_PLAYER_DISPLAY_NAME] as String?)?.trim(),
          ),
        );
      }
    } else if (rawPlayers is Map) {
      rawPlayers.forEach((key, value) {
        if (value is! Map) return;
        final map = Map<String, dynamic>.from(value.cast<String, dynamic>());
        final id = (map[FS_KEY_PLAYER_USER_ID] as String?) ?? key;
        if (id.isEmpty) return;
        if ((map[FS_KEY_PLAYER_ACTIVE] as bool?) != true) return;
        players.add(
          _PlayerOption(
            id: id,
            displayName: (map[FS_KEY_PLAYER_DISPLAY_NAME] as String?)?.trim(),
          ),
        );
      });
    }

    players.sort((a, b) => a.label.compareTo(b.label));
    return players;
  }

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

  Future<void> _handleSave() async {
    final form = _formKey.currentState;
    if (form == null) return;
    if (!form.validate()) return;

    if (_ownerId == null || _ownerId!.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please choose a game owner.')),
      );
      return;
    }

    final smallBlind = double.parse(_smallBlindController.text.trim());
    final bigBlind = double.parse(_bigBlindController.text.trim());
    if (bigBlind <= smallBlind) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Big blind should be larger than the small blind.'),
        ),
      );
      return;
    }

    setState(() => _isSaving = true);

    try {
      await DbGames.updateGameSettings(
        gameId: widget.gameId,
        ownerUserId: _ownerId!,
        name: _nameController.text.trim(),
        minBuyIn: double.parse(_minBuyInController.text.trim()),
        maxPlayers: int.parse(_maxPlayersController.text.trim()),
        smallBlind: smallBlind,
        bigBlind: bigBlind,
        allowRebuys: _allowRebuys,
        notes: _notesController.text.trim(),
      );

      if (!mounted) return;
      Navigator.of(context).pop(_ownerId);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not save changes: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit Game'),
        actions: [
          TextButton(
            onPressed: _isSaving ? null : _handleSave,
            child: _isSaving
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Save'),
          ),
        ],
      ),
      body: SafeArea(
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      DropdownButtonFormField<String>(
                        key: ValueKey('${_ownerId ?? 'none'}-${_playerOptions.length}'),
                        initialValue: _ownerId,
                        decoration:
                            const InputDecoration(labelText: 'Game owner'),
                        items: _playerOptions
                            .map(
                              (player) => DropdownMenuItem<String>(
                                value: player.id,
                                child: Text(player.label),
                              ),
                            )
                            .toList(),
                        onChanged: _isSaving
                            ? null
                            : (value) => setState(() => _ownerId = value),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _nameController,
                        decoration:
                            const InputDecoration(labelText: 'Game name'),
                        textCapitalization: TextCapitalization.words,
                        validator: _validateRequiredText,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _minBuyInController,
                        decoration: const InputDecoration(
                          labelText: 'Minimum buy-in (\$)',
                        ),
                        keyboardType:
                            const TextInputType.numberWithOptions(decimal: true),
                        validator: (value) => _validatePositiveNumber(
                          value,
                          allowDecimal: true,
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _maxPlayersController,
                        decoration: const InputDecoration(
                          labelText: 'Maximum players',
                        ),
                        keyboardType: TextInputType.number,
                        validator: (value) =>
                            _validatePositiveNumber(value, minValue: 1),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _smallBlindController,
                              decoration: const InputDecoration(
                                labelText: 'Small blind (\$)',
                              ),
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                decimal: true,
                              ),
                              validator: (value) => _validatePositiveNumber(
                                value,
                                allowDecimal: true,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: TextFormField(
                              controller: _bigBlindController,
                              decoration: const InputDecoration(
                                labelText: 'Big blind (\$)',
                              ),
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                decimal: true,
                              ),
                              validator: (value) => _validatePositiveNumber(
                                value,
                                allowDecimal: true,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      SwitchListTile(
                        value: _allowRebuys,
                        onChanged: _isSaving
                            ? null
                            : (value) => setState(() => _allowRebuys = value),
                        title: const Text('Allow rebuys'),
                        contentPadding: EdgeInsets.zero,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _notesController,
                        decoration: const InputDecoration(labelText: 'Notes'),
                        maxLines: 3,
                      ),
                    ],
                  ),
                ),
              ),
      ),
    );
  }
}

class _PlayerOption {
   _PlayerOption({required this.id, String? displayName})
      : label = (displayName != null && displayName.isNotEmpty)
            ? displayName
            : id;

  final String id;
  final String label;
}
