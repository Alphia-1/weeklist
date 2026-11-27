import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_palette.dart';
import '../core/theme/app_tokens.dart';
import '../core/widgets/press_scale.dart';
import '../viewmodels/settings_model.dart';
import '../viewmodels/task_store.dart';
import 'review/review_sheet.dart';
import 'settings/settings_screen.dart';
import 'stats/stats_screen.dart';
import 'week/week_screen.dart';
import 'week/widgets/task_editor_sheet.dart';

/// 应用外壳：三个页面 + 底部导航 + 悬浮添加按钮
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> with WidgetsBindingObserver {
  int _index = 0;

  /// 冷启动时是否已经尝试过弹回顾，避免每次 setState 都查一次库
  bool _launchReviewDone = false;
  DateTime? _lastReviewAt;
  late final TaskStore _store;

  static const _pages = <Widget>[
    WeekScreen(),
    StatsScreen(),
    SettingsScreen(),
  ];

  @override
  void initState() {
    super.initState();
    _store = context.read<TaskStore>();
    WidgetsBinding.instance.addObserver(this);
    // 等数据加载完成再决定要不要弹回顾
    _store.addListener(_onStoreChanged);
    if (!_store.loading) _onStoreChanged();
  }

  @override
  void dispose() {
    _store.removeListener(_onStoreChanged);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _onStoreChanged() {
    if (_store.loading || _launchReviewDone) return;
    _launchReviewDone = true;
    // 让首帧动画先走完，再弹回顾，否则会看到两层动画打架
    Future.delayed(const Duration(milliseconds: 520), () {
      if (mounted) _maybeReview(isLaunch: true);
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _maybeReview(isLaunch: false);
    }
  }

  Future<void> _maybeReview({required bool isLaunch}) async {
    if (!mounted) return;
    final settings = context.read<SettingsModel>();
    if (!settings.reviewOnLaunch) return;

    // 从后台回来时，半小时内不重复打扰
    if (!isLaunch &&
        _lastReviewAt != null &&
        DateTime.now().difference(_lastReviewAt!).inMinutes < 30) {
      return;
    }

    final store = context.read<TaskStore>();
    if (store.loading) return;

    final overdue = await store.fetchOverdue();
    if (overdue.isEmpty || !mounted) return;

    _lastReviewAt = DateTime.now();
    await showReviewSheet(context, overdue);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: (isDark
              ? SystemUiOverlayStyle.light
              : SystemUiOverlayStyle.dark)
          .copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarDividerColor: Colors.transparent,
      ),
      child: Scaffold(
        extendBody: true,
        body: IndexedStack(index: _index, children: _pages),
        floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
        floatingActionButton: _index == 0
            ? const _AddFab()
            : null,
        bottomNavigationBar: _BottomBar(
          index: _index,
          onChanged: (i) {
            if (i == _index) return;
            HapticFeedback.selectionClick();
            setState(() => _index = i);
          },
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// 底部导航
// ─────────────────────────────────────────────────────────────

class _BottomBar extends StatelessWidget {
  const _BottomBar({required this.index, required this.onChanged});

  final int index;
  final ValueChanged<int> onChanged;

  static const _items = <({IconData icon, IconData active, String label})>[
    (icon: Icons.checklist_rounded, active: Icons.checklist_rounded, label: '清单'),
    (icon: Icons.insights_outlined, active: Icons.insights_rounded, label: '统计'),
    (icon: Icons.person_outline_rounded, active: Icons.person_rounded, label: '我的'),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final surface = isDark ? AppPalette.darkSurface : AppPalette.lightSurface;
    final line = isDark ? AppPalette.darkLine : AppPalette.lightLine;

    return Container(
      decoration: BoxDecoration(
        color: surface.withValues(alpha: 0.96),
        border: Border(top: BorderSide(color: line, width: 0.8)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 58,
          child: Row(
            children: List.generate(_items.length, (i) {
              final item = _items[i];
              final selected = i == index;
              return Expanded(
                child: PressScale(
                  scale: 0.94,
                  haptic: false,
                  onTap: () => onChanged(i),
                  child: Center(
                    child: AnimatedContainer(
                      duration: AppTokens.normal,
                      curve: Curves.easeOutCubic,
                      padding: EdgeInsets.symmetric(
                        horizontal: selected ? 14 : 10,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: selected
                            ? theme.colorScheme.primary.withValues(alpha: 0.13)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(AppTokens.rPill),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            selected ? item.active : item.icon,
                            size: 22,
                            color: selected
                                ? theme.colorScheme.primary
                                : theme.colorScheme.onSurfaceVariant,
                          ),
                          AnimatedSize(
                            duration: AppTokens.normal,
                            curve: Curves.easeOutCubic,
                            child: selected
                                ? Padding(
                                    padding: const EdgeInsets.only(left: 6),
                                    child: Text(
                                      item.label,
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color: theme.colorScheme.primary,
                                      ),
                                    ),
                                  )
                                : const SizedBox.shrink(),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// 右下角添加按钮
// ─────────────────────────────────────────────────────────────

class _AddFab extends StatelessWidget {
  const _AddFab();

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    final accent = context.watch<SettingsModel>().accent;
    final primary = AppPalette.liftFor(accent.primary, brightness);
    final deep = AppPalette.liftFor(accent.deep, brightness);

    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: PressScale(
        scale: 0.9,
        onTap: () => showTaskEditorSheet(context),
        child: Container(
          width: 58,
          height: 58,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [primary, deep],
            ),
            boxShadow: AppTokens.glowShadow(primary),
          ),
          child: const Icon(
            Icons.add_rounded,
            color: Colors.white,
            size: 30,
          ),
        ),
      ),
    );
  }
}
