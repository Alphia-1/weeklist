import 'package:flutter_test/flutter_test.dart';
import 'package:weeklist/core/utils/day_x.dart';
import 'package:weeklist/data/services/ai_planner.dart';

/// 本地规则解析的回归测试。
/// 这些用例就是用户最可能说出口的话，改正则时先跑这个。
void main() {
  void dump(String input) {
    final r = debugLocalParse(input);
    // ignore: avoid_print
    print('\n输入: $input');
    for (final d in r) {
      // ignore: avoid_print
      print('  → "${d.title}" | ${DayX.key(d.day)} ${DayX.weekdayCnFull(d.day)} '
          '| ${d.timeLabel ?? "--:--"} | ${d.category}');
    }
    if (r.isEmpty) {
      // ignore: avoid_print
      print('  → （空）');
    }
  }

  test('打印五类典型说法的解析结果', () {
    dump('明天下午三点开组会两小时');
    dump('周四之前交实验报告');
    dump('明天下午三点开组会两小时，周四之前交实验报告');
    dump('这周背完四级单词，每天半小时；周末去健身房');
    dump('下周一交周报，顺便把上个月的发票整理了');
    dump('今晚八点跑步');
    expect(true, isTrue);
  });

  test('相对日期能正确换算', () {
    final today = DayX.dateOnly(DateTime.now());
    final r = debugLocalParse('明天下午三点开组会');
    expect(r, hasLength(1));
    expect(DayX.daysBetween(today, r.first.day), 1);
    expect(r.first.timeLabel, '15:00');
    expect(r.first.category, 'work');
  });

  test('一句话能拆成多条', () {
    final r = debugLocalParse('明天下午三点开组会两小时，周四之前交实验报告');
    expect(r.length, greaterThanOrEqualTo(2));
  });

  test('时间词不会残留在标题里', () {
    final r = debugLocalParse('今晚八点跑步');
    expect(r, hasLength(1));
    expect(r.first.title.contains('八点'), isFalse);
    expect(r.first.title.contains('今晚'), isFalse);
    expect(r.first.category, 'health');
  });

  test('周几能正确指向未来', () {
    final r = debugLocalParse('周三跑步');
    expect(r, hasLength(1));
    final today = DayX.dateOnly(DateTime.now());
    // 无论今天周几，"周三"都应该在今天或之后
    expect(r.first.day.isBefore(today), isFalse);
    expect(r.first.day.weekday, 3);
  });
}
