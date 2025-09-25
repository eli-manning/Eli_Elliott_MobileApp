import 'package:flutter/material.dart';
import 'app_theme.dart';

class GoBackButton extends StatelessWidget {
  const GoBackButton({
    super.key,
    required this.onTap,
  });

  final void Function() onTap;

  @override
  Widget build(BuildContext context) {
    final isLight = Theme.of(context).brightness == Brightness.light;

    final bg = isLight
        ? const Color.fromARGB(255, 192, 191, 191)
        : const Color.fromARGB(255, 65, 65, 65);
    final fg = AppTheme.onBackground(isLight);

    return ElevatedButton(
      onPressed: onTap,
      style: ElevatedButton.styleFrom(
        backgroundColor: bg,
        foregroundColor: fg,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(40)),
        padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 10),
      ),
      child: Text("Back", textAlign: TextAlign.center),
    );
  }
}