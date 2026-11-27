import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_palette.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/widgets/press_scale.dart';
import '../../data/repositories/task_repository.dart';
import '../../data/services/update_checker.dart';
import '../../viewmodels/settings_model.dart';
import '../../viewmodels/task_store.dart';
import 'ai_config_sheet.dart';
import 'update_sheet.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final settings = context.watch<SettingsModel>();
    final store = context.watch<TaskStore>();
    final soft = theme.colorScheme.onSurfaceVariant;

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 120),
        physics: const BouncingScrollPhysics(),
        children: [
          Text(
            '我的',
            style: theme.textTheme.displayMedium?.copyWith(fontSize: 30),
          ),
          const SizedBox(height: 18),

          // ── 用户卡 ──
          _Group(
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        theme.colorScheme.primary.withValues(alpha: 0.85),
                        theme.colorScheme.primary.withValues(alpha: 0.45),
                      ],
                    ),
                  ),
                  child: const Icon(
                    Icons.self_improvement_rounded,
                    color: Colors.white,
                    size: 26,
                  ),
                ),
                const SizedBox(width: 14),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '我的一周',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '已记录 ${store.weekTotal} 件事 · 完成 ${store.weekDone} 件',
                      style: TextStyle(fontSize: 12, color: soft),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 22),
          _SectionLabel('外观'),
          const SizedBox(height: 8),

          _Group(
            child: Column(
              children: [
                // 主题色
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    children: [
                      Text(
                        '主题色',
                        style: theme.textTheme.bodyLarge?.copyWith(fontSize: 14.5),
                      ),
                      const Spacer(),
                      for (final a in AppPalette.accents)
                        Padding(
                          padding: const EdgeInsets.only(left: 12),
                          child: _AccentDot(
                            accent: a,
                            selected: settings.accent.key == a.key,
                            onTap: () => settings.setAccent(a),
                          ),
                        ),
                    ],
                  ),
                ),
                _Hairline(),
                // 深色模式
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '深色模式',
                        style: theme.textTheme.bodyLarge?.copyWith(fontSize: 14.5),
                      ),
                      const SizedBox(height: 10),
                      _Segmented<ThemeMode>(
                        value: settings.themeMode,
                        options: const [
                          (ThemeMode.system, '跟随系统'),
                          (ThemeMode.light, '浅色'),
                          (ThemeMode.dark, '深色'),
                        ],
                        onChanged: settings.setThemeMode,
                      ),
                    ],
                  ),
                ),
                _Hairline(),
                // 字号
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '字号',
                        style: theme.textTheme.bodyLarge?.copyWith(fontSize: 14.5),
                      ),
                      const SizedBox(height: 10),
                      _Segmented<double>(
                        value: settings.fontScale,
                        options: const [
                          (1.0, '标准'),
                          (1.1, '稍大'),
                          (1.22, '大'),
                        ],
                        onChanged: settings.setFontScale,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 22),
          _SectionLabel('提醒'),
          const SizedBox(height: 8),

          _Group(
            child: Column(
              children: [
                _SwitchRow(
                  label: '每晚提醒',
                  hint: '到点提醒收尾，一天只敲一次',
                  timeLabel: settings.reminderLabel,
                  value: settings.reminderEnabled,
                  onChanged: settings.setReminderEnabled,
                  onTapTime: () => _pickTime(
                    context,
                    hour: settings.reminderHour,
                    minute: settings.reminderMinute,
                    onPicked: settings.setReminderTime,
                  ),
                ),
                const _Hairline(),
                _SwitchRow(
                  label: '周日复盘',
                  hint: '每周日提醒把这周收个尾',
                  timeLabel: '周日 ${settings.weeklyLabel}',
                  value: settings.weeklyEnabled,
                  onChanged: settings.setWeeklyEnabled,
                  onTapTime: () => _pickTime(
                    context,
                    hour: settings.weeklyHour,
                    minute: settings.weeklyMinute,
                    onPicked: settings.setWeeklyTime,
                  ),
                ),
                const _Hairline(),
                _SwitchRow(
                  label: '启动时回顾逾期',
                  hint: '打开时问一句要不要把没做的挪过来',
                  value: settings.reviewOnLaunch,
                  onChanged: settings.setReviewOnLaunch,
                ),
              ],
            ),
          ),

          const SizedBox(height: 22),
          _SectionLabel('AI 与更新'),
          const SizedBox(height: 8),

          _Group(
            child: Column(
              children: [
                _ActionRow(
                  icon: Icons.auto_awesome_rounded,
                  label: 'AI 排程',
                  hint: settings.aiReady ? '已连接' : '未配置 · 用本地规则',
                  onTap: () => showAiConfigSheet(context),
                ),
                const _Hairline(),
                _ActionRow(
                  icon: Icons.system_update_rounded,
                  label: '检查更新',
                  hint: 'v${AppVersion.name}',
                  onTap: () => showUpdateSheet(context),
                ),
              ],
            ),
          ),

          const SizedBox(height: 22),
          _SectionLabel('数据'),
          const SizedBox(height: 8),

          _Group(
            child: Column(
              children: [
                _ActionRow(
                  icon: Icons.file_download_outlined,
                  label: '导出备份',
                  hint: '复制为 JSON 文本',
                  onTap: () => _export(context),
                ),
                _Hairline(),
                _ActionRow(
                  icon: Icons.info_outline_rounded,
                  label: '数据存储',
                  hint: '全部在本机，不上传',
                  onTap: () {
                    ScaffoldMessenger.of(context)
                      ..clearSnackBars()
                      ..showSnackBar(
                        const SnackBar(
                          content: Text('所有任务保存在手机本地数据库，卸载 App 即消失'),
                          duration: Duration(seconds: 3),
                        ),
                      );
                  },
                ),
              ],
            ),
          ),

          const SizedBox(height: 22),
          _SectionLabel('关于'),
          const SizedBox(height: 8),

          _Group(
            child: Column(
              children: [
                _ActionRow(
                  icon: Icons.favorite_border_rounded,
                  label: 'WeekList',
                  hint: 'v1.0.0 · 单机版',
                  onTap: () {},
                ),
                _Hairline(),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Text(
                    '一周一周地过。不是每一天都要赢。',
                    style: TextStyle(
                      fontSize: 12,
                      height: 1.7,
                      color: soft.withValues(alpha: 0.75),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _export(BuildContext context) async {
    final repo = TaskRepository();
    final tasks = await repo.all();
    final payload = {
      'app': 'weeklist',
      'version': 1,
      'exported_at': DateTime.now().toIso8601String(),
      'count': tasks.length,
      'tasks': tasks.map((t) => t.toMap()).toList(),
    };
    final text = const JsonEncoder.withIndent('  ').convert(payload);
    await Clipboard.setData(ClipboardData(text: text));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text('已复制 ${tasks.length} 条任务到剪贴板'),
          duration: const Duration(seconds: 3),
        ),
      );
  }
}

// ─────────────────────────────────────────────────────────────

/// 时间选择：走系统组件，强制 24 小时制（中文习惯）
Future<void> _pickTime(
  BuildContext context, {
  required int hour,
  required int minute,
  required void Function(int hour, int minute) onPicked,
}) async {
  final picked = await showTimePicker(
    context: context,
    initialTime: TimeOfDay(hour: hour, minute: minute),
    helpText: '选个时间',
    cancelText: '取消',
    confirmText: '好',
    builder: (ctx, child) => MediaQuery(
      data: MediaQuery.of(ctx).copyWith(alwaysUse24HourFormat: true),
      child: child ?? const SizedBox.shrink(),
    ),
  );
  if (picked != null) {
    onPicked(picked.hour, picked.minute);
  }
}

/// 带开关的设置行
class _SwitchRow extends StatelessWidget {
  const _SwitchRow({
    required this.label,
    required this.value,
    required this.onChanged,
    this.hint,
    this.timeLabel,
    this.onTapTime,
  });

  final String label;
  final String? hint;
  final bool value;
  final ValueChanged<bool> onChanged;
  final String? timeLabel;
  final VoidCallback? onTapTime;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final soft = theme.colorScheme.onSurfaceVariant;
    final primary = theme.colorScheme.primary;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 11),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: theme.textTheme.bodyLarge?.copyWith(fontSize: 14.5),
                ),
                if (hint != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    hint!,
                    style: TextStyle(fontSize: 11, color: soft),
                  ),
                ],
              ],
            ),
          ),
          if (timeLabel != null && onTapTime != null)
            PressScale(
              scale: 0.94,
              haptic: false,
              onTap: onTapTime,
              child: Container(
                margin: const EdgeInsets.only(right: 10),
                padding:
                    const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                decoration: BoxDecoration(
                  color: primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  timeLabel!,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: primary,
                  ),
                ),
              ),
            ),
          _Toggle(value: value, onChanged: onChanged),
        ],
      ),
    );
  }
}

/// 自己画的开关：高度小一点，圆角更圆，和整体调性一致
class _Toggle extends StatelessWidget {
  const _Toggle({required this.value, required this.onChanged});

  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final primary = theme.colorScheme.primary;

    return PressScale(
      scale: 0.9,
      onTap: () => onChanged(!value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 190),
        curve: Curves.easeOut,
        width: 46,
        height: 27,
        decoration: BoxDecoration(
          color: value
              ? primary
              : (isDark
                  ? Colors.white.withValues(alpha: 0.12)
                  : const Color(0xFFE3DAD1)),
          borderRadius: BorderRadius.circular(99),
        ),
        child: AnimatedAlign(
          duration: const Duration(milliseconds: 190),
          curve: Curves.easeOut,
          alignment: value ? Alignment.centerRight : Alignment.centerLeft,
          child: Padding(
            padding: const EdgeInsets.all(3),
            child: Container(
              width: 21,
              height: 21,
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.16),
                    blurRadius: 4,
                    offset: const Offset(0, 1),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Text(
        text,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              fontSize: 11.5,
              letterSpacing: 1.4,
            ),
      ),
    );
  }
}

class _Group extends StatelessWidget {
  const _Group({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: isDark ? AppPalette.darkSurface : AppPalette.lightSurface,
        borderRadius: BorderRadius.circular(AppTokens.rCard),
        boxShadow: AppTokens.cardShadow(theme.brightness),
      ),
      child: child,
    );
  }
}

class _Hairline extends StatelessWidget {
  const _Hairline();

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      height: 0.8,
      color: isDark ? AppPalette.darkLine : AppPalette.lightLine,
    );
  }
}

class _AccentDot extends StatelessWidget {
  const _AccentDot({
    required this.accent,
    required this.selected,
    required this.onTap,
  });

  final Accent accent;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return PressScale(
      scale: 0.9,
      onTap: onTap,
      child: AnimatedContainer(
        duration: AppTokens.fast,
        width: 28,
        height: 28,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: accent.primary,
          border: Border.all(
            color: selected
                ? accent.primary.withValues(alpha: 0.35)
                : Colors.transparent,
            width: 4,
          ),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: accent.primary.withValues(alpha: 0.4),
                    blurRadius: 10,
                    spreadRadius: 1,
                  ),
                ]
              : null,
        ),
        child: selected
            ? const Icon(Icons.check_rounded, color: Colors.white, size: 14)
            : null,
      ),
    );
  }
}

class _Segmented<T> extends StatelessWidget {
  const _Segmented({
    required this.value,
    required this.options,
    required this.onChanged,
  });

  final T value;
  final List<(T, String)> options;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final primary = theme.colorScheme.primary;
    final soft = theme.colorScheme.onSurfaceVariant;

    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: isDark
            ? Colors.white.withValues(alpha: 0.05)
            : const Color(0xFFF5EFE9),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: options.map((o) {
          final selected = o.$1 == value;
          return Expanded(
            child: PressScale(
              scale: 0.96,
              haptic: false,
              onTap: () => onChanged(o.$1),
              child: AnimatedContainer(
                duration: AppTokens.fast,
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(
                  color: selected
                      ? (isDark ? AppPalette.darkSurface : Colors.white)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(9),
                  boxShadow: selected
                      ? [
                          BoxShadow(
                            color: Colors.black.withValues(
                              alpha: isDark ? 0.3 : 0.06,
                            ),
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          ),
                        ]
                      : null,
                ),
                child: Center(
                  child: Text(
                    o.$2,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                      color: selected ? primary : soft,
                    ),
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _ActionRow extends StatelessWidget {
  const _ActionRow({
    required this.icon,
    required this.label,
    required this.hint,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String hint;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final soft = theme.colorScheme.onSurfaceVariant;
    return PressScale(
      scale: 0.985,
      haptic: false,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Row(
          children: [
            Icon(icon, size: 19, color: soft),
            const SizedBox(width: 12),
            Text(
              label,
              style: theme.textTheme.bodyLarge?.copyWith(fontSize: 14.5),
            ),
            const Spacer(),
            Text(hint, style: TextStyle(fontSize: 11.5, color: soft)),
            const SizedBox(width: 4),
            Icon(
              Icons.chevron_right_rounded,
              size: 17,
              color: soft.withValues(alpha: 0.6),
            ),
          ],
        ),
      ),
    );
  }
}
