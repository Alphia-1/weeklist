import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_palette.dart';
import '../../core/theme/categories.dart';
import '../../core/utils/day_x.dart';
import '../../core/widgets/press_scale.dart';
import '../../data/models/task.dart';
import '../../viewmodels/task_store.dart';

/// 打开「逾期回顾」面板。
/// [tasks] 是已经查好的未完成任务；为空就不该调用这个函数。
Future<void> showReviewSheet(BuildContext context, List<Task> tasks) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    isDismissible: true,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withValues(alpha: 0.4),
    builder: (_) => ReviewSheet(initialTasks: tasks),
  );
}

class ReviewSheet extends StatefulWidget {
  const ReviewSheet({super.key, required this.initialTasks});

  final List<Task> initialTasks;

  @override
  State<ReviewSheet> createState() => _ReviewSheetState();
}

class _ReviewSheetState extends State<ReviewSheet> {
  late List<Task> _tasks = List.of(widget.initialTasks);
  bool _busy = false;

  TaskStore get _store => context.read<TaskStore>();

  int get _oldestDays {
    if (_tasks.isEmpty) return 0;
    final today = DayX.dateOnly(DateTime.now());
    var max = 0;
    for (final t in _tasks) {
      final d = DayX.daysBetween(DayX.fromKey(t.dayKey), today);
      if (d > max) max = d;
    }
    return max;
  }

  int get _maxMoveCount =>
      _tasks.fold<int>(0, (m, t) => t.moveCount > m ? t.moveCount : m);

  Future<void> _doToday(Task t) async {
    if (_busy) return;
    setState(() => _busy = true);
    await _store.rescheduleAll([t], DateTime.now());
    if (!mounted) return;
    HapticFeedback.selectionClick();
    setState(() {
      _tasks.removeWhere((e) => e.id == t.id);
      _busy = false;
    });
    _maybeClose();
  }

  Future<void> _pickDay(Task t) async {
    final day = await _showDayPicker(context);
    if (day == null || !mounted) return;
    setState(() => _busy = true);
    await _store.rescheduleAll([t], day);
    if (!mounted) return;
    HapticFeedback.selectionClick();
    setState(() {
      _tasks.removeWhere((e) => e.id == t.id);
      _busy = false;
    });
    _maybeClose();
  }

  Future<void> _drop(Task t) async {
    if (_busy) return;
    setState(() => _busy = true);
    await _store.dropAll([t]);
    if (!mounted) return;
    HapticFeedback.mediumImpact();
    setState(() {
      _tasks.removeWhere((e) => e.id == t.id);
      _busy = false;
    });
    _maybeClose();
  }

  Future<void> _allToday() async {
    if (_busy || _tasks.isEmpty) return;
    setState(() => _busy = true);
    final n = _tasks.length;
    await _store.rescheduleAll(_tasks, DateTime.now());
    if (!mounted) return;
    HapticFeedback.mediumImpact();
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text('$n 件都挪到今天了'),
          duration: const Duration(seconds: 2),
        ),
      );
  }

  Future<void> _allDrop() async {
    if (_busy || _tasks.isEmpty) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text(
          '全部放下？',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
        ),
        content: Text(
          '这 ${_tasks.length} 件会被删掉，再也找不回来。\n'
          '如果只是暂时不想做，建议挪到某一天，而不是删掉。',
          style: const TextStyle(fontSize: 13.5, height: 1.6),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('再想想'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(
              '删掉',
              style: TextStyle(color: Theme.of(ctx).colorScheme.error),
            ),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;

    setState(() => _busy = true);
    final n = _tasks.length;
    await _store.dropAll(_tasks);
    if (!mounted) return;
    HapticFeedback.mediumImpact();
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text('放下了 $n 件'),
          duration: const Duration(seconds: 2),
        ),
      );
  }

  void _maybeClose() {
    if (_tasks.isEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) Navigator.of(context).maybePop();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final surface = isDark ? AppPalette.darkSurface : AppPalette.lightSurface;
    final soft = theme.colorScheme.onSurfaceVariant;
    final primary = theme.colorScheme.primary;
    final screenH = MediaQuery.sizeOf(context).height;

    return Container(
      constraints: BoxConstraints(maxHeight: screenH * 0.82),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 10),
            Container(
              width: 38,
              height: 4,
              decoration: BoxDecoration(
                color: soft.withValues(alpha: 0.28),
                borderRadius: BorderRadius.circular(99),
              ),
            ),
            const SizedBox(height: 16),

            // ── 头部 ──
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _tasks.isEmpty ? '都处理完了' : '有 ${_tasks.length} 件没做完',
                    style: theme.textTheme.headlineMedium?.copyWith(
                      fontSize: 23,
                      letterSpacing: -0.4,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    _tasks.isEmpty
                        ? '可以关掉了'
                        : _oldestDays <= 1
                            ? '都是昨天的事，挑几件挪过来就行'
                            : '最早的一件已经压了 $_oldestDays 天'
                                '${_maxMoveCount >= 2 ? '，有一件挪过 $_maxMoveCount 次' : ''}',
                    style: TextStyle(fontSize: 12.5, height: 1.5, color: soft),
                  ),
                  if (_tasks.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: _BulkButton(
                            label: '全部挪到今天',
                            icon: Icons.today_rounded,
                            filled: true,
                            color: primary,
                            onTap: _allToday,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _BulkButton(
                            label: '全部放下',
                            icon: Icons.delete_outline_rounded,
                            filled: false,
                            color: soft,
                            onTap: _allDrop,
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),

            const SizedBox(height: 14),

            // ── 列表 ──
            Flexible(
              child: _tasks.isEmpty
                  ? const SizedBox(height: 40)
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
                      physics: const BouncingScrollPhysics(),
                      itemCount: _tasks.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (context, i) {
                        final t = _tasks[i];
                        return _OverdueTile(
                          task: t,
                          onToday: () => _doToday(t),
                          onPickDay: () => _pickDay(t),
                          onDrop: () => _drop(t),
                        );
                      },
                    ),
            ),

            // ── 底部 ──
            if (_tasks.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 10),
                child: PressScale(
                  scale: 0.98,
                  haptic: false,
                  onTap: () => Navigator.of(context).pop(),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 11),
                    child: Center(
                      child: Text(
                        '稍后再说',
                        style: TextStyle(
                          fontSize: 13,
                          color: soft.withValues(alpha: 0.85),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────

class _OverdueTile extends StatelessWidget {
  const _OverdueTile({
    required this.task,
    required this.onToday,
    required this.onPickDay,
    required this.onDrop,
  });

  final Task task;
  final VoidCallback onToday;
  final VoidCallback onPickDay;
  final VoidCallback onDrop;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final soft = theme.colorScheme.onSurfaceVariant;
    final cat = Categories.resolve(task.category);
    final day = DayX.fromKey(task.dayKey);

    // 昨天就直接写"昨天"，更早写"11.25 周二"
    final rel = DayX.relativeLabel(day);
    final dayText = rel.isNotEmpty
        ? rel
        : '${day.month}.${day.day} ${DayX.weekdayCnFull(day)}';

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withValues(alpha: 0.035) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? AppPalette.darkLine : AppPalette.lightLine,
          width: 0.9,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(
                  color: cat.color,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 7),
              Text(
                dayText,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: soft,
                ),
              ),
              if (task.moveCount > 0) ...[
                const SizedBox(width: 5),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF0A94C).withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(5),
                  ),
                  child: Text(
                    '拖了 ${task.moveCount} 次',
                    style: const TextStyle(
                      fontSize: 9,
                      height: 1.2,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFFC77F20),
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 7),
          Text(
            task.title,
            style: theme.textTheme.bodyLarge?.copyWith(
              fontSize: 15,
              fontWeight: FontWeight.w500,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 11),
          Row(
            children: [
              Expanded(
                flex: 5,
                child: _MiniBtn(
                  label: '今天做',
                  color: theme.colorScheme.primary,
                  filled: true,
                  onTap: onToday,
                ),
              ),
              const SizedBox(width: 7),
              Expanded(
                flex: 5,
                child: _MiniBtn(
                  label: '换一天',
                  color: theme.colorScheme.primary,
                  filled: false,
                  onTap: onPickDay,
                ),
              ),
              const SizedBox(width: 7),
              Expanded(
                flex: 4,
                child: _MiniBtn(
                  label: '算了',
                  color: soft,
                  filled: false,
                  ghost: true,
                  onTap: onDrop,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MiniBtn extends StatelessWidget {
  const _MiniBtn({
    required this.label,
    required this.color,
    required this.filled,
    required this.onTap,
    this.ghost = false,
  });

  final String label;
  final Color color;
  final bool filled;
  final bool ghost;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return PressScale(
      scale: 0.95,
      haptic: false,
      onTap: onTap,
      child: Container(
        height: 34,
        decoration: BoxDecoration(
          color: filled ? color : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          border: filled || ghost
              ? null
              : Border.all(color: color.withValues(alpha: 0.35), width: 1),
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: filled ? FontWeight.w600 : FontWeight.w500,
              color: filled ? Colors.white : color,
            ),
          ),
        ),
      ),
    );
  }
}

class _BulkButton extends StatelessWidget {
  const _BulkButton({
    required this.label,
    required this.icon,
    required this.filled,
    required this.color,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool filled;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return PressScale(
      scale: 0.96,
      haptic: false,
      onTap: onTap,
      child: Container(
        height: 42,
        decoration: BoxDecoration(
          color: filled ? color : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          border: filled
              ? null
              : Border.all(color: color.withValues(alpha: 0.3), width: 1),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 15, color: filled ? Colors.white : color),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: filled ? Colors.white : color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 横向日期胶囊选择器，选未来两周内的任意一天
Future<DateTime?> _showDayPicker(BuildContext context) {
  final theme = Theme.of(context);
  final isDark = theme.brightness == Brightness.dark;
  final surface = isDark ? AppPalette.darkSurface : AppPalette.lightSurface;
  final soft = theme.colorScheme.onSurfaceVariant;
  final primary = theme.colorScheme.primary;

  final today = DayX.dateOnly(DateTime.now());
  final days = List.generate(15, (i) => today.add(Duration(days: i + 1)));

  return showModalBottomSheet<DateTime>(
    context: context,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withValues(alpha: 0.3),
    builder: (ctx) => Container(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 18),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: soft.withValues(alpha: 0.28),
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              '挪到哪天',
              style: theme.textTheme.titleMedium?.copyWith(fontSize: 15),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 64,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                clipBehavior: Clip.none,
                itemCount: days.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (context, i) {
                  final d = days[i];
                  final rel = DayX.relativeLabel(d);
                  final top = rel.isEmpty ? DayX.weekdayCnFull(d) : rel;
                  return PressScale(
                    scale: 0.94,
                    onTap: () => Navigator.of(ctx).pop(d),
                    child: Container(
                      width: 54,
                      decoration: BoxDecoration(
                        color: isDark
                            ? Colors.white.withValues(alpha: 0.05)
                            : const Color(0xFFF7F2ED),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: primary.withValues(alpha: 0.16),
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            top,
                            style: TextStyle(
                              fontSize: 10.5,
                              height: 1.1,
                              fontWeight: FontWeight.w600,
                              color: soft,
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            '${d.day}',
                            style: TextStyle(
                              fontSize: 18,
                              height: 1.0,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.4,
                              color: theme.colorScheme.onSurface,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
