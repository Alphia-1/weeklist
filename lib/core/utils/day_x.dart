/// 日期工具：全部以「本地日期」为准，key 格式 `yyyy-MM-dd`。
/// 一周从周一开始（和截图里的周历一致）。
class DayX {
  DayX._();

  static String _two(int v) => v.toString().padLeft(2, '0');

  /// 生成数据库用的日期键
  static String key(DateTime d) =>
      '${d.year}-${_two(d.month)}-${_two(d.day)}';

  /// 日期键还原成当天 00:00
  static DateTime fromKey(String k) {
    final p = k.split('-');
    return DateTime(int.parse(p[0]), int.parse(p[1]), int.parse(p[2]));
  }

  /// 去掉时分秒
  static DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  /// 该日期所在周的周一（00:00）
  static DateTime mondayOf(DateTime d) =>
      dateOnly(d).subtract(Duration(days: d.weekday - 1));

  /// 一周七天
  static List<DateTime> weekDays(DateTime monday) =>
      List.generate(7, (i) => monday.add(Duration(days: i)));

  static bool isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  static bool isToday(DateTime d) => isSameDay(d, DateTime.now());

  static const List<String> _weekCn = ['一', '二', '三', '四', '五', '六', '日'];

  /// 周几的中文单字
  static String weekdayCn(DateTime d) => _weekCn[d.weekday - 1];

  static String weekdayCnFull(DateTime d) => '周${_weekCn[d.weekday - 1]}';

  /// ISO 周号（周一为一周首日）
  static int isoWeekNumber(DateTime date) {
    final d = dateOnly(date);
    final dayOfYear = d.difference(DateTime(d.year, 1, 1)).inDays + 1;
    var w = (dayOfYear - d.weekday + 10) ~/ 7;
    if (w < 1) {
      // 属于上一年最后一周
      return isoWeekNumber(DateTime(d.year - 1, 12, 31));
    }
    if (w > 52) {
      // 该年 12/31 若是周一二三，则本周属于下一年第 1 周
      final dec31Weekday = DateTime(d.year, 12, 31).weekday;
      if (dec31Weekday < 4) return 1;
    }
    return w;
  }

  /// 这一周的标题：优先显示"11月"或"11–12月"
  static String monthLabelOfWeek(DateTime monday) {
    final sunday = monday.add(const Duration(days: 6));
    if (monday.month == sunday.month) {
      return '${monday.month}月';
    }
    return '${monday.month}月–${sunday.month}月';
  }

  /// 相对今天的描述：今天 / 明天 / 昨天 / 空
  static String relativeLabel(DateTime d) {
    final diff = dateOnly(d).difference(dateOnly(DateTime.now())).inDays;
    if (diff == 0) return '今天';
    if (diff == 1) return '明天';
    if (diff == -1) return '昨天';
    if (diff == 2) return '后天';
    return '';
  }

  /// 两个日期相差的天数（b - a）
  static int daysBetween(DateTime a, DateTime b) =>
      dateOnly(b).difference(dateOnly(a)).inDays;
}
