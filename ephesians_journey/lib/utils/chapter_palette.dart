import 'package:flutter/material.dart';

Color chapterColor(int level) {
  final colors = [
    Colors.blue.shade700,
    Colors.green.shade700,
    Colors.purple.shade700,
    Colors.orange.shade700,
    Colors.red.shade700,
    Colors.indigo.shade700,
  ];
  return colors[(level - 1).clamp(0, colors.length - 1)];
}
