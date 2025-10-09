import 'package:flutter/material.dart';
import 'app_theme.dart';

class GoBackButton extends StatelessWidget {
  const GoBackButton({
    super.key,
    required this.onTap,
    required this.isLightMode,
  });

  final void Function() onTap;
  final bool isLightMode;
  @override
  Widget build(BuildContext context) {
    final bg = isLightMode
        ? const Color.fromARGB(255, 37, 37, 192)
        : const Color.fromARGB(255, 215, 74, 194);
    final fg = AppTheme.onBackground(isLightMode);

    return Align(
      alignment: Alignment.topLeft,
      child: ElevatedButton.icon(
        onPressed: onTap,
        icon: Icon(
          Icons.arrow_back,
          size: 18,
          color: isLightMode ? Colors.white : fg,
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: bg,
          foregroundColor: fg,
          
          minimumSize: const Size(0, 36), // allow shrinking width
          padding: const EdgeInsets.symmetric(horizontal: 8), // small padding
          tapTargetSize:
              MaterialTapTargetSize.shrinkWrap, // removes extra touch padding
        ),
        label: Text(
          "Back",
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 14,
            color: isLightMode ? Colors.white : fg,
          ),
        ),
      ),
    );
  }
}
