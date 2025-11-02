import 'package:flutter/material.dart';

import '../providers/settings_controller.dart';
import '../utils/color_utils.dart';

class SettingsSheet extends StatelessWidget {
  const SettingsSheet({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = SettingsController();

    return AnimatedBuilder(
      animation: settings,
      builder: (context, _) {
        return Container(
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: faded(Colors.white, 0.96),
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: faded(Colors.black, 0.15),
                blurRadius: 16,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.tune,
                      color: Theme.of(context).colorScheme.primary),
                  const SizedBox(width: 12),
                  Text(
                    'Journey Settings',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: const Text('Background Music'),
                subtitle: const Text(
                  'Keep a gentle, whimsical soundtrack playing during the journey.',
                ),
                value: settings.musicEnabled,
                onChanged: (value) => settings.toggleMusic(value),
              ),
              const Divider(height: 24),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: const Text('Sound Effects'),
                subtitle: const Text(
                  'Enable celebration, page flip, and reward sounds.',
                ),
                value: settings.effectsEnabled,
                onChanged: (value) => settings.toggleEffects(value),
              ),
            ],
          ),
        );
      },
    );
  }
}
