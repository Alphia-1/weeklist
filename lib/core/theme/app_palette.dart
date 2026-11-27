import 'package:flutter/material.dart';

/// 主题强调色键值
enum AccentKey { coral, lilac, ocean }

/// 一套强调色：主色 / 浅底 / 深色（用于按压与渐变）
class Accent {
  final AccentKey key;
  final String label;
  final Color primary;
  final Color soft;
  final Color deep;

  const Accent({
    required this.key,
    required this.label,
    required this.primary,
    required this.soft,
    required this.deep,
  });
}

/// 全局调色板。所有颜色都从这里取，禁止在页面里写死十六进制。
class AppPalette {
  // ── 三套强调色 ────────────────────────────────────────────────
  static const Accent coral = Accent(
    key: AccentKey.coral,
    label: '珊瑚橘',
    primary: Color(0xFFFF7A59),
    soft: Color(0xFFFFEDE7),
    deep: Color(0xFFE85C39),
  );

  static const Accent lilac = Accent(
    key: AccentKey.lilac,
    label: '雾紫',
    primary: Color(0xFF9B7EDE),
    soft: Color(0xFFF1EBFC),
    deep: Color(0xFF7B5CC4),
  );

  static const Accent ocean = Accent(
    key: AccentKey.ocean,
    label: '雾蓝',
    primary: Color(0xFF6E9BD4),
    soft: Color(0xFFE9F0FA),
    deep: Color(0xFF4A79B4),
  );

  static const List<Accent> accents = [coral, lilac, ocean];

  static Accent accentOf(String? key) {
    return accents.firstWhere(
      (a) => a.key.name == key,
      orElse: () => coral,
    );
  }

  // ── 浅色底 ────────────────────────────────────────────────────
  static const Color lightBg = Color(0xFFFAF6F2); // 暖白，不用纯白
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightInk = Color(0xFF231E1A); // 主文字
  static const Color lightInkSoft = Color(0xFF8B8078); // 次要文字
  static const Color lightLine = Color(0xFFF0EAE3); // 分隔/描边

  // ── 深色底 ────────────────────────────────────────────────────
  static const Color darkBg = Color(0xFF14100E);
  static const Color darkSurface = Color(0xFF1E1917);
  static const Color darkInk = Color(0xFFF4EEE8);
  static const Color darkInkSoft = Color(0xFF9C9189);
  static const Color darkLine = Color(0xFF2B2421);

  /// 深色模式下把强调色提亮一点，避免糊在黑底上
  static Color liftFor(Color c, Brightness b) {
    if (b == Brightness.dark) {
      return Color.lerp(c, Colors.white, 0.18)!;
    }
    return c;
  }
}
