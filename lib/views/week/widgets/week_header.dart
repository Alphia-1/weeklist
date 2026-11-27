import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/utils/day_x.dart';
import '../../../core/widgets/press_scale.dart';
import '../../../viewmodels/task_store.dart';
import '../../ai/ai_sheet.dart';

/// 顶部：周号 / 月份切换 / 本周完成率
class WeekHeader extends StatelessWidget {
  const WeekHeader({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final store = context.watch<TaskStore>();
    final primary = theme.colorScheme.primary;
    final isDark = theme.brightness == Brightness.dark;
    final line = isDark ? AppPalette.darkLine : AppPalette.lightLine;

    final weekNo = DayX.isoWeekNumber(store.weekStart);
    final range = '${store.weekStart.month}.${store.weekStart.day} – '
        '${store.weekStart.add(const Duration(days: 6)).month}.'
        '${store.weekStart.add(const Duration(days: 6)).day}';

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 6, 20, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 第一行：周号 + 回到今天
          Row(
            children: [
              Text(
                '第 $weekNo 周',
                style: theme.textTheme.labelSmall?.copyWith(
                  letterSpacing: 1.6,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                range,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.65),
                  letterSpacing: 0.2,
                ),
              ),
              const Spacer(),
              AnimatedOpacity(
                opacity: store.isCurrentWeek ? 0 : 1,
                duration: AppTokens.normal,
                child: IgnorePointer(
                  ignoring: store.isCurrentWeek,
                  child: PressScale(
                    scale: 0.92,
                    onTap: store.goToday,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: primary.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(AppTokens.rPill),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.today_rounded, size: 13, color: primary),
                          const SizedBox(width: 4),
                          Text(
                            '回到本周',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 10),

          // 第二行：月份 + 左右切周
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(
                DayX.monthLabelOfWeek(store.weekStart),
                style: theme.textTheme.displayMedium?.copyWith(
                  fontSize: 30,
                  letterSpacing: -1,
                ),
              ),
              const SizedBox(width: 12),
              _ArrowButton(
                icon: Icons.chevron_left_rounded,
                onTap: () => store.shiftWeek(-1),
              ),
              const SizedBox(width: 4),
              _ArrowButton(
                icon: Icons.chevron_right_rounded,
                onTap: () => store.shiftWeek(1),
              ),
              const Spacer(),
              // AI 入口：一句话排一周
              PressScale(
                scale: 0.94,
                onTap: () => showAiSheet(context),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                  decoration: BoxDecoration(
                    color: primary.withValues(alpha: 0.11),
                    borderRadius: BorderRadius.circular(AppTokens.rPill),
                    border: Border.all(
                      color: primary.withValues(alpha: 0.2),
                      width: 0.8,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.auto_awesome_rounded,
                        size: 13,
                        color: primary,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        '排一下',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: primary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          // 第三行：进度
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              RichText(
                text: TextSpan(
                  children: [
                    TextSpan(
                      text: '${store.weekDone}',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontSize: 20,
                        color: primary,
                      ),
                    ),
                    TextSpan(
                      text: ' / ${store.weekTotal} 项完成',
                      style: theme.textTheme.bodySmall?.copyWith(fontSize: 12.5),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              Text(
                '${(store.weekRatio * 100).round()}%',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontSize: 15,
                  color: primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 7),
          _ProgressBar(ratio: store.weekRatio, line: line, primary: primary),
        ],
      ),
    );
  }
}

class _ArrowButton extends StatelessWidget {
  const _ArrowButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return PressScale(
      scale: 0.88,
      onTap: onTap,
      child: Container(
        width: 30,
        height: 30,
        decoration: BoxDecoration(
          color: theme.colorScheme.onSurface.withValues(alpha: 0.05),
          shape: BoxShape.circle,
        ),
        child: Icon(
          icon,
          size: 20,
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

class _ProgressBar extends StatelessWidget {
  const _ProgressBar({
    required this.ratio,
    required this.line,
    required this.primary,
  });

  final double ratio;
  final Color line;
  final Color primary;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        return TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: ratio.clamp(0.0, 1.0)),
          duration: const Duration(milliseconds: 620),
          curve: Curves.easeOutCubic,
          builder: (context, value, _) {
            return Stack(
              children: [
                Container(
                  height: 7,
                  decoration: BoxDecoration(
                    color: line,
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
                Container(
                  height: 7,
                  width: c.maxWidth * value,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(99),
                    gradient: LinearGradient(
                      colors: [
                        primary.withValues(alpha: 0.72),
                        primary,
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}
