import 'package:flutter/material.dart';

import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/theme/categories.dart';
import '../../../core/utils/day_x.dart';
import '../../../core/widgets/press_scale.dart';
import '../../../data/models/task.dart';
import 'task_tile.dart';

/// 一天的卡片：大号日期 + 任务清单。
/// 今天那张卡会描边 + 顶部微微透出主色，一眼能找到。
class DayCard extends StatefulWidget {
  const DayCard({
    super.key,
    required this.day,
    required this.tasks,
    required this.isToday,
    required this.accent,
    required this.onToggle,
    required this.onEdit,
    required this.onAdd,
    required this.onDropTask,
    this.onMovePendingToToday,
    this.initialLimit = 5,
  });

  final DateTime day;
  final List<Task> tasks;
  final bool isToday;
  final Color accent;
  final ValueChanged<Task> onToggle;
  final ValueChanged<Task> onEdit;
  final VoidCallback onAdd;
  final ValueChanged<Task> onDropTask;

  /// 过去的日子还有没做完的，点这条把剩下的一起挪到今天
  final VoidCallback? onMovePendingToToday;

  final int initialLimit;

  @override
  State<DayCard> createState() => _DayCardState();
}

class _DayCardState extends State<DayCard> {
  bool _expanded = false;
  bool _hovering = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final surface = isDark ? AppPalette.darkSurface : AppPalette.lightSurface;
    final soft = theme.colorScheme.onSurfaceVariant;
    final tasks = widget.tasks;
    final total = tasks.length;
    final done = tasks.where((t) => t.done).length;

    final needFold = total > widget.initialLimit && !_expanded;
    final visible = needFold ? tasks.take(widget.initialLimit).toList() : tasks;
    final hiddenCount = total - visible.length;

    // 过去的日子才有"没做完"这个概念
    final _isPast = DayX.dateOnly(widget.day)
        .isBefore(DayX.dateOnly(DateTime.now()));

    return DragTarget<Task>(
      onWillAcceptWithDetails: (d) => d.data.dayKey != DayX.key(widget.day),
      onAcceptWithDetails: (d) => widget.onDropTask(d.data),
      onMove: (_) {
        if (!_hovering) setState(() => _hovering = true);
      },
      onLeave: (_) {
        if (_hovering) setState(() => _hovering = false);
      },
      builder: (context, candidate, rejected) {
        final hovering = candidate.isNotEmpty;
        final borderColor = hovering
            ? widget.accent
            : (widget.isToday
                ? widget.accent.withValues(alpha: 0.5)
                : (isDark ? AppPalette.darkLine : AppPalette.lightLine));

        return AnimatedScale(
          scale: hovering ? 1.012 : 1.0,
          duration: AppTokens.fast,
          child: Container(
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppTokens.rCard),
              border: Border.all(
                color: borderColor,
                width: (hovering || widget.isToday) ? 1.3 : 0.8,
              ),
              boxShadow: AppTokens.cardShadow(theme.brightness),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppTokens.rCard),
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: (widget.isToday || hovering)
                        ? [
                            Color.lerp(surface, widget.accent, 0.07)!,
                            surface,
                            surface,
                          ]
                        : [surface, surface],
                    stops: const [0.0, 0.35, 1.0],
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // ── 卡头 ──
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Text(
                            '${widget.day.day}',
                            style: theme.textTheme.displayMedium?.copyWith(
                              fontSize: 30,
                              height: 1.0,
                              letterSpacing: -1,
                              color: widget.isToday
                                  ? widget.accent
                                  : theme.colorScheme.onSurface,
                            ),
                          ),
                          const SizedBox(width: 9),
                          Padding(
                            padding: const EdgeInsets.only(top: 5),
                            child: Text(
                              DayX.weekdayCnFull(widget.day),
                              style: theme.textTheme.bodySmall?.copyWith(
                                fontSize: 12,
                                letterSpacing: 0.3,
                              ),
                            ),
                          ),
                          if (widget.isToday) ...[
                            const SizedBox(width: 7),
                            Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2.5,
                                ),
                                decoration: BoxDecoration(
                                  color: widget.accent.withValues(alpha: 0.14),
                                  borderRadius:
                                      BorderRadius.circular(AppTokens.rPill),
                                ),
                                child: Text(
                                  '今天',
                                  style: TextStyle(
                                    fontSize: 10,
                                    height: 1.1,
                                    fontWeight: FontWeight.w700,
                                    color: widget.accent,
                                  ),
                                ),
                              ),
                            ),
                          ],
                          const Spacer(),
                          if (total > 0)
                            Text(
                              '$done/$total',
                              style: theme.textTheme.bodySmall?.copyWith(
                                fontSize: 12,
                                color: done == total && total > 0
                                    ? widget.accent
                                    : soft,
                                fontWeight: done == total && total > 0
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                              ),
                            ),
                        ],
                      ),

                      const SizedBox(height: 8),

                      // ── 任务列表 ──
                      if (total == 0)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          child: Text(
                            widget.isToday ? '今天还空着，加一件小事？' : '空着',
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontSize: 13,
                              color: soft.withValues(alpha: 0.62),
                            ),
                          ),
                        )
                      else
                        ...visible.map(
                          (t) => LongPressDraggable<Task>(
                            data: t,
                            delay: const Duration(milliseconds: 260),
                            dragAnchorStrategy: pointerDragAnchorStrategy,
                            feedback: TaskDragFeedback(
                              task: t,
                              width:
                                  MediaQuery.sizeOf(context).width - 72,
                            ),
                            childWhenDragging: TaskTile(
                              task: t,
                              accent: Categories.colorOf(t.category),
                              onToggle: () {},
                              onEdit: () {},
                              dragging: true,
                            ),
                            onDragStarted: () =>
                                setState(() => _hovering = false),
                            child: TaskTile(
                              task: t,
                              accent: Categories.colorOf(t.category),
                              onToggle: () => widget.onToggle(t),
                              onEdit: () => widget.onEdit(t),
                            ),
                          ),
                        ),

                      // ── 折叠 ──
                      if (needFold)
                        PressScale(
                          scale: 0.96,
                          haptic: false,
                          onTap: () => setState(() => _expanded = true),
                          child: Padding(
                            padding: const EdgeInsets.only(top: 4, bottom: 2),
                            child: Text(
                              '还有 $hiddenCount 条 · 展开',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: widget.accent.withValues(alpha: 0.85),
                              ),
                            ),
                          ),
                        )
                      else if (_expanded && total > widget.initialLimit)
                        PressScale(
                          scale: 0.96,
                          haptic: false,
                          onTap: () => setState(() => _expanded = false),
                          child: Padding(
                            padding: const EdgeInsets.only(top: 4, bottom: 2),
                            child: Text(
                              '收起',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: soft.withValues(alpha: 0.8),
                              ),
                            ),
                          ),
                        ),

                      // ── 过去的日子还有没做完的 ──
                      if (_isPast && total > done)
                        Padding(
                          padding: const EdgeInsets.only(top: 2, bottom: 2),
                          child: PressScale(
                            scale: 0.98,
                            haptic: false,
                            onTap: widget.onMovePendingToToday,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 11,
                                vertical: 9,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFE08A3C)
                                    .withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(11),
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.history_rounded,
                                    size: 14,
                                    color: Color(0xFFD07E30),
                                  ),
                                  const SizedBox(width: 7),
                                  Text(
                                    '${total - done} 件没做完',
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w500,
                                      color: Color(0xFFC97A2E),
                                    ),
                                  ),
                                  const Spacer(),
                                  const Text(
                                    '挪到今天',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFFC97A2E),
                                    ),
                                  ),
                                  const SizedBox(width: 1),
                                  const Icon(
                                    Icons.chevron_right_rounded,
                                    size: 15,
                                    color: Color(0xFFC97A2E),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),

                      // ── 添加 ──
                      PressScale(
                        scale: 0.98,
                        onTap: widget.onAdd,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 9),
                          child: Row(
                            children: [
                              Icon(
                                Icons.add_rounded,
                                size: 17,
                                color: soft.withValues(alpha: 0.8),
                              ),
                              const SizedBox(width: 7),
                              Text(
                                '添加任务',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                  color: soft.withValues(alpha: 0.8),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
