import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_palette.dart';
import '../../core/utils/day_x.dart';
import '../../data/models/task.dart';
import '../../viewmodels/task_store.dart';
import 'widgets/day_card.dart';
import 'widgets/task_editor_sheet.dart';
import 'widgets/week_header.dart';

/// 首页：一整周的清单
class WeekScreen extends StatefulWidget {
  const WeekScreen({super.key});

  @override
  State<WeekScreen> createState() => _WeekScreenState();
}

class _WeekScreenState extends State<WeekScreen> {
  final ScrollController _scroll = ScrollController();
  final GlobalKey _todayKey = GlobalKey();

  late final TaskStore _store;
  DateTime? _lastWeekStart;
  bool _didAutoScroll = false;

  @override
  void initState() {
    super.initState();
    _store = context.read<TaskStore>();
    _store.addListener(_onStoreChanged);
  }

  @override
  void dispose() {
    _store.removeListener(_onStoreChanged);
    _scroll.dispose();
    super.dispose();
  }

  void _onStoreChanged() {
    // 切周：回到这一周的顶部
    if (_lastWeekStart == null ||
        !DayX.isSameDay(_lastWeekStart!, _store.weekStart)) {
      _lastWeekStart = _store.weekStart;
      _didAutoScroll = false;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scroll.hasClients) _scroll.jumpTo(0);
      });
    }

    // 首帧数据到位后，把"今天"滚进视野
    if (!_store.loading && !_didAutoScroll) {
      _didAutoScroll = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final ctx = _todayKey.currentContext;
        if (ctx == null) return;
        Scrollable.ensureVisible(
          ctx,
          duration: Duration.zero,
          alignment: 0.02,
        );
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<TaskStore>();
    final theme = Theme.of(context);
    final accent = theme.colorScheme.primary;

    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          const SizedBox(height: 6),
          const WeekHeader(),
          Expanded(
            child: store.loading
                ? const _WeekSkeleton()
                : SingleChildScrollView(
                    controller: _scroll,
                    physics: const BouncingScrollPhysics(
                      parent: AlwaysScrollableScrollPhysics(),
                    ),
                    padding: const EdgeInsets.fromLTRB(16, 2, 16, 132),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final day in store.days)
                          DayCard(
                            key: DayX.isToday(day)
                                ? _todayKey
                                : ValueKey(DayX.key(day)),
                            day: day,
                            tasks: store.tasksOf(day),
                            isToday: DayX.isToday(day),
                            accent: accent,
                            onToggle: (t) => _toggle(t),
                            onEdit: (t) => showTaskEditorSheet(
                              context,
                              task: t,
                            ),
                            onAdd: () => showTaskEditorSheet(
                              context,
                              initialDay: day,
                            ),
                            onDropTask: (t) => _move(t, day),
                            onMovePendingToToday:
                                DayX.isToday(day) ? null : () => _movePending(day),
                          ),
                        const _WeekFooter(),
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Future<void> _toggle(Task t) async {
    await _store.toggle(t);
  }

  Future<void> _move(Task t, DateTime day) async {
    if (t.dayKey == DayX.key(day)) return;
    await _store.moveTo(t, day);
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          duration: const Duration(milliseconds: 1600),
          content: Text(
            '已挪到 ${day.month}月${day.day}日 ${DayX.weekdayCnFull(day)}',
          ),
        ),
      );
  }

  /// 把某一天所有没做完的一次性挪到今天
  Future<void> _movePending(DateTime day) async {
    final pending = _store.tasksOf(day).where((t) => !t.done).toList();
    if (pending.isEmpty) return;
    final n = await _store.rescheduleAll(pending, DateTime.now());
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          duration: const Duration(milliseconds: 1900),
          content: Text('$n 件没做完的已挪到今天'),
        ),
      );
  }
}

/// 加载骨架：只用静态色块，避免闪烁
class _WeekSkeleton extends StatelessWidget {
  const _WeekSkeleton();

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final line = isDark ? AppPalette.darkLine : AppPalette.lightLine;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 2, 16, 120),
      child: Column(
        children: List.generate(
          3,
          (i) => Container(
            height: 132,
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: line.withValues(alpha: 0.45),
              borderRadius: BorderRadius.circular(22),
            ),
          ),
        ),
      ),
    );
  }
}

/// 列表末尾的一句小结
class _WeekFooter extends StatelessWidget {
  const _WeekFooter();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final store = context.watch<TaskStore>();
    final text = store.weekTotal == 0
        ? '这一周还是空白的'
        : (store.weekRatio >= 1
            ? '全清。这一周你赢了。'
            : '还差 ${store.weekTotal - store.weekDone} 件，慢慢来。');

    return Padding(
      padding: const EdgeInsets.only(top: 6, bottom: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 4,
            height: 4,
            decoration: BoxDecoration(
              color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.35),
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 8),
          Text(
            text,
            style: theme.textTheme.bodySmall?.copyWith(
              fontSize: 12,
              color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.7),
            ),
          ),
        ],
      ),
    );
  }
}
