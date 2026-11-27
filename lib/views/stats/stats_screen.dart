import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_palette.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/theme/categories.dart';
import '../../core/utils/day_x.dart';
import '../../core/widgets/donut_chart.dart';
import '../../core/widgets/ring_progress.dart';
import '../../viewmodels/task_store.dart';

/// 统计页：本周完成率 + 七天分布 + 近 30 天趋势
class StatsScreen extends StatelessWidget {
  const StatsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final store = context.watch<TaskStore>();
    final primary = theme.colorScheme.primary;
    final isDark = theme.brightness == Brightness.dark;
    final soft = theme.colorScheme.onSurfaceVariant;
    final line = isDark ? AppPalette.darkLine : AppPalette.lightLine;

    final ratio = store.weekRatio;
    final pct = (ratio * 100).round();

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 120),
        physics: const BouncingScrollPhysics(),
        children: [
          // ── 标题 ──
          Text(
            '统计',
            style: theme.textTheme.displayMedium?.copyWith(fontSize: 30),
          ),
          const SizedBox(height: 4),
          Text(
            store.weekTotal == 0
                ? '这一周还没有数据'
                : '本周你完成了 ${store.weekDone} 件，共 ${store.weekTotal} 件',
            style: theme.textTheme.bodySmall?.copyWith(fontSize: 13),
          ),
          const SizedBox(height: 20),

          // ── 主卡：环形 + 关键数字 ──
          Container(
            padding: const EdgeInsets.fromLTRB(20, 22, 20, 18),
            decoration: BoxDecoration(
              color: isDark ? AppPalette.darkSurface : AppPalette.lightSurface,
              borderRadius: BorderRadius.circular(AppTokens.rCard),
              boxShadow: AppTokens.cardShadow(theme.brightness),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    RingProgress(
                      ratio: ratio,
                      color: primary,
                      trackColor: line,
                      size: 118,
                      strokeWidth: 11,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '$pct%',
                            style: theme.textTheme.displayMedium?.copyWith(
                              fontSize: 27,
                              letterSpacing: -1,
                              color: primary,
                            ),
                          ),
                          Text(
                            '完成率',
                            style: TextStyle(
                              fontSize: 10.5,
                              letterSpacing: 1,
                              color: soft,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 22),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _MiniStat(
                            label: '已完成',
                            value: '${store.weekDone}',
                            unit: '件',
                            color: theme.colorScheme.onSurface,
                          ),
                          const SizedBox(height: 12),
                          _MiniStat(
                            label: '还差',
                            value: '${store.weekTotal - store.weekDone}',
                            unit: '件',
                            color: soft,
                          ),
                          const SizedBox(height: 12),
                          _MiniStat(
                            label: '日均',
                            value: (store.weekDone == 0
                                    ? '0'
                                    : (store.weekDone / 7).toStringAsFixed(1)),
                            unit: '件/天',
                            color: soft,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Divider(color: line, height: 1),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: _FootStat(
                        icon: Icons.local_fire_department_rounded,
                        iconColor: const Color(0xFFFF8A4C),
                        label: '连续全清',
                        value: store.fullClearStreak == 0
                            ? '还没开始'
                            : '${store.fullClearStreak} 天',
                      ),
                    ),
                    Container(width: 0.8, height: 26, color: line),
                    Expanded(
                      child: _FootStat(
                        icon: Icons.emoji_events_rounded,
                        iconColor: primary,
                        label: '最佳一天',
                        value: store.bestDay == null
                            ? '—'
                            : '${DayX.weekdayCn(store.bestDay!.day)} '
                                '${store.bestDay!.done}/${store.bestDay!.total}',
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // ── 本周七天 ──
          _Card(
            title: '本周分布',
            trailing: '柱高 = 当天完成比例',
            child: SizedBox(
              height: 126,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final s in store.weekStats)
                    Expanded(
                      child: _DayBar(
                        stat: s,
                        accent: primary,
                        isToday: DayX.isToday(s.day),
                      ),
                    ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),

          // ── 分类分布 ──
          _CategoryCard(store: store, lineColor: line),

          const SizedBox(height: 16),

          // ── 近 30 天 ──
          _Card(
            title: '近 30 天',
            trailing: '每天完成比例',
            child: Column(
              children: [
                SizedBox(
                  height: 96,
                  child: TrendChart(
                    data: store.recent,
                    accent: primary,
                    lineColor: line,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '30 天前',
                      style: TextStyle(fontSize: 10.5, color: soft),
                    ),
                    Text(
                      '今天',
                      style: TextStyle(fontSize: 10.5, color: soft),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // ── 一句话总结 ──
          _SummaryCard(store: store),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────

class _Card extends StatelessWidget {
  const _Card({required this.title, required this.child, this.trailing});

  final String title;
  final String? trailing;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
      decoration: BoxDecoration(
        color: isDark ? AppPalette.darkSurface : AppPalette.lightSurface,
        borderRadius: BorderRadius.circular(AppTokens.rCard),
        boxShadow: AppTokens.cardShadow(theme.brightness),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                title,
                style: theme.textTheme.titleMedium?.copyWith(fontSize: 14.5),
              ),
              const Spacer(),
              if (trailing != null)
                Text(
                  trailing!,
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontSize: 10.5,
                    color: theme.colorScheme.onSurfaceVariant
                        .withValues(alpha: 0.7),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({
    required this.label,
    required this.value,
    required this.unit,
    required this.color,
  });

  final String label;
  final String value;
  final String unit;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final soft = theme.colorScheme.onSurfaceVariant;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        SizedBox(
          width: 44,
          child: Text(
            label,
            style: TextStyle(fontSize: 11.5, color: soft),
          ),
        ),
        Text(
          value,
          style: theme.textTheme.titleLarge?.copyWith(
            fontSize: 19,
            letterSpacing: -0.4,
            color: color,
          ),
        ),
        const SizedBox(width: 3),
        Text(unit, style: TextStyle(fontSize: 10.5, color: soft)),
      ],
    );
  }
}

class _FootStat extends StatelessWidget {
  const _FootStat({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final Color iconColor;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final soft = theme.colorScheme.onSurfaceVariant;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(icon, size: 15, color: iconColor),
        const SizedBox(width: 5),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: TextStyle(fontSize: 10, color: soft)),
            const SizedBox(height: 2),
            Text(
              value,
              style: theme.textTheme.titleMedium?.copyWith(fontSize: 13),
            ),
          ],
        ),
      ],
    );
  }
}

class _DayBar extends StatelessWidget {
  const _DayBar({
    required this.stat,
    required this.accent,
    required this.isToday,
  });

  final DayStat stat;
  final Color accent;
  final bool isToday;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final soft = theme.colorScheme.onSurfaceVariant;
    final hasData = stat.total > 0;
    final target = hasData ? (0.16 + stat.ratio * 0.84) * 76 : 3.0;

    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        Text(
          hasData ? '${stat.done}' : '',
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w600,
            color: isToday ? accent : soft.withValues(alpha: 0.8),
          ),
        ),
        const SizedBox(height: 5),
        TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: target),
          duration: Duration(milliseconds: 520 + stat.day.weekday * 40),
          curve: Curves.easeOutCubic,
          builder: (context, h, _) {
            return Container(
              width: isToday ? 20 : 17,
              height: h,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(7),
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: stat.isFull && hasData
                      ? [accent, accent.withValues(alpha: 0.75)]
                      : [
                          accent.withValues(alpha: isToday ? 0.85 : 0.42),
                          accent.withValues(alpha: isToday ? 0.6 : 0.2),
                        ],
                ),
              ),
            );
          },
        ),
        const SizedBox(height: 8),
        Text(
          DayX.weekdayCn(stat.day),
          style: TextStyle(
            fontSize: 11,
            fontWeight: isToday ? FontWeight.w700 : FontWeight.w500,
            color: isToday ? accent : soft,
          ),
        ),
      ],
    );
  }
}

/// 近 30 天完成比例的面积折线
class TrendChart extends StatelessWidget {
  const TrendChart({
    super.key,
    required this.data,
    required this.accent,
    required this.lineColor,
  });

  final List<DayStat> data;
  final Color accent;
  final Color lineColor;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 900),
      curve: Curves.easeOutCubic,
      builder: (context, t, _) {
        return CustomPaint(
          painter: _TrendPainter(
            ratios: data.map((e) => e.ratio).toList(),
            accent: accent,
            lineColor: lineColor,
            progress: t,
          ),
          size: Size.infinite,
        );
      },
    );
  }
}

class _TrendPainter extends CustomPainter {
  _TrendPainter({
    required this.ratios,
    required this.accent,
    required this.lineColor,
    required this.progress,
  });

  final List<double> ratios;
  final Color accent;
  final Color lineColor;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    if (ratios.isEmpty) return;

    final w = size.width;
    final h = size.height;

    // 三条水平参考线
    final grid = Paint()
      ..color = lineColor
      ..strokeWidth = 0.8;
    for (var i = 0; i <= 2; i++) {
      final y = h * (i / 2) * 0.92 + 2;
      canvas.drawLine(Offset(0, y), Offset(w, y), grid);
    }

    final n = ratios.length;
    final pts = <Offset>[];
    for (var i = 0; i < n; i++) {
      final x = n == 1 ? 0.0 : w * i / (n - 1);
      final y = h - 4 - ratios[i].clamp(0.0, 1.0) * (h - 12);
      pts.add(Offset(x, y));
    }

    // 平滑路径（Catmull-Rom → 三次贝塞尔）
    final path = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (var i = 0; i < pts.length - 1; i++) {
      final p0 = i == 0 ? pts[i] : pts[i - 1];
      final p1 = pts[i];
      final p2 = pts[i + 1];
      final p3 = i + 2 < pts.length ? pts[i + 2] : p2;
      final c1 = Offset(p1.dx + (p2.dx - p0.dx) / 6, p1.dy + (p2.dy - p0.dy) / 6);
      final c2 = Offset(p2.dx - (p3.dx - p1.dx) / 6, p2.dy - (p3.dy - p1.dy) / 6);
      path.cubicTo(c1.dx, c1.dy, c2.dx, c2.dy, p2.dx, p2.dy);
    }

    // 用 progress 做"从左到右画出"的观感：用 clip 截断
    canvas.save();
    canvas.clipRect(Rect.fromLTWH(0, 0, w * progress, h));

    final fill = Path.from(path)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          accent.withValues(alpha: 0.26),
          accent.withValues(alpha: 0.0),
        ],
      ).createShader(Rect.fromLTWH(0, 0, w, h));
    canvas.drawPath(fill, fillPaint);

    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = accent;
    canvas.drawPath(path, stroke);

    // 最后一个点加个实心圆
    final lastVisible = (n * progress).floor().clamp(0, n - 1);
    if (progress > 0.05) {
      final p = pts[lastVisible];
      canvas.drawCircle(p, 3.4, Paint()..color = accent);
      canvas.drawCircle(
        p,
        6.4,
        Paint()..color = accent.withValues(alpha: 0.18),
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _TrendPainter old) =>
      old.progress != progress || old.ratios != ratios || old.accent != accent;
}

/// 分类分布：环形图 + 排行
class _CategoryCard extends StatelessWidget {
  const _CategoryCard({required this.store, required this.lineColor});

  final TaskStore store;
  final Color lineColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final soft = theme.colorScheme.onSurfaceVariant;
    final counts = store.categoryCounts;

    final entries = counts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final total = entries.fold<int>(0, (s, e) => s + e.value);

    if (entries.isEmpty) {
      return _Card(
        title: '分类分布',
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14),
          child: Row(
            children: [
              Icon(
                Icons.donut_large_rounded,
                size: 18,
                color: soft.withValues(alpha: 0.6),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  '勾掉几件任务就能看到分布。每条任务都有分类，圆圈的颜色就是分类色。',
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.6,
                    color: soft.withValues(alpha: 0.85),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    final cats = entries.map((e) => Categories.resolve(e.key)).toList();
    final values = entries.map((e) => e.value.toDouble()).toList();
    final colors = cats.map((c) => c.color).toList();

    return _Card(
      title: '分类分布',
      trailing: '本周已完成 $total 件',
      child: Row(
        children: [
          DonutChart(
            values: values,
            colors: colors,
            size: 118,
            thickness: 19,
            trackColor: lineColor,
            center: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '$total',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontSize: 22,
                    letterSpacing: -0.5,
                  ),
                ),
                Text(
                  '件',
                  style: TextStyle(fontSize: 9.5, color: soft),
                ),
              ],
            ),
          ),
          const SizedBox(width: 18),
          Expanded(
            child: Column(
              children: [
                for (var i = 0; i < entries.length; i++)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 3),
                    child: Row(
                      children: [
                        Container(
                          width: 7,
                          height: 7,
                          decoration: BoxDecoration(
                            color: colors[i],
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 7),
                        Text(
                          cats[i].label,
                          style: TextStyle(
                            fontSize: 12,
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          '${entries[i].value}',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                        SizedBox(
                          width: 40,
                          child: Text(
                            '${(entries[i].value / total * 100).round()}%',
                            textAlign: TextAlign.right,
                            style: TextStyle(fontSize: 10.5, color: soft),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.store});

  final TaskStore store;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final primary = theme.colorScheme.primary;

    final ratio = store.weekRatio;
    final String line;
    if (store.weekTotal == 0) {
      line = '还没有任务。先随便写三件想做的事，比定一个完美的计划有用。';
    } else if (ratio >= 1) {
      line = '全部勾完了。别急着加新的，空着也是一种完成。';
    } else if (ratio >= 0.7) {
      line = '稳。剩下那几件，挑最想做的先动。';
    } else if (ratio >= 0.4) {
      line = '过半了。注意别把重活都堆到周日晚上。';
    } else {
      line = '任务比时间多。可以砍掉一半，剩下的才做得完。';
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppTokens.rCard),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isDark
              ? [
                  primary.withValues(alpha: 0.16),
                  primary.withValues(alpha: 0.06),
                ]
              : [
                  primary.withValues(alpha: 0.1),
                  primary.withValues(alpha: 0.03),
                ],
        ),
        border: Border.all(color: primary.withValues(alpha: 0.16)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.auto_awesome_rounded, size: 16, color: primary),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              line,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontSize: 13.5,
                height: 1.6,
                color: theme.colorScheme.onSurface.withValues(alpha: 0.86),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
