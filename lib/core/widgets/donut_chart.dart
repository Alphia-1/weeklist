import 'dart:math' as math;

import 'package:flutter/material.dart';

/// 环形占比图。段与段之间留一点缝，视觉更干净。
class DonutChart extends StatelessWidget {
  const DonutChart({
    super.key,
    required this.values,
    required this.colors,
    this.size = 132,
    this.thickness = 20,
    this.trackColor,
    this.center,
  });

  final List<double> values;
  final List<Color> colors;
  final double size;
  final double thickness;
  final Color? trackColor;
  final Widget? center;

  @override
  Widget build(BuildContext context) {
    final total = values.fold<double>(0, (a, b) => a + b);

    return SizedBox(
      width: size,
      height: size,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: const Duration(milliseconds: 820),
        curve: Curves.easeOutCubic,
        builder: (context, t, _) {
          return CustomPaint(
            painter: _DonutPainter(
              values: values,
              colors: colors,
              total: total,
              progress: t,
              thickness: thickness,
              trackColor: trackColor ?? Colors.transparent,
            ),
            child: Center(child: center),
          );
        },
      ),
    );
  }
}

class _DonutPainter extends CustomPainter {
  _DonutPainter({
    required this.values,
    required this.colors,
    required this.total,
    required this.progress,
    required this.thickness,
    required this.trackColor,
  });

  final List<double> values;
  final List<Color> colors;
  final double total;
  final double progress;
  final double thickness;
  final Color trackColor;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(
      thickness / 2,
      thickness / 2,
      size.width - thickness,
      size.height - thickness,
    );

    // 轨道
    if (trackColor != Colors.transparent) {
      final track = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = thickness
        ..color = trackColor;
      canvas.drawArc(rect, 0, 2 * math.pi, false, track);
    }

    if (total <= 0) return;

    _paintSegments(canvas, rect);

    // 高光：在每段起始位置加一点白色透明叠层，做出轻微的立体感
    // （只在纯色不够时使用，这里保持扁平，跳过）
  }

  void _paintSegments(Canvas canvas, Rect rect) {
    const gap = 0.035; // 弧度
    var start = -math.pi / 2;

    for (var i = 0; i < values.length; i++) {
      final ratio = values[i] / total;
      if (ratio <= 0) continue;

      final sweep = 2 * math.pi * ratio * progress;
      if (sweep <= gap) {
        start += 2 * math.pi * ratio;
        continue;
      }

      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = thickness
        ..strokeCap = values.length == 1 ? StrokeCap.butt : StrokeCap.round
        ..color = colors[i % colors.length];

      canvas.drawArc(rect, start + gap / 2, sweep - gap, false, paint);
      start += 2 * math.pi * ratio;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutPainter old) =>
      old.progress != progress ||
      old.total != total ||
      old.values != values ||
      old.colors != colors ||
      old.thickness != thickness ||
      old.trackColor != trackColor;
}
