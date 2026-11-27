import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// 本地提醒。
///
/// 只做两件事：
///   1. 每晚提醒一次「今天还没勾完」
///   2. 每周日提醒一次「本周收个尾」
///
/// 刻意使用 inexact 闹钟：精确闹钟在 Android 14 上默认不授予，要跳系统设置页，
/// 为了几分钟的精度换一个劝退弹窗不值得。提醒晚到十几分钟无所谓。
class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  static const _channelId = 'weeklist_reminder';
  static const _dailyId = 1001;
  static const _weeklyId = 1002;

  bool _ready = false;
  bool get isReady => _ready;

  Future<void> init() async {
    if (_ready) return;
    try {
      tzdata.initializeTimeZones();
      // 个人自用，固定东八区。要支持跨时区的话换成 flutter_timezone 取设备时区。
      tz.setLocalLocation(tz.getLocation('Asia/Shanghai'));
    } catch (_) {
      // 时区数据异常也不阻塞启动
    }

    try {
      const android = AndroidInitializationSettings('@mipmap/ic_launcher');
      const settings = InitializationSettings(android: android);
      await _plugin.initialize(settings);
      await _createChannel();
      _ready = true;
    } catch (_) {
      _ready = false;
    }
  }

  Future<void> _createChannel() async {
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (android == null) return;
    await android.createNotificationChannel(
      const AndroidNotificationChannel(
        _channelId,
        '每日提醒',
        description: '晚上提醒收尾，周日提醒复盘',
        importance: Importance.defaultImportance,
      ),
    );
  }

  /// 申请通知权限（Android 13+ 必须显式申请，否则通知一条都发不出来）
  Future<bool> requestPermission() async {
    if (!_ready) await init();
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (android == null) return false;
    final granted = await android.requestNotificationsPermission();
    return granted ?? false;
  }

  /// 查询当前是否已授权（不弹窗）
  Future<bool> hasPermission() async {
    if (!_ready) await init();
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (android == null) return false;
    return await android.areNotificationsEnabled() ?? false;
  }

  NotificationDetails get _details => const NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          '每日提醒',
          channelDescription: '晚上提醒收尾，周日提醒复盘',
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
          styleInformation: BigTextStyleInformation(''),
        ),
      );

  /// 每晚提醒。传 enabled=false 就取消。
  Future<void> scheduleDaily({
    required bool enabled,
    int hour = 20,
    int minute = 30,
  }) async {
    if (!_ready) await init();
    if (!_ready) return;
    await _plugin.cancel(_dailyId);
    if (!enabled) return;

    try {
      await _plugin.zonedSchedule(
        _dailyId,
        '今天还没勾完吧',
        '打开看一眼，剩下的挑一件先做就行，不用全部搞定。',
        _nextAt(hour, minute),
        _details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        // 每天同一时间重复，不用自己算下一次
        matchDateTimeComponents: DateTimeComponents.time,
      );
    } catch (_) {
      // 权限不足时静默失败，不打断使用
    }
  }

  /// 每周日复盘提醒
  Future<void> scheduleWeekly({
    required bool enabled,
    int weekday = DateTime.sunday,
    int hour = 21,
    int minute = 0,
  }) async {
    if (!_ready) await init();
    if (!_ready) return;
    await _plugin.cancel(_weeklyId);
    if (!enabled) return;

    try {
      await _plugin.zonedSchedule(
        _weeklyId,
        '这周收个尾？',
        '花两分钟看看这周还剩什么，做不完的挪到下周，或者干脆扔掉。',
        _nextWeekdayAt(weekday, hour, minute),
        _details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
      );
    } catch (_) {}
  }

  Future<void> cancelAll() async {
    if (!_ready) await init();
    if (!_ready) return;
    await _plugin.cancel(_dailyId);
    await _plugin.cancel(_weeklyId);
  }

  tz.TZDateTime _nextAt(int hour, int minute) {
    final now = tz.TZDateTime.now(tz.local);
    var scheduled =
        tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, minute);
    if (!scheduled.isAfter(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }
    return scheduled;
  }

  tz.TZDateTime _nextWeekdayAt(int weekday, int hour, int minute) {
    final now = tz.TZDateTime.now(tz.local);
    var scheduled =
        tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, minute);
    // 最多找 8 天，一定能命中
    for (var i = 0; i < 8; i++) {
      if (scheduled.weekday == weekday && scheduled.isAfter(now)) break;
      scheduled = scheduled.add(const Duration(days: 1));
      scheduled = tz.TZDateTime(
        tz.local,
        scheduled.year,
        scheduled.month,
        scheduled.day,
        hour,
        minute,
      );
    }
    return scheduled;
  }
}
