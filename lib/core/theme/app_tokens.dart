import 'package:flutter/material.dart';

/// 设计令牌：间距 / 圆角 / 阴影 / 动画时长。
/// 统一放这里，页面里不要再出现魔法数字。
class AppTokens {
  AppTokens._();

  // 间距（8pt 栅格）
  static const double s4 = 4;
  static const double s8 = 8;
  static const double s12 = 12;
  static const double s16 = 16;
  static const double s20 = 20;
  static const double s24 = 24;
  static const double s32 = 32;

  // 圆角
  static const double rCard = 22;
  static const double rRow = 14;
  static const double rPill = 999;

  // 动画时长
  static const Duration fast = Duration(milliseconds: 160);
  static const Duration normal = Duration(milliseconds: 260);
  static const Duration slow = Duration(milliseconds: 420);

  /// 卡片投影：非常克制，只用来"托起"白卡，不做夸张悬浮
  static List<BoxShadow> cardShadow(Brightness b) {
    if (b == Brightness.dark) {
      return const [
        BoxShadow(
          color: Color(0x33000000),
          blurRadius: 18,
          offset: Offset(0, 6),
        ),
      ];
    }
    return const [
      BoxShadow(
        color: Color(0x0F6B5847),
        blurRadius: 20,
        offset: Offset(0, 8),
      ),
    ];
  }

  /// 主按钮投影：带一点主色，让按钮"发光"
  static List<BoxShadow> glowShadow(Color primary) {
    return [
      BoxShadow(
        color: primary.withValues(alpha: 0.32),
        blurRadius: 20,
        offset: const Offset(0, 8),
      ),
      BoxShadow(
        color: primary.withValues(alpha: 0.18),
        blurRadius: 6,
        offset: const Offset(0, 2),
      ),
    ];
  }
}
