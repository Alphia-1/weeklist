import 'package:sqflite/sqflite.dart';

import '../db/app_database.dart';
import '../models/task.dart';

/// 任务的持久化层。所有 SQL 都收在这一层，上层只看见 Task 对象。
class TaskRepository {
  final AppDatabase _appDb;

  TaskRepository({AppDatabase? db}) : _appDb = db ?? AppDatabase.instance;

  Future<Database> get _db => _appDb.database;

  /// 拉取某段日期区间的全部任务（左右闭区间，键为 yyyy-MM-dd）
  Future<List<Task>> tasksBetween(String fromKey, String toKey) async {
    final db = await _db;
    final rows = await db.query(
      'tasks',
      where: 'day_key BETWEEN ? AND ?',
      whereArgs: [fromKey, toKey],
      orderBy: 'day_key ASC, sort_order ASC, id ASC',
    );
    return rows.map(Task.fromMap).toList();
  }

  /// 全部任务，用于导出备份
  Future<List<Task>> all() async {
    final db = await _db;
    final rows = await db.query(
      'tasks',
      orderBy: 'day_key ASC, sort_order ASC, id ASC',
    );
    return rows.map(Task.fromMap).toList();
  }

  Future<Task> insert(Task task) async {
    final db = await _db;
    final id = await db.insert('tasks', task.toMap()..remove('id'));
    return task.copyWith(id: id);
  }

  Future<void> update(Task task) async {
    if (task.id == null) return;
    final db = await _db;
    await db.update(
      'tasks',
      task.toMap()..remove('id'),
      where: 'id = ?',
      whereArgs: [task.id],
    );
  }

  Future<void> delete(int id) async {
    final db = await _db;
    await db.delete('tasks', where: 'id = ?', whereArgs: [id]);
  }

  /// 询问某天当前最大排序号，用于把新任务排到末尾
  Future<int> nextSortOrder(String dayKey) async {
    final db = await _db;
    final rows = await db.rawQuery(
      'SELECT MAX(sort_order) AS m FROM tasks WHERE day_key = ?',
      [dayKey],
    );
    final m = rows.first['m'] as int?;
    return (m ?? -1) + 1;
  }

  /// 把某天的任务整体重排（拖拽排序 / 移动后使用）
  Future<void> reorder(Map<int, int> idToSortOrder) async {
    final db = await _db;
    final batch = db.batch();
    idToSortOrder.forEach((id, order) {
      batch.update(
        'tasks',
        {'sort_order': order},
        where: 'id = ?',
        whereArgs: [id],
      );
    });
    await batch.commit(noResult: true);
  }
}
