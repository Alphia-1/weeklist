import 'package:flutter/material.dart';

/// 一个任务分类。颜色只在这里定义，统计页饼图和任务行色点共用。
class TaskCategory {
  final String id;
  final String label;
  final Color color;

  const TaskCategory(this.id, this.label, this.color);
}

/// 六类固定分类。够用且不会让人纠结该选哪个。
class Categories {
  Categories._();

  static const work = TaskCategory('work', '工作', Color(0xFF6E9BD4));
  static const study = TaskCategory('study', '学习', Color(0xFFF0A94C));
  static const life = TaskCategory('life', '生活', Color(0xFF7FC9A6));
  static const health = TaskCategory('health', '健身', Color(0xFFF08A8A));
  static const read = TaskCategory('read', '阅读', Color(0xFFA98BE0));
  static const other = TaskCategory('other', '其他', Color(0xFFA8A29B));

  static const all = <TaskCategory>[work, study, life, health, read, other];

  /// 按 id 或中文名都能查到，容错一些（AI 有时会直接返回中文名）
  static TaskCategory resolve(String? key) {
    if (key == null || key.isEmpty) return other;
    final k = key.trim();
    for (final c in all) {
      if (c.id == k || c.label == k) return c;
    }
    return other;
  }

  static Color colorOf(String? key) => resolve(key).color;
}
