import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../core/utils/day_x.dart';

/// AI 解析出来的一条草稿任务（还没落库）
class TaskDraft {
  final String title;
  final DateTime day;
  final String category;

  /// "15:00" 这种时间标签，没识别出来就是 null
  final String? timeLabel;

  const TaskDraft({
    required this.title,
    required this.day,
    this.category = 'other',
    this.timeLabel,
  });

  /// 落库时把时间拼进标题，保证信息不丢（V1 没有独立的时间字段）
  String get finalTitle =>
      timeLabel == null ? title : '$timeLabel $title';

  TaskDraft copyWith({
    String? title,
    DateTime? day,
    String? category,
    String? timeLabel,
    bool clearTime = false,
  }) {
    return TaskDraft(
      title: title ?? this.title,
      day: day ?? this.day,
      category: category ?? this.category,
      timeLabel: clearTime ? null : (timeLabel ?? this.timeLabel),
    );
  }
}

class AiResult {
  final List<TaskDraft> drafts;

  /// ai = 大模型解析；local = 本地规则
  final String source;

  /// 出错时的提示（此时 drafts 来自本地兜底）
  final String? warning;

  const AiResult({
    required this.drafts,
    required this.source,
    this.warning,
  });

  bool get isEmpty => drafts.isEmpty;
}

/// AI 连接配置。空 key 时自动降级到本地规则，不报错。
class AiConfig {
  final String baseUrl;
  final String apiKey;
  final String model;

  const AiConfig({
    this.baseUrl = '',
    this.apiKey = '',
    this.model = '',
  });

  bool get isConfigured =>
      apiKey.trim().isNotEmpty && baseUrl.trim().isNotEmpty;

  /// 兼容用户填 "https://api.xxx.com" / ".../v1" / ".../v1/chat/completions"
  Uri get chatEndpoint {
    var base = baseUrl.trim();
    while (base.endsWith('/')) {
      base = base.substring(0, base.length - 1);
    }
    if (base.endsWith('/chat/completions')) return Uri.parse(base);
    return Uri.parse('$base/chat/completions');
  }

  String get effectiveModel =>
      model.trim().isEmpty ? 'deepseek-chat' : model.trim();
}

/// 把一句人话拆成若干条带日期的任务。
///
/// 两条通道：
/// 1. 配了 API Key → 走大模型（理解复杂表达）
/// 2. 没配 / 调用失败 → 走本地规则（够用，且完全离线）
class AiPlanner {
  final AiConfig config;
  AiPlanner(this.config);

  static const _systemPrompt = '''
你是一个日程助理。把用户的一句话拆成具体任务，安排到合适的日期。

规则：
1. 相对时间必须换算成具体日期（今天/明天/后天/下周三/周五前 等）。
2. 没说日期就排到今天。
3. 说"这周"就分散到本周剩余几天，不要全堆在同一天。
4. 一天最多 5 件，超出的往后顺延。
5. 每条给一个分类，只能从 work / study / life / health / read / other 里选。
6. 标题要短（不超过 18 字），保留原话关键信息，不要编造。
7. 识别到具体时刻就填 time（HH:mm），没有就留空字符串。

只输出 JSON，不要任何解释和 markdown：
{"tasks":[{"title":"开组会","day":"2026-11-28","time":"15:00","category":"work"}]}
''';

  Future<AiResult> parse(String input) async {
    final text = input.trim();
    if (text.isEmpty) {
      return const AiResult(drafts: [], source: 'local');
    }

    if (config.isConfigured) {
      try {
        final drafts = await _remote(text);
        if (drafts.isNotEmpty) {
          return AiResult(drafts: drafts, source: 'ai');
        }
        return AiResult(
          drafts: _local(text),
          source: 'local',
          warning: 'AI 没返回有效任务，已用本地规则解析',
        );
      } catch (e) {
        return AiResult(
          drafts: _local(text),
          source: 'local',
          warning: 'AI 连接失败（${_shortError(e)}），已用本地规则解析',
        );
      }
    }

    return AiResult(drafts: _local(text), source: 'local');
  }

  String _shortError(Object e) {
    final s = e.toString();
    return s.length > 40 ? '${s.substring(0, 40)}…' : s;
  }

  // ───────────────────────────────────────────────────────────
  // 远程：OpenAI 兼容接口
  // ───────────────────────────────────────────────────────────

  Future<List<TaskDraft>> _remote(String input) async {
    final now = DateTime.now();
    final monday = DayX.mondayOf(now);
    final context =
        '今天是 ${now.year}-${_two(now.month)}-${_two(now.day)}（${DayX.weekdayCnFull(now)}），'
        '本周从 ${_two(monday.month)}月${monday.day}日 到 '
        '${monday.add(const Duration(days: 6)).month}月'
        '${monday.add(const Duration(days: 6)).day}日。';

    final resp = await http
        .post(
          config.chatEndpoint,
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer ${config.apiKey.trim()}',
          },
          body: jsonEncode({
            'model': config.effectiveModel,
            'temperature': 0.2,
            'messages': [
              {'role': 'system', 'content': '$_systemPrompt\n$context'},
              {'role': 'user', 'content': input},
            ],
          }),
        )
        .timeout(const Duration(seconds: 30));

    if (resp.statusCode != 200) {
      throw Exception('HTTP ${resp.statusCode} ${_decodeErr(resp.body)}');
    }

    final body = jsonDecode(utf8.decode(resp.bodyBytes));
    final content =
        body['choices']?[0]?['message']?['content']?.toString() ?? '';
    return _parseJsonTasks(content);
  }

  String _decodeErr(String body) {
    try {
      final j = jsonDecode(body);
      final msg = j['error']?['message'] ?? j['message'];
      if (msg != null) return msg.toString();
    } catch (_) {}
    return body.length > 60 ? body.substring(0, 60) : body;
  }

  /// 模型有时会裹 markdown 代码块，这里做容错
  List<TaskDraft> _parseJsonTasks(String content) {
    var text = content.trim();
    final start = text.indexOf('{');
    final end = text.lastIndexOf('}');
    if (start < 0 || end <= start) return [];
    text = text.substring(start, end + 1);

    final decoded = jsonDecode(text);
    final list = decoded['tasks'];
    if (list is! List) return [];

    final today = DayX.dateOnly(DateTime.now());
    final out = <TaskDraft>[];

    for (final item in list) {
      if (item is! Map) continue;
      final title = (item['title'] ?? '').toString().trim();
      if (title.isEmpty) continue;

      DateTime day = today;
      final dayStr = (item['day'] ?? '').toString().trim();
      try {
        final d = DateTime.parse(dayStr);
        day = DayX.dateOnly(d);
      } catch (_) {
        day = today;
      }

      final time = (item['time'] ?? '').toString().trim();
      out.add(
        TaskDraft(
          title: title,
          day: day,
          category: _normalizeCategory((item['category'] ?? '').toString()),
          timeLabel: _validTime(time),
        ),
      );
    }
    return out;
  }

  String? _validTime(String t) {
    if (t.isEmpty) return null;
    final m = RegExp(r'^(\d{1,2}):(\d{2})$').firstMatch(t);
    if (m == null) return null;
    final h = int.parse(m.group(1)!);
    final mi = int.parse(m.group(2)!);
    if (h < 0 || h > 23 || mi < 0 || mi > 59) return null;
    return '${_two(h)}:${_two(mi)}';
  }

  String _normalizeCategory(String raw) {
    const allowed = {'work', 'study', 'life', 'health', 'read', 'other'};
    final k = raw.trim().toLowerCase();
    if (allowed.contains(k)) return k;
    if (raw.contains('工作') || raw.contains('会')) return 'work';
    if (raw.contains('学') || raw.contains('课') || raw.contains('作业')) {
      return 'study';
    }
    if (raw.contains('健身') || raw.contains('运动') || raw.contains('跑')) {
      return 'health';
    }
    if (raw.contains('读')) return 'read';
    if (raw.contains('生活') || raw.contains('买') || raw.contains('吃')) {
      return 'life';
    }
    return 'other';
  }

  // ───────────────────────────────────────────────────────────
  // 本地规则：不联网也能把常见说法拆开
  // ───────────────────────────────────────────────────────────

  static String _two(int v) => v.toString().padLeft(2, '0');

  /// 中文数字 → 阿拉伯数字
  static int _cnToInt(String s) {
    const map = {
      '零': 0, '一': 1, '二': 2, '两': 2, '三': 3, '四': 4,
      '五': 5, '六': 6, '七': 7, '八': 8, '九': 9, '十': 10,
    };
    if (s.isEmpty) return 0;
    final n = int.tryParse(s);
    if (n != null) return n;
    if (s == '十') return 10;
    if (s.startsWith('十')) return 10 + (map[s[1]] ?? 0);
    if (s.length >= 2 && s[1] == '十') {
      return (map[s[0]] ?? 0) * 10 + (s.length > 2 ? (map[s[2]] ?? 0) : 0);
    }
    return map[s] ?? 0;
  }

  List<TaskDraft> _local(String input) {
    final today = DayX.dateOnly(DateTime.now());

    // 先按标点切句；没有标点就整句当一条
    var segments = input
        .split(RegExp(r'[，,。;；、\n\r]+'))
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();

    // 太长且没有标点的，按"然后 / 再 / 还要"再切一刀
    if (segments.length == 1 && segments.first.length > 18) {
      segments = segments.first
          .split(RegExp(r'然后|接着|还要|之后再'))
          .map((s) => s.trim())
          .where((s) => s.isNotEmpty)
          .toList();
    }

    final out = <TaskDraft>[];
    DateTime? carryDay;

    for (final seg in segments) {
      final draft = _parseOne(seg, today, carryDay);
      if (draft != null) {
        out.add(draft);
        carryDay = draft.day;
      }
    }

    if (out.isEmpty) {
      final t = input.trim();
      if (t.isNotEmpty) {
        out.add(TaskDraft(title: t, day: today, category: guessCategoryOf(t)));
      }
    }
    return out;
  }

  TaskDraft? _parseOne(String raw, DateTime today, DateTime? carryDay) {
    var rest = raw;
    DateTime? day;
    String? timeLabel;

    // ── 1. 相对日 ──
    const relDays = <String, int>{
      '大后天': 3, '后天': 2, '明天': 1, '明日': 1,
      '明早': 1, '明晚': 1, '今早': 0, '今晚': 0,
      '今天': 0, '今日': 0, '昨天': -1, '昨日': -1,
    };
    for (final e in relDays.entries) {
      if (rest.contains(e.key)) {
        day = today.add(Duration(days: e.value));
        // "明早/今早"顺手给个默认时间
        if (e.key.endsWith('早') && timeLabel == null) timeLabel = '08:30';
        if (e.key.endsWith('晚') && timeLabel == null) timeLabel = '20:00';
        rest = rest.replaceFirst(e.key, '');
        break;
      }
    }

    // ── 2. 周几 ──
    if (day == null) {
      final m = RegExp(r'(下|这|本)?(?:周|星期|礼拜)([一二三四五六日天])')
          .firstMatch(rest);
      if (m != null) {
        const wdMap = {
          '一': 1, '二': 2, '三': 3, '四': 4,
          '五': 5, '六': 6, '日': 7, '天': 7,
        };
        final target = wdMap[m.group(2)] ?? 1;
        var delta = target - today.weekday;
        final prefix = m.group(1) ?? '';
        if (prefix == '下') {
          delta += 7;
        } else if (delta < 0) {
          // "周三"但本周三已过 → 指下周三
          delta += 7;
        }
        day = today.add(Duration(days: delta));
        rest = rest.replaceFirst(m.group(0)!, '');
      }
    }

    // ── 2.5 周内泛指（这周 / 周末 / 下周 / 月底）──
    if (day == null) {
      if (rest.contains('周末')) {
        // 本周六；如果本周六已过，算下周六
        var sat = today.add(Duration(days: 6 - today.weekday));
        if (sat.isBefore(today)) sat = sat.add(const Duration(days: 7));
        day = sat;
        rest = rest.replaceAll(RegExp(r'(这|本|下)?周末'), '');
      } else if (rest.contains('这周') ||
          rest.contains('本周') ||
          rest.contains('这星期') ||
          rest.contains('本星期')) {
        day = today;
        rest = rest.replaceAll(
          RegExp(r'这周|本周|这星期|本星期'),
          '',
        );
      } else if (rest.contains('下周') || rest.contains('下星期')) {
        day = today.add(Duration(days: 8 - today.weekday));
        rest = rest.replaceAll(RegExp(r'下周|下星期'), '');
      } else if (rest.contains('月底')) {
        day = DateTime(today.year, today.month + 1, 0);
        rest = rest.replaceAll('月底', '');
      } else if (rest.contains('下个月')) {
        day = DateTime(today.year, today.month + 1, 1);
        rest = rest.replaceAll('下个月', '');
      }
    }

    // ── 3. N 天后 ──
    if (day == null) {
      final m = RegExp(r'([0-9]{1,2}|[一二三四五六七八九十两])天后').firstMatch(rest);
      if (m != null) {
        day = today.add(Duration(days: _cnToInt(m.group(1)!)));
        rest = rest.replaceFirst(m.group(0)!, '');
      }
    }

    // ── 4. X月X日 ──
    if (day == null) {
      final m = RegExp(r'([0-9]{1,2})月([0-9]{1,2})[日号]?').firstMatch(rest);
      if (m != null) {
        final mo = int.parse(m.group(1)!);
        final d = int.parse(m.group(2)!);
        if (mo >= 1 && mo <= 12 && d >= 1 && d <= 31) {
          day = DateTime(today.year, mo, d);
          // 已经过去的日子算明年
          if (day.isBefore(today)) day = DateTime(today.year + 1, mo, d);
          rest = rest.replaceFirst(m.group(0)!, '');
        }
      }
    }

    // ── 5. 时刻 ──
    timeLabel ??= _extractTime(rest);
    rest = _stripTimeWords(rest);

    // ── 6. 去掉没用的前缀和时长 ──
    rest = rest
        .replaceAll(
          RegExp(r'^(记得|要|需要|帮我|帮忙|安排|还要|然后|顺便|顺带|另外|再)'),
          '',
        )
        .replaceAll(
          RegExp(r'([0-9]+|[一二两三四五六七八九十半])个?半?(小时|分钟|钟头)'),
          '',
        )
        .replaceAll(RegExp(r'^(去|在)'), '')
        .trim();

    // ── 7. 频率词不进标题（"每天背单词" → "背单词"）──
    rest = rest
        .replaceAll(RegExp(r'(每天|每日|天天|每周[一二三四五六日天]?|每月|每年)'), '')
        .trim();

    // 清理残留标点
    rest = rest.replaceAll(RegExp(r'^[、,，。\s]+|[、,，。\s]+$'), '');

    if (rest.isEmpty) {
      // 原文本身就是纯频率/纯时长的描述（"每天半小时"），不构成任务
      if (RegExp(r'(每天|每日|天天|每周|每月|每年)').hasMatch(raw)) {
        return null;
      }
      rest = raw.trim();
      if (rest.isEmpty) return null;
    }

    return TaskDraft(
      title: rest,
      day: day ?? carryDay ?? today,
      category: guessCategoryOf('$raw $rest'),
      timeLabel: timeLabel,
    );
  }

  /// 从文本里抠出 HH:mm
  String? _extractTime(String s) {
    // 15:30 / 9点 / 下午三点 / 晚上八点半
    final colon = RegExp(r'(\d{1,2})[:：](\d{2})').firstMatch(s);
    if (colon != null) {
      final h = int.parse(colon.group(1)!);
      final mi = int.parse(colon.group(2)!);
      if (h <= 23 && mi <= 59) return '${_two(h)}:${_two(mi)}';
    }

    final m = RegExp(
      r'(上午|早上|早晨|中午|下午|傍晚|晚上|夜里)?\s*([0-9]{1,2}|[一二三四五六七八九十两])\s*[点時时]\s*(半|[0-9]{1,2}|[一二三四五六七八九十])?\s*分?',
    ).firstMatch(s);
    if (m == null) return null;

    var h = _cnToInt(m.group(2)!);
    final period = m.group(1) ?? '';
    final minRaw = m.group(3) ?? '';
    final mi = minRaw == '半' ? 30 : _cnToInt(minRaw);

    if (h <= 12) {
      if (period == '下午' || period == '傍晚' || period == '晚上' || period == '夜里') {
        if (h < 12) h += 12;
      } else if (period.isEmpty && h <= 6) {
        // "三点"没说上下午，按下午理解更符合日程习惯
        h += 12;
      }
    }
    if (h > 23) h = h % 24;
    return '${_two(h)}:${_two(mi)}';
  }

  String _stripTimeWords(String s) {
    return s
        .replaceAll(RegExp(r'\d{1,2}[:：]\d{2}'), '')
        .replaceAll(
          RegExp(
            r'(上午|早上|早晨|中午|下午|傍晚|晚上|夜里)?\s*([0-9]{1,2}|[一二三四五六七八九十两])\s*[点時时]\s*(半|[0-9]{1,2}|[一二三四五六七八九十])?\s*分?',
          ),
          '',
        )
        .replaceAll(RegExp(r'(之前|以前|左右|整点|当天|那天)'), '');
  }

  /// 按关键词猜分类，新建任务和 AI 兜底都用它
  static String guessCategoryOf(String s) {
    const rules = <String, List<String>>{
      'work': [
        '开会', '会议', '组会', '例会', '周会', '汇报', '周报', '日报',
        '项目', '客户', '上线', '对接', '方案', 'PPT', 'ppt', '面试',
        '实习', '工作', '邮件', '值班', '答辩',
      ],
      'study': [
        '作业', '复习', '预习', '考试', '背单词', '上课', '课', '实验',
        '论文', '刷题', '四级', '六级', '高数', '线代', '概率', '作业',
        '报告', '答辩', '竞赛', '网课', '笔记',
      ],
      'health': [
        '跑步', '健身', '游泳', '篮球', '羽毛球', '撸铁', '锻炼',
        '拉伸', '骑车', '爬山', '跳绳', '俯卧撑',
      ],
      'read': ['看书', '读书', '阅读', '读'],
      'life': [
        '买菜', '做饭', '收拾', '洗', '快递', '交费', '理发',
        '打扫', '洗衣', '吃饭', '取', '寄', '缴费', '买',
      ],
    };

    var best = 'other';
    var bestScore = 0;
    rules.forEach((cat, words) {
      var score = 0;
      for (final w in words) {
        if (s.contains(w)) score += w.length;
      }
      if (score > bestScore) {
        bestScore = score;
        best = cat;
      }
    });
    return best;
  }
}

/// 暴露给调试与测试：本地解析不依赖网络，可以直接在命令行验证
List<TaskDraft> debugLocalParse(String input) =>
    AiPlanner(const AiConfig())._local(input);
