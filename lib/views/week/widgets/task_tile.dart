import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_palette.dart';
import '../../../core/widgets/check_circle.dart';
import '../../../data/models/task.dart';

/// 一行任务：圆圈负责勾选，文字负责编辑，长按负责拖到别的天。
class TaskTile extends StatelessWidget {
  const TaskTile({
    super.key,
    required this.task,
    required this.accent,
    required this.onToggle,
    required this.onEdit,
    this.dragging = false,
  });

  final Task task;
  final Color accent;
  final VoidCallback onToggle;
  final VoidCallback onEdit;
  final bool dragging;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final done = task.done;

    final row = Row(
      children: [
        // 勾选区（触区比视觉大一圈）
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            HapticFeedback.selectionClick();
            onToggle();
          },
          child: Padding(
            padding: const EdgeInsets.fromLTRB(0, 11, 11, 11),
            child: CheckCircle(checked: done, color: accent, size: 23),
          ),
        ),
        // 标题区
        Expanded(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onEdit,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: AnimatedDefaultTextStyle(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOut,
                style: theme.textTheme.bodyLarge!.copyWith(
                  fontSize: 15,
                  height: 1.3,
                  color: done
                      ? theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.62)
                      : theme.colorScheme.onSurface,
                  decoration: done ? TextDecoration.lineThrough : TextDecoration.none,
                  decorationColor:
                      theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.5),
                  decorationThickness: 1.4,
                  fontWeight: done ? FontWeight.w400 : FontWeight.w500,
                ),
                child: Text(task.title),
              ),
            ),
          ),
        ),
      ],
    );

    if (dragging) {
      return Opacity(opacity: 0.35, child: row);
    }
    return row;
  }
}

/// 拖拽时跟随手指的"幽灵卡片"
class TaskDragFeedback extends StatelessWidget {
  const TaskDragFeedback({
    super.key,
    required this.task,
    required this.width,
  });

  final Task task;
  final double width;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return Material(
      color: Colors.transparent,
      child: Container(
        width: width,
        margin: const EdgeInsets.symmetric(horizontal: 4),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: isDark ? AppPalette.darkSurface : AppPalette.lightSurface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: theme.colorScheme.primary.withValues(alpha: 0.5),
            width: 1.2,
          ),
          boxShadow: const [
            BoxShadow(color: Color(0x33000000), blurRadius: 18, offset: Offset(0, 8)),
          ],
        ),
        child: Row(
          children: [
            CheckCircle(
              checked: task.done,
              color: theme.colorScheme.primary,
              size: 21,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                task.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyMedium?.copyWith(fontSize: 14.5),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
