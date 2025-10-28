import 'package:flutter/material.dart';

Color faded(Color color, double opacityFactor) {
  return color.withValues(alpha: color.a * opacityFactor);
}
