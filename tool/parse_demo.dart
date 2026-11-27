// 命令行验证本地解析规则：dart run tool/parse_demo.dart
import 'package:weeklist/core/utils/day_x.dart';
import 'package:weeklist/data/services/ai_planner.dart';

void main() {
  const cases = [
    '明天下午三点开组会两小时',
    '周四之前交实验报告',
    '明天下午三点开组会两小时，周四之前交实验报告',
    '这周背完四级单词，每天半小时；周末去健身房',
    '下周一交周报，顺便把上个月的发票整理了',
    '今晚八点跑步',
    '周三跑步',
    '后天上午十点去医院复查',
    '12月5号交论文初稿',
    '记得买洗衣液',
  ];

  for (final input in cases) {
    final r = debugLocalParse(input);
    print('\n输入: $input');
    if (r.isEmpty) {
      print('  （空）');
      continue;
    }
    for (final d in r) {
      print('  → "${d.title}"  |  ${DayX.key(d.day)} ${DayX.weekdayCnFull(d.day)}'
          '  |  ${d.timeLabel ?? "--:--"}  |  ${d.category}');
    }
  }
  print('');
}
