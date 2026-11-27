import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// SQLite 单例。数据库文件落在应用私有目录，卸载即清除。
class AppDatabase {
  AppDatabase._();

  static final AppDatabase instance = AppDatabase._();

  /// v1：任务表
  /// v2：加分类字段 category
  /// v3：加推迟次数 move_count
  static const int _version = 3;

  Database? _db;

  Future<Database> get database async {
    if (_db != null) return _db!;
    final dir = await getDatabasesPath();
    final path = p.join(dir, 'weeklist.db');
    _db = await openDatabase(
      path,
      version: _version,
      onCreate: (db, version) async {
        await _createTasks(db);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          // 老数据默认归到「其他」，不丢任务
          await db.execute(
            "ALTER TABLE tasks ADD COLUMN category TEXT NOT NULL DEFAULT 'other'",
          );
        }
        if (oldVersion < 3) {
          await db.execute(
            'ALTER TABLE tasks ADD COLUMN move_count INTEGER NOT NULL DEFAULT 0',
          );
        }
      },
    );
    return _db!;
  }

  Future<void> _createTasks(Database db) async {
    await db.execute('''
      CREATE TABLE tasks (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        day_key TEXT NOT NULL,
        is_done INTEGER NOT NULL DEFAULT 0,
        sort_order INTEGER NOT NULL DEFAULT 0,
        created_at INTEGER NOT NULL,
        done_at INTEGER,
        category TEXT NOT NULL DEFAULT 'other',
        move_count INTEGER NOT NULL DEFAULT 0
      )
    ''');
    // 按天查询是最高频操作，单独建索引
    await db.execute('CREATE INDEX idx_tasks_day ON tasks(day_key)');
    // 逾期扫描按"未完成 + 日期"过滤
    await db.execute('CREATE INDEX idx_tasks_done ON tasks(is_done, day_key)');
  }

  Future<void> close() async {
    await _db?.close();
    _db = null;
  }
}
