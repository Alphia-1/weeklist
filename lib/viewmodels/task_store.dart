import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/utils/day_x.dart';
import '../data/models/task.dart';
import '../data/repositories/task_repository.dart';
import '../data/services/ai_planner.dart';

/// 单日统计快照
class DayStat {
  final DateTime day;
  final int total;
  final int done;

  const DayStat({required this.day, required this.total, required this.done});

  double get ratio => total == 0 ? 0 : done / total;
  bool get isFull => total > 0 && done == total;
  bool get isEmpty => total == 0;
}

/// 全局唯一的任务状态源。
///
/// 页面只读这里的字段、只调这里的方法，保证"一处改动，全界面同步"。
class TaskStore extends ChangeNotifier {
  final TaskRepository _repo;

  TaskStore({TaskRepository? repo}) : _repo = repo ?? TaskRepository();

  // ── 当前周 ────────────────────────────────────────────────────
  DateTime _weekStart = DayX.mondayOf(DateTime.now());
  DateTime get weekStart => _weekStart;
  List<DateTime> get days => DayX.weekDays(_weekStart);
  bool get isCurrentWeek =>
      DayX.isSameDay(_weekStart, DayX.mondayOf(DateTime.now()));

  final Map<String, List<Task>> _byDay = {};
  bool _loading = true;
  bool get loading => _loading;

  // ── 统计缓存 ──────────────────────────────────────────────────
  List<DayStat> _recent = [];
  List<DayStat> get recent => _recent;

  int _fullClearStreak = 0;
  int get fullClearStreak => _fullClearStreak;

  // ── 派生数据 ──────────────────────────────────────────────────

  List<Task> tasksOf(DateTime day) => _byDay[DayX.key(day)] ?? const [];

  DayStat statOf(DateTime day) {
    final list = tasksOf(day);
    return DayStat(
      day: day,
      total: list.length,
      done: list.where((t) => t.done).length,
    );
  }

  List<DayStat> get weekStats => days.map(statOf).toList();

  int get weekTotal => weekStats.fold(0, (s, e) => s + e.total);
  int get weekDone => weekStats.fold(0, (s, e) => s + e.done);
  double get weekRatio => weekTotal == 0 ? 0 : weekDone / weekTotal;

  /// 本周最佳的一天（完成任务数最多）
  DayStat? get bestDay {
    DayStat? best;
    for (final s in weekStats) {
      if (s.done == 0) continue;
      if (best == null || s.done > best.done) best = s;
    }
    return best;
  }

  /// 本周各分类的已完成任务数，用于饼图
  Map<String, int> get categoryCounts {
    final map = <String, int>{};
    for (final day in days) {
      for (final t in tasksOf(day)) {
        if (!t.done) continue;
        map[t.category] = (map[t.category] ?? 0) + 1;
      }
    }
    return map;
  }

  // ── 生命周期 ──────────────────────────────────────────────────

  Future<void> init() async {
    try {
      await _loadWeek();
      await _refreshStats();
    } catch (_) {
      // 数据库异常也放行，宁可显示空列表也不要白屏卡住
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> _loadWeek() async {
    final from = DayX.key(_weekStart);
    final to = DayX.key(_weekStart.add(const Duration(days: 6)));
    final list = await _repo.tasksBetween(from, to);

    _byDay.clear();
    for (final d in days) {
      _byDay[DayX.key(d)] = [];
    }
    for (final t in list) {
      _byDay.putIfAbsent(t.dayKey, () => []).add(t);
    }
    // 已完成沉底：未完成在前，保持原有 sortOrder
    for (final key in _byDay.keys) {
      _byDay[key]!.sort((a, b) {
        if (a.done != b.done) return a.done ? 1 : -1;
        final c = a.sortOrder.compareTo(b.sortOrder);
        return c != 0 ? c : a.createdAt.compareTo(b.createdAt);
      });
    }
  }

  Future<void> _refreshStats() async {
    // 最近 30 天，用于统计页趋势图
    final today = DayX.dateOnly(DateTime.now());
    final from = DayX.key(today.subtract(const Duration(days: 29)));
    final to = DayX.key(today);
    final list = await _repo.tasksBetween(from, to);

    final bucket = <String, List<Task>>{};
    for (final t in list) {
      bucket.putIfAbsent(t.dayKey, () => []).add(t);
    }

    _recent = List.generate(30, (i) {
      final d = from.isEmpty ? today : today.subtract(Duration(days: 29 - i));
      final items = bucket[DayX.key(d)] ?? const <Task>[];
      return DayStat(
        day: d,
        total: items.length,
        done: items.where((t) => t.done).length,
      );
    });

    // 连续"全清"天数：从今天往回数，遇到空白天或未清空即停
    var streak = 0;
    for (var i = _recent.length - 1; i >= 0; i--) {
      final s = _recent[i];
      if (s.isEmpty) break;
      if (s.isFull) {
        streak++;
      } else {
        break;
      }
    }
    _fullClearStreak = streak;
  }

  // ── 操作 ──────────────────────────────────────────────────────

  Future<void> shiftWeek(int delta) async {
    _weekStart = _weekStart.add(Duration(days: 7 * delta));
    _loading = true;
    notifyListeners();
    await _loadWeek();
    _loading = false;
    notifyListeners();
  }

  Future<void> goToday() async {
    final target = DayX.mondayOf(DateTime.now());
    if (DayX.isSameDay(target, _weekStart)) return;
    _weekStart = target;
    _loading = true;
    notifyListeners();
    await _loadWeek();
    _loading = false;
    notifyListeners();
  }

  Future<void> toggle(Task task) async {
    if (task.id == null) return;
    final next = task.copyWith(
      done: !task.done,
      doneAt: task.done ? null : DateTime.now().millisecondsSinceEpoch,
      clearDoneAt: task.done,
    );
    await _repo.update(next);
    await _loadWeek();
    notifyListeners();
    unawaited(_refreshStatsAndNotify());
  }

  Future<void> add(String title, DateTime day, {String category = 'other'}) async {
    final key = DayX.key(day);
    final order = await _repo.nextSortOrder(key);
    final created = Task(
      title: title.trim(),
      dayKey: key,
      createdAt: DateTime.now().millisecondsSinceEpoch,
      sortOrder: order,
      category: category,
    );
    await _repo.insert(created);

    // 如果新增的日期不在当前周，自动跳到那一周，避免"加了却看不见"
    final monday = DayX.mondayOf(day);
    if (!DayX.isSameDay(monday, _weekStart)) {
      _weekStart = monday;
    }
    await _loadWeek();
    notifyListeners();
    unawaited(_refreshStatsAndNotify());
  }

  /// AI 排程批量落库。返回实际写入条数。
  Future<int> addBatch(List<TaskDraft> drafts) async {
    if (drafts.isEmpty) return 0;

    final now = DateTime.now().millisecondsSinceEpoch;
    // 同一天内保持顺序，用本地计数器而不是每条查一次库
    final orderCounter = <String, int>{};

    for (final d in drafts) {
      final key = DayX.key(d.day);
      final order = orderCounter[key] ?? await _repo.nextSortOrder(key);
      orderCounter[key] = order + 1;

      await _repo.insert(
        Task(
          title: d.finalTitle,
          dayKey: key,
          createdAt: now,
          sortOrder: order,
          category: d.category,
        ),
      );
    }

    // 跳到最早那条所在的周，让用户看到结果
    DateTime earliest = drafts.first.day;
    for (final d in drafts) {
      if (d.day.isBefore(earliest)) earliest = d.day;
    }
    _weekStart = DayX.mondayOf(earliest);

    await _loadWeek();
    notifyListeners();
    unawaited(_refreshStatsAndNotify());
    return drafts.length;
  }

  Future<void> updateTask(Task task) async {
    await _repo.update(task);
    await _loadWeek();
    notifyListeners();
    unawaited(_refreshStatsAndNotify());
  }

  Future<void> remove(Task task) async {
    if (task.id == null) return;
    await _repo.delete(task.id!);
    await _loadWeek();
    notifyListeners();
    unawaited(_refreshStatsAndNotify());
  }

  /// 恢复一条被删除的任务（撤销用），保留原 id 顺序特征
  Future<void> restore(Task task) async {
    final copy = Task(
      title: task.title,
      dayKey: task.dayKey,
      done: task.done,
      sortOrder: task.sortOrder,
      createdAt: task.createdAt,
      doneAt: task.doneAt,
    );
    await _repo.insert(copy);
    await _loadWeek();
    notifyListeners();
    unawaited(_refreshStatsAndNotify());
  }

  /// 把任务挪到另一天
  Future<void> moveTo(Task task, DateTime newDay) async {
    if (task.id == null) return;
    if (task.dayKey == DayX.key(newDay)) return;
    final order = await _repo.nextSortOrder(DayX.key(newDay));
    await _repo.update(
      task.copyWith(
        dayKey: DayX.key(newDay),
        sortOrder: order,
        moveCount: task.moveCount + 1,
      ),
    );
    await _loadWeek();
    notifyListeners();
    unawaited(_refreshStatsAndNotify());
  }

  // ── 逾期处理 ──────────────────────────────────────────────────

  /// 今天还没勾的数量（用于提醒文案和卡片提示）
  int get todayPendingCount {
    final today = DayX.dateOnly(DateTime.now());
    return tasksOf(today).where((t) => !t.done).length;
  }

  /// 过去 [days] 天（不含今天）还没勾的任务，越早的排越前
  Future<List<Task>> fetchOverdue({int days = 7}) async {
    final today = DayX.dateOnly(DateTime.now());
    final from = today.subtract(Duration(days: days));
    final to = today.subtract(const Duration(days: 1));
    final list = await _repo.tasksBetween(DayX.key(from), DayX.key(to));
    final pending = list.where((t) => !t.done).toList()
      ..sort((a, b) {
        final c = a.dayKey.compareTo(b.dayKey);
        if (c != 0) return c;
        // 同一天里，拖得次数多的先处理
        return b.moveCount.compareTo(a.moveCount);
      });
    return pending;
  }

  /// 批量挪到某一天（每一件的推迟次数都 +1）
  Future<int> rescheduleAll(List<Task> tasks, DateTime day) async {
    if (tasks.isEmpty) return 0;
    final key = DayX.key(day);
    var order = await _repo.nextSortOrder(key);

    for (final t in tasks) {
      if (t.id == null) continue;
      await _repo.update(
        t.copyWith(
          dayKey: key,
          sortOrder: order,
          moveCount: t.moveCount + 1,
        ),
      );
      order++;
    }

    _weekStart = DayX.mondayOf(day);
    await _loadWeek();
    notifyListeners();
    unawaited(_refreshStatsAndNotify());
    return tasks.length;
  }

  /// 批量放弃（直接删掉）
  Future<int> dropAll(List<Task> tasks) async {
    var n = 0;
    for (final t in tasks) {
      if (t.id == null) continue;
      await _repo.delete(t.id!);
      n++;
    }
    await _loadWeek();
    notifyListeners();
    unawaited(_refreshStatsAndNotify());
    return n;
  }

  Future<void> _refreshStatsAndNotify() async {
    await _refreshStats();
    notifyListeners();
  }
}
