import 'package:flutter/material.dart';

/// 手绘的勾选圆：空心圈 → 主色实心 + 白色对勾（带描边生长动画）。
///
/// 勾选动画是这个 App 使用频率最高的反馈，所以自己画而不是用 Icon，
/// 这样才能控制"描边从 0 生长到 1"的过程。
class CheckCircle extends StatefulWidget {
  const CheckCircle({
    super.key,
    required this.checked,
    required this.color,
    this.size = 24,
  });

  final bool checked;
  final Color color;
  final double size;

  @override
  State<CheckCircle> createState() => _CheckCircleState();
}

class _CheckCircleState extends State<CheckCircle>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 300),
    value: widget.checked ? 1 : 0,
  );

  @override
  void didUpdateWidget(covariant CheckCircle old) {
    super.didUpdateWidget(old);
    if (old.checked != widget.checked) {
      if (widget.checked) {
        _c.forward();
      } else {
        _c.reverse();
      }
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) {
          return CustomPaint(
            painter: _CheckPainter(
              progress: _c.value,
              color: widget.color,
              // 未勾选时用同色系的淡环，一眼能看出这条属于哪个分类
              ringColor: widget.color.withValues(alpha: 0.42),
            ),
          );
        },
      ),
    );
  }
}

class _CheckPainter extends CustomPainter {
  _CheckPainter({
    required this.progress,
    required this.color,
    required this.ringColor,
  });

  /// 0 = 空心，1 = 完全勾上
  final double progress;
  final Color color;
  final Color ringColor;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final center = Offset(w / 2, w / 2);
    final radius = w / 2 - 1.2;

    // 底层圆圈
    final ringPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..color = Color.lerp(ringColor, color, progress)!;
    canvas.drawCircle(center, radius, ringPaint);

    // 填充：从 0.55 开始涨，避免一勾就"砰"地满
    final fillT = ((progress - 0.05) / 0.55).clamp(0.0, 1.0);
    if (fillT > 0) {
      final fillPaint = Paint()..color = color;
      canvas.drawCircle(center, radius * Curves.easeOutBack.transform(fillT), fillPaint);
    }

    // 对勾：后半段生长
    final tickT = ((progress - 0.35) / 0.65).clamp(0.0, 1.0);
    if (tickT > 0) {
      final p1 = Offset(w * 0.28, w * 0.52);
      final p2 = Offset(w * 0.44, w * 0.68);
      final p3 = Offset(w * 0.73, w * 0.36);

      final tickPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.11
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = Colors.white;

      final path = Path()..moveTo(p1.dx, p1.dy);
      if (tickT <= 0.45) {
        final t = tickT / 0.45;
        final mid = Offset.lerp(p1, p2, t)!;
        path.lineTo(mid.dx, mid.dy);
      } else {
        path.lineTo(p2.dx, p2.dy);
        final t = (tickT - 0.45) / 0.55;
        final end = Offset.lerp(p2, p3, Curves.easeOut.transform(t))!;
        path.lineTo(end.dx, end.dy);
      }
      canvas.drawPath(path, tickPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _CheckPainter old) =>
      old.progress != progress || old.color != color || old.ringColor != ringColor;
}
