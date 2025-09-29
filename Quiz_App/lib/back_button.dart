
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
        ? const Color.fromARGB(255, 215, 74, 194)
        : const Color.fromARGB(255, 37, 37, 192);
    final fg = AppTheme.onBackground(isLight);

    return Align(
      alignment: Alignment.topLeft,
      child: ElevatedButton.icon(
        onPressed: onTap,
        icon: Icon(Icons.arrow_back),
        style: ElevatedButton.styleFrom(
          backgroundColor: bg,
          foregroundColor: fg,
          minimumSize: const Size(0, 36),             // allow shrinking width
          padding: const EdgeInsets.symmetric(horizontal: 8), // small padding
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,   // removes extra touch padding
        ),
        label: const Text(
          "Back",
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 14),            // smaller text
        ),
      ),
    );
  }
}