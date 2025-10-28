import 'package:flutter/widgets.dart';

List<Offset> mapPoints(BoxConstraints constraints, bool desktop) {
  if (desktop) {
    return [
      Offset(constraints.maxWidth * 0.12, constraints.maxHeight * 0.28),
      Offset(constraints.maxWidth * 0.32, constraints.maxHeight * 0.12),
      Offset(constraints.maxWidth * 0.60, constraints.maxHeight * 0.28),
      Offset(constraints.maxWidth * 0.80, constraints.maxHeight * 0.52),
      Offset(constraints.maxWidth * 0.48, constraints.maxHeight * 0.72),
      Offset(constraints.maxWidth * 0.18, constraints.maxHeight * 0.58),
    ];
  }
  return [
    Offset(constraints.maxWidth * 0.20, constraints.maxHeight * 0.25),
    Offset(constraints.maxWidth * 0.40, constraints.maxHeight * 0.15),
    Offset(constraints.maxWidth * 0.65, constraints.maxHeight * 0.30),
    Offset(constraints.maxWidth * 0.75, constraints.maxHeight * 0.55),
    Offset(constraints.maxWidth * 0.50, constraints.maxHeight * 0.70),
    Offset(constraints.maxWidth * 0.25, constraints.maxHeight * 0.60),
  ];
}
