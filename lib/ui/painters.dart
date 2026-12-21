import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

class FastingRingPainter extends CustomPainter {
  FastingRingPainter({
    required this.progress,
    required this.active,
    required this.overtime,
  });

  final double progress;
  final bool active;
  final bool overtime;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2 - 14;
    final track = Paint()
      ..color = const Color(0xFFD7EBE8)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 16
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(center, radius, track);

    final sweep = (progress.clamp(0.0, 1.0)) * math.pi * 2;
    if (sweep <= 0) return;

    final rect = Rect.fromCircle(center: center, radius: radius);
    final shader = ui.Gradient.sweep(
      center,
      overtime
          ? const [AppColors.amber, AppColors.gold, AppColors.amber]
          : const [AppColors.emerald, AppColors.teal, AppColors.emerald],
      const [0.0, 0.55, 1.0],
      TileMode.clamp,
      -math.pi / 2,
      math.pi * 1.5,
    );
    final glow = Paint()
      ..shader = shader
      ..style = PaintingStyle.stroke
      ..strokeWidth = 22
      ..strokeCap = StrokeCap.round
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);
    final ring = Paint()
      ..shader = shader
      ..style = PaintingStyle.stroke
      ..strokeWidth = 16
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(rect, -math.pi / 2, sweep, false, glow);
    canvas.drawArc(rect, -math.pi / 2, sweep, false, ring);

    final knobAngle = -math.pi / 2 + sweep;
    final knob = Offset(center.dx + radius * math.cos(knobAngle), center.dy + radius * math.sin(knobAngle));
    canvas.drawCircle(knob, 9, Paint()..color = Colors.white);
    canvas.drawCircle(knob, 6, Paint()..color = overtime ? AppColors.amber : AppColors.teal);
  }

  @override
  bool shouldRepaint(covariant FastingRingPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.active != active || oldDelegate.overtime != overtime;
}

class WeightChartPainter extends CustomPainter {
  WeightChartPainter({
    required this.values,
    required this.goal,
  });

  final List<double> values;
  final double? goal;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) return;
    final minV = [
      ...values,
      ?goal,
    ].reduce(math.min);
    final maxV = [
      ...values,
      ?goal,
    ].reduce(math.max);
    final span = (maxV - minV).abs() < 0.4 ? 0.4 : (maxV - minV);
    final pad = 12.0;
    Offset point(int i, double v) {
      final x = values.length == 1 ? size.width / 2 : pad + (size.width - pad * 2) * (i / (values.length - 1));
      final y = size.height - pad - ((v - minV) / span) * (size.height - pad * 2);
      return Offset(x, y);
    }

    if (goal != null) {
      final gy = point(0, goal!).dy;
      final dash = Paint()
        ..color = AppColors.amber.withValues(alpha: 0.7)
        ..strokeWidth = 1.4;
      for (var x = 0.0; x < size.width; x += 8) {
        canvas.drawLine(Offset(x, gy), Offset(x + 4, gy), dash);
      }
    }

    final path = Path()..moveTo(point(0, values.first).dx, point(0, values.first).dy);
    for (var i = 0; i < values.length - 1; i++) {
      final p0 = point(i, values[i]);
      final p1 = point(i + 1, values[i + 1]);
      final cx = (p0.dx + p1.dx) / 2;
      path.cubicTo(cx, p0.dy, cx, p1.dy, p1.dx, p1.dy);
    }
    final fill = Path.from(path)
      ..lineTo(point(values.length - 1, values.last).dx, size.height)
      ..lineTo(point(0, values.first).dx, size.height)
      ..close();
    canvas.drawPath(
      fill,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset.zero,
          Offset(0, size.height),
          [AppColors.teal.withValues(alpha: 0.28), AppColors.teal.withValues(alpha: 0.02)],
        ),
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = AppColors.emerald
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round,
    );
    for (var i = 0; i < values.length; i++) {
      final p = point(i, values[i]);
      canvas.drawCircle(p, 4.5, Paint()..color = Colors.white);
      canvas.drawCircle(p, 3.2, Paint()..color = AppColors.teal);
    }
  }

  @override
  bool shouldRepaint(covariant WeightChartPainter oldDelegate) =>
      oldDelegate.values != values || oldDelegate.goal != goal;
}
