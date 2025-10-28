import 'package:flutter/material.dart';

import '../../../utils/color_utils.dart';

class AncientMapPainter extends CustomPainter {
  AncientMapPainter({
    required this.points,
    required this.unlockedLevel,
  });

  final List<Offset> points;
  final int unlockedLevel;

  @override
  void paint(Canvas canvas, Size size) {
    final bg = Paint()..color = const Color(0xFFF5F0E6);
    canvas.drawRect(Offset.zero & size, bg);
    final border = Paint()
      ..color = const Color(0xFF8A6B3D)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4;
    canvas.drawRect(
      Rect.fromLTWH(8, 8, size.width - 16, size.height - 16),
      border,
    );

    if (points.length < 2) return;

    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (var i = 0; i < points.length - 1; i++) {
      final p0 = points[i];
      final p1 = points[i + 1];
      final mid = Offset((p0.dx + p1.dx) / 2, (p0.dy + p1.dy) / 2);
      path.quadraticBezierTo(p0.dx, p0.dy, mid.dx, mid.dy);
      path.quadraticBezierTo(p1.dx, p1.dy, p1.dx, p1.dy);
    }

    final pathPaint = Paint()
      ..color = faded(const Color(0xFF8A6B3D), 0.6)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(path, pathPaint);

    final fraction =
        ((unlockedLevel - 1) / (points.length - 1)).clamp(0.0, 1.0);
    final metrics = path.computeMetrics().toList();
    if (metrics.isEmpty) return;

    final metric = metrics.first;
    final length = metric.length * fraction;
    final highlight = metric.extractPath(0, length);
    final highlightPaint = Paint()
      ..color = const Color(0xFF8A6B3D)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4;
    canvas.drawPath(highlight, highlightPaint);

    final tangent = metric.getTangentForOffset(length)?.position;
    if (tangent != null) {
      final dot = Paint()..color = Colors.amber.shade700;
      canvas.drawCircle(tangent, 8, dot);
      final glow = Paint()..color = faded(Colors.amber, 0.3);
      canvas.drawCircle(tangent, 16, glow);
    }
  }

  @override
  bool shouldRepaint(covariant AncientMapPainter oldDelegate) =>
      oldDelegate.points != points ||
      oldDelegate.unlockedLevel != unlockedLevel;
}
