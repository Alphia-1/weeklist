import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_palette.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/theme/categories.dart';
import '../../core/utils/day_x.dart';
import '../../core/widgets/press_scale.dart';
import '../../data/services/ai_planner.dart';
import '../../viewmodels/settings_model.dart';
import '../../viewmodels/task_store.dart';
import '../settings/ai_config_sheet.dart';

/// 打开 AI 排程面板
Future<void> showAiSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withValues(alpha: 0.36),
    builder: (_) => const AiSheet(),
  );
}

class AiSheet extends StatefulWidget {
  const AiSheet({super.key});

  @override
  State<AiSheet> createState() => _AiSheetState();
}

class _AiSheetState extends State<AiSheet> {
  final _input = TextEditingController();
  final _focus = FocusNode();

  bool _loading = false;
  bool _saving = false;
  String? _warning;
  String _source = 'local';
  List<TaskDraft> _drafts = [];

  static const _samples = [
    '明天下午三点开组会两小时，周四之前交实验报告',
    '这周背完四级单词，每天半小时；周末去健身房',
    '下周一交周报，顺便把上个月的发票整理了',
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focus.requestFocus();
    });
  }

  @override
  void dispose() {
    _input.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _analyze() async {
    final text = _input.text.trim();
    if (text.isEmpty) {
      HapticFeedback.heavyImpact();
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _loading = true;
      _warning = null;
      _drafts = [];
    });

    final settings = context.read<SettingsModel>();
    final planner = AiPlanner(settings.aiConfig);
    final result = await planner.parse(text);

    if (!mounted) return;
    setState(() {
      _loading = false;
      _drafts = List.of(result.drafts);
      _source = result.source;
      _warning = result.warning;
    });
  }

  Future<void> _commit() async {
    if (_drafts.isEmpty || _saving) return;
    setState(() => _saving = true);
    final store = context.read<TaskStore>();
    final n = await store.addBatch(_drafts);
    if (!mounted) return;
    HapticFeedback.mediumImpact();
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text('已排进计划表 $n 件事'),
          duration: const Duration(seconds: 2),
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
    final settings = context.watch<SettingsModel>();

    final screenH = MediaQuery.sizeOf(context).height;
    final viewInsets = MediaQuery.viewInsetsOf(context).bottom;
    final topPad = MediaQuery.paddingOf(context).top;
    final maxH = screenH - topPad - viewInsets - 24;
    final sheetH = math.min(screenH * 0.76, math.max(320.0, maxH));

    return Padding(
      padding: EdgeInsets.only(bottom: viewInsets),
      child: Container(
        height: sheetH,
        decoration: BoxDecoration(
          color: surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
        ),
        child: Column(
          children: [
            const SizedBox(height: 10),
            // 拖动条
            Container(
              width: 38,
              height: 4,
              decoration: BoxDecoration(
                color: soft.withValues(alpha: 0.28),
                borderRadius: BorderRadius.circular(99),
              ),
            ),
            const SizedBox(height: 14),

            // 标题行
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  Container(
                    width: 26,
                    height: 26,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: primary.withValues(alpha: 0.14),
                    ),
                    child: Icon(
                      Icons.auto_awesome_rounded,
                      size: 15,
                      color: primary,
                    ),
                  ),
                  const SizedBox(width: 9),
                  Text(
                    'AI 排程',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontSize: 16,
                      letterSpacing: 0.2,
                    ),
                  ),
                  const Spacer(),
                  PressScale(
                    scale: 0.9,
                    onTap: () => Navigator.of(context).pop(),
                    child: Icon(
                      Icons.close_rounded,
                      size: 20,
                      color: soft,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 4),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  Text(
                    settings.aiReady
                        ? '用你说的话排，模型会自动分配日期'
                        : '当前用本地规则解析 · 配 API 后能听懂更复杂的话',
                    style: TextStyle(fontSize: 11.5, color: soft),
                  ),
                  const Spacer(),
                  if (!settings.aiReady)
                    PressScale(
                      scale: 0.94,
                      onTap: () => showAiConfigSheet(context),
                      child: Text(
                        '配置',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: primary,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // 输入区
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                physics: const BouncingScrollPhysics(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                      decoration: BoxDecoration(
                        color: isDark
                            ? Colors.white.withValues(alpha: 0.04)
                            : const Color(0xFFF7F2ED),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: _focus.hasFocus
                              ? primary.withValues(alpha: 0.5)
                              : Colors.transparent,
                          width: 1.2,
                        ),
                      ),
                      child: TextField(
                        controller: _input,
                        focusNode: _focus,
                        minLines: 3,
                        maxLines: 6,
                        textInputAction: TextInputAction.newline,
                        keyboardType: TextInputType.multiline,
                        cursorColor: primary,
                        style: TextStyle(
                          fontSize: 15,
                          height: 1.6,
                          color: theme.colorScheme.onSurface,
                        ),
                        decoration: InputDecoration(
                          hintText: '比如：明天下午三点开组会两小时，周四之前交实验报告',
                          hintStyle: TextStyle(
                            fontSize: 14,
                            height: 1.6,
                            color: soft.withValues(alpha: 0.55),
                          ),
                          border: InputBorder.none,
                          isDense: true,
                          contentPadding: EdgeInsets.zero,
                        ),
                      ),
                    ),

                    const SizedBox(height: 10),

                    // 示例
                    if (_drafts.isEmpty && !_loading)
                      SizedBox(
                        height: 30,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: _samples.length,
                          separatorBuilder: (_, __) => const SizedBox(width: 8),
                          itemBuilder: (context, i) => PressScale(
                            scale: 0.95,
                            haptic: false,
                            onTap: () {
                              setState(() {
                                _input.text = _samples[i];
                              });
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 11,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: primary.withValues(alpha: 0.08),
                                borderRadius:
                                    BorderRadius.circular(AppTokens.rPill),
                              ),
                              child: Text(
                                _samples[i].length > 14
                                    ? '${_samples[i].substring(0, 14)}…'
                                    : _samples[i],
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: primary.withValues(alpha: 0.9),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),

                    // 解析按钮
                    const SizedBox(height: 12),
                    PressScale(
                      scale: 0.97,
                      onTap: _loading ? null : _analyze,
                      child: Container(
                        height: 46,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(14),
                          gradient: LinearGradient(
                            colors: [
                              primary,
                              AppPalette.liftFor(
                                AppPalette.accentOf(settings.accent.key.name).deep,
                                theme.brightness,
                              ),
                            ],
                          ),
                          boxShadow: AppTokens.glowShadow(primary),
                        ),
                        child: Center(
                          child: _loading
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    valueColor:
                                        AlwaysStoppedAnimation(Colors.white),
                                  ),
                                )
                              : Text(
                                  _drafts.isEmpty ? '解析' : '重新解析',
                                  style: const TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: 1,
                                    color: Colors.white,
                                  ),
                                ),
                        ),
                      ),
                    ),

                    // 警告
                    if (_warning != null) ...[
                      const SizedBox(height: 10),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.info_outline_rounded,
                            size: 13,
                            color: soft,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              _warning!,
                              style: TextStyle(
                                fontSize: 11,
                                height: 1.5,
                                color: soft,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],

                    // 结果
                    if (_drafts.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Text(
                            '解析出 ${_drafts.length} 件',
                            style: theme.textTheme.labelSmall?.copyWith(
                              fontSize: 11.5,
                              letterSpacing: 1,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 5,
                              vertical: 1.5,
                            ),
                            decoration: BoxDecoration(
                              color: _source == 'ai'
                                  ? primary.withValues(alpha: 0.12)
                                  : soft.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(5),
                            ),
                            child: Text(
                              _source == 'ai' ? 'AI' : '本地规则',
                              style: TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.w700,
                                color: _source == 'ai' ? primary : soft,
                              ),
                            ),
                          ),
                          const Spacer(),
                          Text(
                            '点分类可改',
                            style: TextStyle(
                              fontSize: 10.5,
                              color: soft.withValues(alpha: 0.75),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      for (var i = 0; i < _drafts.length; i++)
                        _DraftTile(
                          draft: _drafts[i],
                          onDelete: () =>
                              setState(() => _drafts.removeAt(i)),
                          onCategory: (c) => setState(() {
                            _drafts[i] =
                                _drafts[i].copyWith(category: c.id);
                          }),
                        ),
                    ],
                  ],
                ),
              ),
            ),

            // 底部提交
            if (_drafts.isNotEmpty)
              Container(
                padding: EdgeInsets.fromLTRB(
                  20,
                  10,
                  20,
                  12 + MediaQuery.paddingOf(context).bottom * 0.4,
                ),
                decoration: BoxDecoration(
                  border: Border(
                    top: BorderSide(
                      color: isDark
                          ? AppPalette.darkLine
                          : AppPalette.lightLine,
                      width: 0.8,
                    ),
                  ),
                ),
                child: PressScale(
                  scale: 0.97,
                  onTap: _saving ? null : _commit,
                  child: Container(
                    height: 48,
                    decoration: BoxDecoration(
                      color: primary,
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: AppTokens.glowShadow(primary),
                    ),
                    child: Center(
                      child: Text(
                        _saving ? '正在写入…' : '全部加入计划表',
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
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

/// 一条解析结果
class _DraftTile extends StatelessWidget {
  const _DraftTile({
    required this.draft,
    required this.onDelete,
    required this.onCategory,
  });

  final TaskDraft draft;
  final VoidCallback onDelete;
  final ValueChanged<TaskCategory> onCategory;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final soft = theme.colorScheme.onSurfaceVariant;
    final cat = Categories.resolve(draft.category);

    final rel = DayX.relativeLabel(draft.day);
    final dayText = rel.isNotEmpty
        ? rel
        : '${draft.day.month}.${draft.day.day} ${DayX.weekdayCnFull(draft.day)}';

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.fromLTRB(13, 11, 8, 11),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withValues(alpha: 0.03) : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isDark ? AppPalette.darkLine : AppPalette.lightLine,
          width: 0.8,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  draft.title,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w500,
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    // 分类（可点改）
                    PopupMenuButton<TaskCategory>(
                      tooltip: '改分类',
                      padding: EdgeInsets.zero,
                      position: PopupMenuPosition.under,
                      onSelected: onCategory,
                      itemBuilder: (_) => Categories.all
                          .map(
                            (c) => PopupMenuItem<TaskCategory>(
                              value: c,
                              height: 38,
                              child: Row(
                                children: [
                                  _dot(c.color, 8),
                                  const SizedBox(width: 8),
                                  Text(
                                    c.label,
                                    style: TextStyle(fontSize: 13),
                                  ),
                                ],
                              ),
                            ),
                          )
                          .toList(),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: cat.color.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _dot(cat.color, 6),
                            const SizedBox(width: 4),
                            Text(
                              cat.label,
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w600,
                                color: cat.color,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      dayText,
                      style: TextStyle(fontSize: 11.5, color: soft),
                    ),
                    if (draft.timeLabel != null) ...[
                      const SizedBox(width: 6),
                      Text(
                        draft.timeLabel!,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: soft,
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
          PressScale(
            scale: 0.85,
            haptic: false,
            onTap: onDelete,
            child: Padding(
              padding: const EdgeInsets.all(6),
              child: Icon(
                Icons.close_rounded,
                size: 16,
                color: soft.withValues(alpha: 0.6),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _dot(Color c, double s) => Container(
        width: s,
        height: s,
        decoration: BoxDecoration(color: c, shape: BoxShape.circle),
      );
}
