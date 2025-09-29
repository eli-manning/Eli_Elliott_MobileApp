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

    return SizedBox(
      width: 5,
      child: ElevatedButton(
        onPressed: onTap,
        style: ElevatedButton.styleFrom(

          backgroundColor: bg,
          foregroundColor: fg,
          //shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          minimumSize: Size(0, 36),         // width × height; 0 allows shrinking
          padding: EdgeInsets.symmetric(horizontal: 8),

        ),
        child: Text("Back", 
        textAlign: TextAlign.center),
      ),
    );
  }
}