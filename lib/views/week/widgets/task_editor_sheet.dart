import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/theme/categories.dart';
import '../../../core/utils/day_x.dart';
import '../../../core/widgets/press_scale.dart';
import '../../../data/models/task.dart';
import '../../../data/services/ai_planner.dart';
import '../../../viewmodels/settings_model.dart';
import '../../../viewmodels/task_store.dart';

/// 打开任务编辑器（新建或编辑）
Future<void> showTaskEditorSheet(
  BuildContext context, {
  Task? task,
  DateTime? initialDay,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withValues(alpha: 0.32),
    builder: (_) => TaskEditorSheet(task: task, initialDay: initialDay),
  );
}

class TaskEditorSheet extends StatefulWidget {
  const TaskEditorSheet({super.key, this.task, this.initialDay});

  final Task? task;
  final DateTime? initialDay;

  @override
  State<TaskEditorSheet> createState() => _TaskEditorSheetState();
}

class _TaskEditorSheetState extends State<TaskEditorSheet> {
  late final TextEditingController _title;
  late final FocusNode _focus;
  late final List<DateTime> _options;
  late final ScrollController _dayScroll;
  late DateTime _day;
  late String _category;

  bool get _isEdit => widget.task != null;

  /// 用户有没有手动挑过分类（挑过就不再自动猜）
  bool _categoryTouched = false;

  @override
  void initState() {
    super.initState();
    _title = TextEditingController(text: widget.task?.title ?? '');
    _focus = FocusNode();
    _category = widget.task?.category ?? 'other';
    _categoryTouched = widget.task != null;

    final today = DayX.dateOnly(DateTime.now());
    _options = List.generate(
      29,
      (i) => today.add(Duration(days: i - 7)),
    );

    _day = widget.initialDay != null
        ? DayX.dateOnly(widget.initialDay!)
        : (_isEdit ? DayX.fromKey(widget.task!.dayKey) : today);

    final idx = _options.indexWhere((d) => DayX.isSameDay(d, _day));
    _dayScroll = ScrollController(
      initialScrollOffset: math.max(0, (idx - 2) * 58).toDouble(),
    );

    // 进页面就聚焦，省一次点击
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focus.requestFocus();
    });
  }

  @override
  void dispose() {
    _title.dispose();
    _focus.dispose();
    _dayScroll.dispose();
    super.dispose();
  }

  bool get _canSave => _title.text.trim().isNotEmpty;

  Future<void> _save() async {
    final text = _title.text.trim();
    if (text.isEmpty) {
      HapticFeedback.heavyImpact();
      return;
    }
    final store = context.read<TaskStore>();
    if (_isEdit) {
      await store.updateTask(
        widget.task!.copyWith(
          title: text,
          dayKey: DayX.key(_day),
          category: _category,
        ),
      );
    } else {
      await store.add(text, _day, category: _category);
    }
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  Future<void> _delete() async {
    final store = context.read<TaskStore>();
    final task = widget.task!;
    await store.remove(task);
    if (!mounted) return;
    Navigator.of(context).pop();
    HapticFeedback.mediumImpact();
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: const Text('已删除'),
          duration: const Duration(seconds: 3),
          action: SnackBarAction(
            label: '撤销',
            textColor: Theme.of(context).colorScheme.primary,
            onPressed: () => store.restore(task),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final surface = isDark ? AppPalette.darkSurface : AppPalette.lightSurface;
    final soft = theme.colorScheme.onSurfaceVariant;
    final primary = theme.colorScheme.primary;
    final deep = AppPalette.liftFor(
      context.watch<SettingsModel>().accent.deep,
      theme.brightness,
    );
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final safeBottom = MediaQuery.paddingOf(context).bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Container(
        decoration: BoxDecoration(
          color: surface,
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(26),
          ),
        ),
        child: SafeArea(
          top: false,
          bottom: bottomInset > 0,
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(20, 10, 20, 16 + (bottomInset > 0 ? 0 : safeBottom)),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 拖动条
                Center(
                  child: Container(
                    width: 38,
                    height: 4,
                    decoration: BoxDecoration(
                      color: soft.withValues(alpha: 0.28),
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // 标题行
                Row(
                  children: [
                    Text(
                      _isEdit ? '编辑任务' : '新建任务',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontSize: 15,
                        letterSpacing: 0.2,
                      ),
                    ),
                    const Spacer(),
                    if (_isEdit)
                      PressScale(
                        scale: 0.94,
                        onTap: _delete,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 4,
                            vertical: 2,
                          ),
                          child: Text(
                            '删除',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: theme.colorScheme.error,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 6),

                // 标题输入
                TextField(
                  controller: _title,
                  focusNode: _focus,
                  autofocus: true,
                  maxLines: 3,
                  minLines: 1,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _save(),
                  onChanged: (v) => setState(() {
                    // 新建时按标题自动猜分类，用户手动挑过就不再覆盖
                    if (!_categoryTouched && !_isEdit) {
                      _category = AiPlanner.guessCategoryOf(v);
                    }
                  }),
                  cursorColor: primary,
                  cursorRadius: const Radius.circular(2),
                  style: TextStyle(
                    fontSize: 19,
                    height: 1.4,
                    fontWeight: FontWeight.w500,
                    color: theme.colorScheme.onSurface,
                  ),
                  decoration: InputDecoration(
                    hintText: '要做什么？',
                    hintStyle: TextStyle(
                      fontSize: 19,
                      height: 1.4,
                      fontWeight: FontWeight.w400,
                      color: soft.withValues(alpha: 0.5),
                    ),
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(vertical: 8),
                  ),
                ),

                const SizedBox(height: 18),
                Text(
                  '安排到',
                  style: theme.textTheme.labelSmall?.copyWith(
                    fontSize: 11.5,
                    letterSpacing: 1.2,
                  ),
                ),
                const SizedBox(height: 10),

                // 日期横向选择
                SizedBox(
                  height: 64,
                  child: ListView.separated(
                    controller: _dayScroll,
                    scrollDirection: Axis.horizontal,
                    clipBehavior: Clip.none,
                    itemCount: _options.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 8),
                    itemBuilder: (context, i) {
                      final d = _options[i];
                      final selected = DayX.isSameDay(d, _day);
                      final rel = DayX.relativeLabel(d);
                      final top = rel.isEmpty ? DayX.weekdayCnFull(d) : rel;

                      return PressScale(
                        scale: 0.94,
                        onTap: () => setState(() => _day = d),
                        child: AnimatedContainer(
                          duration: AppTokens.fast,
                          width: 54,
                          decoration: BoxDecoration(
                            color: selected
                                ? primary
                                : (isDark
                                    ? Colors.white.withValues(alpha: 0.05)
                                    : const Color(0xFFF7F2ED)),
                            borderRadius: BorderRadius.circular(15),
                            boxShadow: selected
                                ? AppTokens.glowShadow(primary)
                                : null,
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
                                  color: selected
                                      ? Colors.white.withValues(alpha: 0.92)
                                      : soft,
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
                                  color: selected
                                      ? Colors.white
                                      : theme.colorScheme.onSurface,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),

                const SizedBox(height: 18),

                // 分类
                Text(
                  '分类',
                  style: theme.textTheme.labelSmall?.copyWith(
                    fontSize: 11.5,
                    letterSpacing: 1.2,
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  height: 32,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    clipBehavior: Clip.none,
                    itemCount: Categories.all.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 8),
                    itemBuilder: (context, i) {
                      final c = Categories.all[i];
                      final selected = c.id == _category;
                      return PressScale(
                        scale: 0.94,
                        onTap: () => setState(() {
                          _category = c.id;
                          _categoryTouched = true;
                        }),
                        child: AnimatedContainer(
                          duration: AppTokens.fast,
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          decoration: BoxDecoration(
                            color: selected
                                ? c.color
                                : (isDark
                                    ? Colors.white.withValues(alpha: 0.05)
                                    : const Color(0xFFF7F2ED)),
                            borderRadius:
                                BorderRadius.circular(AppTokens.rPill),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 6,
                                height: 6,
                                decoration: BoxDecoration(
                                  color: selected ? Colors.white : c.color,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                c.label,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: selected ? Colors.white : soft,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),

                const SizedBox(height: 22),

                // 保存
                PressScale(
                  scale: 0.97,
                  onTap: _canSave ? _save : null,
                  child: AnimatedContainer(
                    duration: AppTokens.normal,
                    height: 50,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(15),
                      gradient: _canSave
                          ? LinearGradient(
                              begin: Alignment.centerLeft,
                              end: Alignment.centerRight,
                              colors: [primary, deep],
                            )
                          : null,
                      color: _canSave
                          ? null
                          : (isDark
                              ? Colors.white.withValues(alpha: 0.06)
                              : const Color(0xFFF2ECE6)),
                      boxShadow:
                          _canSave ? AppTokens.glowShadow(primary) : null,
                    ),
                    child: Center(
                      child: Text(
                        _isEdit ? '保存修改' : '添加',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.5,
                          color: _canSave ? Colors.white : soft.withValues(alpha: 0.6),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
