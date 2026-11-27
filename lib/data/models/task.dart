/// 一条任务。
///
/// 数据表设计刻意保持扁平：一条任务只属于某一天（dayKey），
/// 这样「按周查询」就是 BETWEEN 两个日期键，够快也够简单。
class Task {
  final int? id;
  final String title;

  /// 所属日期，格式 `yyyy-MM-dd`
  final String dayKey;

  final bool done;

  /// 同一天内的排序权重，越小越靠前
  final int sortOrder;

  /// 创建时间（毫秒），用作兜底排序
  final int createdAt;

  /// 完成时间（毫秒）
  final int? doneAt;

  /// 分类 id，见 Categories
  final String category;

  /// 这件被推迟过几次。用来识别"一直在躲的事"。
  final int moveCount;

  const Task({
    this.id,
    required this.title,
    required this.dayKey,
    this.done = false,
    this.sortOrder = 0,
    required this.createdAt,
    this.doneAt,
    this.category = 'other',
    this.moveCount = 0,
  });

  Task copyWith({
    int? id,
    String? title,
    String? dayKey,
    bool? done,
    int? sortOrder,
    int? createdAt,
    int? doneAt,
    String? category,
    int? moveCount,
    bool clearDoneAt = false,
  }) {
    return Task(
      id: id ?? this.id,
      title: title ?? this.title,
      dayKey: dayKey ?? this.dayKey,
      done: done ?? this.done,
      sortOrder: sortOrder ?? this.sortOrder,
      createdAt: createdAt ?? this.createdAt,
      doneAt: clearDoneAt ? null : (doneAt ?? this.doneAt),
      category: category ?? this.category,
      moveCount: moveCount ?? this.moveCount,
    );
  }

  Map<String, Object?> toMap() {
    return {
      'id': id,
      'title': title,
      'day_key': dayKey,
      'is_done': done ? 1 : 0,
      'sort_order': sortOrder,
      'created_at': createdAt,
      'done_at': doneAt,
      'category': category,
      'move_count': moveCount,
    };
  }

  factory Task.fromMap(Map<String, Object?> m) {
    return Task(
      id: m['id'] as int?,
      title: (m['title'] as String?) ?? '',
      dayKey: (m['day_key'] as String?) ?? '',
      done: (m['is_done'] as int? ?? 0) == 1,
      sortOrder: (m['sort_order'] as int?) ?? 0,
      createdAt: (m['created_at'] as int?) ?? 0,
      doneAt: m['done_at'] as int?,
      category: (m['category'] as String?) ?? 'other',
      moveCount: (m['move_count'] as int?) ?? 0,
    );
  }
}
