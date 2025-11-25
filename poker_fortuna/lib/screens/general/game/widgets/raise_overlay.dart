import 'dart:math';

import 'package:flutter/material.dart';

class RaiseOverlay extends StatefulWidget {
  const RaiseOverlay({
    super.key,
    required this.onRaise,
    required this.currentBet,
    required this.myBet,
    required this.myChips,
    required this.smallBlind,
    required this.bigBlind,
    required this.potAmount,
  });

  final Future<void> Function(int amount) onRaise;

  final int currentBet;
  final int myBet;
  final int myChips;
  final int smallBlind;
  final int bigBlind;
  final int potAmount;

  @override
  State<RaiseOverlay> createState() => _RaiseOverlayState();
}

class _RaiseOverlayState extends State<RaiseOverlay> {
  final TextEditingController _amountController = TextEditingController();

  String? _errorText;
  bool _submitting = false;
  late int _selectedTotalBet;

  int get _callAmount => max(0, widget.currentBet - widget.myBet);
  int get _maxTotalBet => widget.myBet + widget.myChips;

  int get _minRaiseIncrement {
    if (widget.bigBlind > 0) return widget.bigBlind;
    if (widget.smallBlind > 0) return widget.smallBlind;
    return 1;
  }

  int get _minTotalBet {
    if (_maxTotalBet <= widget.currentBet) return _maxTotalBet;

    final minimum = max(
      widget.currentBet + 1,
      widget.currentBet + _minRaiseIncrement,
    );

    return min(_maxTotalBet, minimum);
  }

  /// How much you're raising on top of the current bet.
  int get _selectedRaise => max(0, _selectedTotalBet - widget.currentBet);

  @override
  void initState() {
    super.initState();
    _selectedTotalBet = _initialTotalBet();
    _syncTextFieldWithTotalBet();
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  int _initialTotalBet() {
    if (_maxTotalBet <= widget.currentBet) {
      return _maxTotalBet;
    }
    final target = max(_minTotalBet, widget.currentBet + _minRaiseIncrement);
    return target.clamp(_minTotalBet, _maxTotalBet);
  }

  int _raiseAmountForTotal(int total) => max(0, total - widget.currentBet);

  void _syncTextFieldWithTotalBet() {
    final raise = _raiseAmountForTotal(_selectedTotalBet).toString();
    _amountController.value = _amountController.value.copyWith(
      text: raise,
      selection: TextSelection.collapsed(offset: raise.length),
    );
  }

  void _updateTotalBet(int total) {
    final clamped = total.clamp(_minTotalBet, _maxTotalBet);
    setState(() {
      _selectedTotalBet = clamped;
      _syncTextFieldWithTotalBet();
      _errorText = null;
    });
  }

  /// Quick buttons now *add* to your current selection, not set an absolute value.
  void _applyQuickRaise(int raiseAmount) {
    if (_maxTotalBet <= 0 || raiseAmount <= 0) return;

    final newTotal =
        _selectedTotalBet + raiseAmount; // increment from current total bet

    _updateTotalBet(newTotal);
  }

  void _setMinRaise() => _updateTotalBet(_minTotalBet);

  void _setAllIn() => _updateTotalBet(_maxTotalBet);

  List<int> _incrementOptions() {
    final maxRaise = max(0, _maxTotalBet - widget.currentBet);

    final options = <int>{
      _minRaiseIncrement,
      max(5, _minRaiseIncrement * 3),
      max(10, _minRaiseIncrement * 5),
      max(25, _minRaiseIncrement * 10),
    }.where((value) => value > 0 && value <= maxRaise).toList()..sort();

    return options;
  }

  /// Snap slider value to a fixed number of divisions (consistent "lines").
  void _onSliderChanged(
    double value, {
    required double min,
    required double max,
  }) {
    if (max <= min) return;

    const int kDivisions = 20;
    final step = (max - min) / kDivisions;

    // Which step index are we closest to?
    final index = ((value - min) / step).round().clamp(0, kDivisions);
    final snappedValue = (min + index * step).round();

    _updateTotalBet(snappedValue);
  }

  Future<void> _submit() async {
    final raiseAmount = _selectedRaise;

    if (raiseAmount <= 0) {
      setState(() {
        _errorText = 'Raise must be greater than the current bet.';
      });
      return;
    }

    setState(() {
      _errorText = null;
      _submitting = true;
    });

    try {
      await widget.onRaise(raiseAmount);
      if (!mounted) return;
      Navigator.of(context).pop();
    } finally {
      if (mounted) {
        setState(() {
          _submitting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final colorScheme = Theme.of(context).colorScheme;
    final increments = _incrementOptions();
    final canConfirm = !_submitting && _selectedRaise > 0;

    // Slider range + consistent divisions
    final sliderMin = _minTotalBet.toDouble();
    final sliderMax = max(_minTotalBet, _maxTotalBet).toDouble();
    const int sliderDivisions = 20;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          left: 16,
          right: 16,
          top: 16,
          bottom: bottomInset + 16,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ------------------------------------------------------------
              // Header / context
              // ------------------------------------------------------------
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: colorScheme.surfaceVariant,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Choose your raise',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'You have ${widget.myChips} chips behind. '
                      'Use the slider or quick buttons to adjust your total bet.',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        _InfoPill(label: 'Your Stack', value: widget.myChips),
                        const SizedBox(width: 8),
                        _InfoPill(label: 'Needed To Call', value: _callAmount),
                        const SizedBox(width: 8),
                        _InfoPill(
                          label: 'Current Pot',
                          value: widget.potAmount,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // ------------------------------------------------------------
              // Slider for total bet
              // ------------------------------------------------------------
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Your New Total Bet'),
                      Text('$_selectedTotalBet'),
                    ],
                  ),
                  Slider(
                    value: _selectedTotalBet.toDouble().clamp(
                      sliderMin,
                      sliderMax,
                    ),
                    min: sliderMin,
                    max: sliderMax,
                    divisions: sliderMax > sliderMin ? sliderDivisions : null,
                    onChanged: sliderMax > sliderMin
                        ? (value) => _onSliderChanged(
                            value,
                            min: sliderMin,
                            max: sliderMax,
                          )
                        : null,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Raise $_selectedRaise (includes call of $_callAmount)',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // ------------------------------------------------------------
              // Quick actions
              // ------------------------------------------------------------
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ActionChip(
                    label: const Text('Min raise'),
                    onPressed: _setMinRaise,
                  ),
                  for (final inc in increments)
                    ActionChip(
                      label: Text('+ $inc'),
                      onPressed: () => _applyQuickRaise(inc),
                    ),
                  FilledButton.tonalIcon(
                    onPressed: _maxTotalBet > widget.currentBet
                        ? _setAllIn
                        : null,
                    icon: const Icon(Icons.flash_on),
                    label: Text('All in (${_maxTotalBet - widget.myBet})'),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // ------------------------------------------------------------
              // Direct numeric input
              // ------------------------------------------------------------
              TextField(
                controller: _amountController,
                keyboardType: TextInputType.number,
                onChanged: (value) {
                  if (value.trim().isEmpty) {
                    setState(() {
                      _errorText = null;
                    });
                    return;
                  }

                  final parsed = int.tryParse(value.trim());
                  if (parsed == null) {
                    setState(() {
                      _errorText = 'Please enter a whole number.';
                    });
                    return;
                  }

                  // User types the *raise* amount; convert to total bet.
                  _updateTotalBet(widget.currentBet + parsed);
                },
                decoration: InputDecoration(
                  labelText: 'Raise amount',
                  helperText: 'Chips added on top of the current bet',
                  border: const OutlineInputBorder(),
                  errorText: _errorText,
                ),
              ),
              const SizedBox(height: 16),

              // ------------------------------------------------------------
              // Actions
              // ------------------------------------------------------------
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _submitting
                          ? null
                          : () {
                              Navigator.of(context).pop();
                            },
                      child: const Text('Cancel'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: canConfirm ? _submit : null,
                      child: _submitting
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text('Confirm raise'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoPill extends StatelessWidget {
  const _InfoPill({required this.label, required this.value});

  final String label;
  final int value;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 10),
        decoration: BoxDecoration(
          color: colorScheme.surfaceTint.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: colorScheme.outlineVariant),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: Theme.of(context).textTheme.labelSmall),
            const SizedBox(height: 4),
            Text(
              '$value',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }
}
