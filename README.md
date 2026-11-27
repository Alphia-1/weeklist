# WeekList

A weekly planner for Android. Seven days on one screen, tick things off as the week goes, and see what's still hanging over you.

Flutter, offline-first, no account, data stays on the phone.

---

# English

## Background

I've installed a lot of to-do apps. The pattern is always the same: add a few things on Monday, feel organised, stop opening it by Wednesday. Not because I got lazy. A flat list just doesn't show you what a week looks like.

So the home screen here is seven cards in a row, with today outlined and scrolled into view when you open the app. Anything you don't tick doesn't quietly disappear. The app asks about it.

## Features

| | |
|---|---|
| Week board | Seven day cards in one scroll. Today is outlined and scrolled into view |
| Ticking off | Tap the circle. It fills, the tick draws itself in, one light haptic |
| Add, edit, delete | Floating `+` or the dashed row inside each card. Tap a title to edit. Deletion can be undone |
| Drag across days | Long-press a task, drop it on another day card |
| Week navigation | Arrows in the header. Leave the current week and a "back to this week" pill appears |
| Folding | More than five tasks in a day collapses into "N more" |
| Statistics | Completion ring, seven-day bar chart, 30-day trend, full-clear streak, best day |
| Categories | Six of them. The colour of a checkbox is its category colour |
| Three accents | Coral, lilac, ocean. Switched live from Settings |
| Light and dark | Follow the system, or force either |
| Font size | Three steps, applied globally |
| AI scheduling | Describe what you need in one sentence, get dated and categorised tasks |
| Overdue review | On launch, the app collects what you left unfinished and asks about it |
| Postpone counter | Each task counts how many times it has been pushed |
| Reminders | 20:30 nightly, Sunday 21:00 weekly. Both off by default |
| Export | Copies every task as JSON to the clipboard |

### Gestures

| Action | Result |
|---|---|
| Tap the circle | Tick or untick |
| Tap the task title | Open the editor |
| Long-press a task | Pick it up, drop it on another day |
| Tap "Add task" in a card | New task, pre-set to that day |
| Tap the floating `+` | New task, today |

## AI scheduling

There's a small `+` button next to the month. Type a sentence:

```
Meeting tomorrow 3pm for two hours, lab report due before Thursday
```

You get a preview of the tasks it worked out, with dates and categories. Nothing is written until you confirm. Rows can be deleted, categories changed with one tap.

It runs on one of two engines.

Without an API key, a local rule set handles it. That parser knows today, tomorrow, weekday names, "next week", "this weekend", "end of month", explicit dates, morning/afternoon/evening plus an hour, and a list of category keywords. It works offline.

With an API key, it goes to a model instead. Better at messy phrasing, and it will push tasks to later days when one day can't hold everything.

The model call uses the OpenAI-compatible format, so DeepSeek, Qwen, Kimi and most relay services work. Base URL should end at `/v1`. If the request fails, or you're offline, it falls back to the local parser and tells you why in the panel.

Keys are stored in the app's local preferences and nowhere else.

## When plans change

Three ways to deal with unfinished work, sorted by how few taps they need.

On launch, a review sheet appears. It gathers everything from the past seven days that didn't get ticked. Each row has three buttons: do it today (moves it, counter goes up by one), another day (date picker for the next two weeks), or drop it. At the top there are two bulk actions, move everything to today or let it all go. The second one asks for confirmation.

A past day with unfinished work shows a strip at the bottom of its card: "3 unfinished, move to today". One tap clears the lot.

Or just long-press and drag, which works anywhere in the board.

You can turn the launch review off under Settings.

The postpone counter came from a bad habit of mine. One task kept sliding forward until its fifth move, and that was when I admitted scheduling wasn't the problem. Now the number sits there and I can't pretend otherwise.

## Reminders

Both reminders are off until you turn them on. The first toggle asks for notification permission, which Android 13 and later require explicitly. Without it, nothing gets delivered.

These are inexact alarms, so expect a delay of a few minutes. Exact alarms on Android 14 need a detour through system settings, and that seemed like a bad trade for minute-level precision.

On MIUI, EMUI, ColorOS and OriginOS you also need to grant autostart and allow background activity, otherwise reminders may not fire at all. That applies to every app on those ROMs.

Reminders survive a reboot. A boot receiver is declared in the manifest.

## Project structure

```
lib/
├── main.dart                         # providers, theme, shell
├── core/
│   ├── theme/
│   │   ├── app_palette.dart          # the only place colours live
│   │   ├── app_theme.dart            # ThemeData builder
│   │   └── app_tokens.dart           # spacing, radius, shadows, durations
│   ├── utils/day_x.dart              # day keys, Monday-based weeks, ISO week number
│   └── widgets/
│       ├── press_scale.dart          # press feedback on every tappable surface
│       ├── check_circle.dart         # checkbox with a tick that draws itself
│       ├── ring_progress.dart        # progress ring
│       └── donut_chart.dart          # category distribution
├── data/
│   ├── models/task.dart
│   ├── db/app_database.dart          # schema and migrations, v1 to v3
│   ├── repositories/task_repository.dart
│   └── services/
│       ├── ai_planner.dart           # model channel plus local rule channel
│       ├── notification_service.dart # daily and weekly reminders
│       └── update_checker.dart       # reads a version JSON
├── viewmodels/
│   ├── task_store.dart               # single source of truth
│   └── settings_model.dart
└── views/
    ├── home_shell.dart
    ├── ai/ai_sheet.dart
    ├── review/review_sheet.dart
    ├── week/
    ├── stats/stats_screen.dart
    └── settings/
```

Colours are defined in one file. Nothing else in the codebase hardcodes a hex value.

All charts are drawn with `CustomPainter`. There is no charting dependency.

## Tech stack

| Layer | Choice | Reason |
|---|---|---|
| Framework | Flutter 3.50 / Dart 3.14 | One codebase, good custom drawing |
| State | provider and ChangeNotifier | Less boilerplate than Riverpod for a single-user app |
| Storage | sqflite and shared_preferences | Offline, small, indexed by date |
| Charts | hand-drawn CustomPainter | No extra dependency, full control over the look |
| AI | http and an OpenAI-compatible endpoint | Not tied to one vendor |

Eight direct dependencies: `provider`, `sqflite`, `path`, `shared_preferences`, `http`, `url_launcher`, `flutter_local_notifications`, `timezone`.

## Build from source

Needs Flutter 3.5x, JDK 17, and an Android SDK with platform 36 and build-tools 36.

```bash
git clone https://github.com/Alphia-1/weeklist.git
cd weeklist
flutter pub get
flutter build apk --release --split-per-abi
```

The APK lands in `build/app/outputs/flutter-apk/`. Copy it to the phone and open it; you'll need to allow installs from unknown sources.

The first build pulls the Gradle distribution and every dependency, so give it a few minutes.

## Known limitations

Android only. The Dart code is cross-platform, but an iOS build needs a Mac and an Apple Developer account.

No cloud sync. Everything lives on one phone. Export before you switch devices.

No focus timer. The category chart counts completed tasks, not hours.

No recurring tasks yet. Weekly fixed items have to be entered again each time, though AI scheduling makes that quick.

The release APK is debug-signed. Fine for personal use, not for a store.

The app can detect a new version and open the download page. It cannot install anything by itself, and that's an Android restriction rather than a missing feature.

No home screen widgets.

## Acknowledgements

The design and feature set were informed by these projects. No code was copied; only ideas and interaction patterns were borrowed. Copyright covers expression, not ideas.

| Project | What was borrowed |
|---|---|
| [FriesI23/mhabit](https://github.com/FriesI23/mhabit) | Scoring and long-term trend visualisation |
| [InlitX/streak](https://github.com/InlitX/streak) | Accent colour system, activity heatmap presentation |
| [designDo/flutter-checkio](https://github.com/designDo/flutter-checkio) | Theme and font switching |
| [eomapps/habittrack_flutter](https://github.com/eomapps/habittrack_flutter) | Provider, MVVM and sqflite layering |
| [kpanko/todoistScheduler](https://github.com/kpanko/todoistScheduler) | Daily capacity limit with overflow to later days |
| [Henry-Li-R/SnapNShift](https://github.com/Henry-Li-R/SnapNShift) | One-tap bulk reschedule of overdue work |
| [kaustubhjadhav-cs/TodoLoggerApp](https://github.com/kaustubhjadhav-cs/TodoLoggerApp) | Counting how many days a task has been postponed |
| [YZune/WakeupSchedule_Kotlin](https://github.com/YZune/WakeupSchedule_Kotlin) | Timetable import via screenshot and model parsing (not implemented) |
| [dan-labs-ai/flutter-claw](https://github.com/dan-labs-ai/flutter-claw) | Tool-calling agent architecture for Flutter (not implemented) |
| [3d-jq/personal-agent-app](https://github.com/3d-jq/personal-agent-app) | Agent tool allow-listing and read-only isolation (not implemented) |

Everything else is original: the Dart code, the icon (drawn by `tool/make_icon.py`, no third-party assets), the colour system, and the local rule parser.

## License

MIT, copyright 2026 Alphia-1.

Every dependency is permissively licensed (BSD-3-Clause, MIT, BSD-2-Clause, Apache-2.0). Flutter bundles their licence texts into the APK's NOTICES file at build time.

---
---

# 中文版

## 为什么做这个

待办 App 我用过不少，毛病都差不多：周一加几条，觉得自己挺有条理，到周三就不想打开了。不是懒，是平铺的列表看不出这一周到底长什么样。

所以首页是七张卡横着排，今天那张描边，打开就滚到它。没勾掉的事不会自己消失，App 会来问你怎么处理。

## 这一版有什么

| | |
|---|---|
| 周历清单 | 一周七天纵向卡片，今天描边高亮，打开自动滚到今天 |
| 勾选完成 | 点圆圈，填充，对勾自己画出来，一次轻触感 |
| 增删改 | 右下 `+`，或者卡片底部那行虚线的「添加任务」。点标题进编辑，删除可撤销 |
| 跨天拖拽 | 长按任务行拖到另一天的卡片上 |
| 周切换 | 顶部左右箭头。翻走之后右上角出现「回到本周」 |
| 折叠 | 一天超过 5 条折成「还有 N 条」 |
| 统计 | 完成率环形图、七天柱状、30 天趋势、连续全清天数、最佳一天 |
| 分类 | 六类。任务圆圈的颜色就是分类色 |
| 三套配色 | 珊瑚橘、雾紫、雾蓝，在设置里实时切换 |
| 深浅色 | 跟随系统，或者强制某一种 |
| 字号 | 三档，全局生效 |
| AI 排程 | 一句话说清楚要做什么，拆成带日期和分类的任务 |
| 逾期回顾 | 打开 App 时汇总没做完的，问你怎么处理 |
| 拖了几次 | 每件任务记着被推迟了多少次 |
| 提醒 | 每晚 20:30，每周日 21:00。默认都关着 |
| 导出 | 把全部任务复制成 JSON |

### 手势

| 操作 | 结果 |
|---|---|
| 点圆圈 | 勾上或取消 |
| 点任务文字 | 打开编辑层 |
| 长按任务行 | 进入拖拽，松手即移动 |
| 点卡片里的「添加任务」 | 新建，预设到那一天 |
| 点右下 `+` | 新建，默认今天 |

## AI 排程

月份右边有个小按钮，点开输入一句话：

```
明天下午三点开组会两小时，周四之前交实验报告
这周背完四级单词，每天半小时；周末去健身房
```

它会给你一份解析结果，带日期和分类。确认之前什么都不写。可以逐条删，分类点一下就能改。

它跑在两个引擎之一。

没配 API Key 时走本地规则。这个解析器认识今天、明天、后天、周几、下周、周末、月底、具体日期，认识上午下午晚上加几点，还有一批分类关键词。完全离线。

配了 Key 就走模型。复杂说法处理得更好，一天排不下时会往后顺延。

模型走 OpenAI 兼容格式，DeepSeek、通义、Kimi 和各种中转站都能填，地址写到 `/v1`。请求失败或者断网，会退回本地规则，并在面板上告诉你原因。

Key 只存在 App 的本地设置里。

## 计划变了怎么办

三种方式，按省事的程度排。

打开 App 会弹一个回顾面板，把过去七天没勾的收在一起。每一条三个按钮：今天做（挪过来，推迟次数加一）、换一天（未来两周的日期随便挑）、算了。顶部还有两个批量操作，全部挪到今天，或者全部放下。放下的那个会再问一次。

过去某天还有没做完的，卡片底部会出现一条：3 件没做完，挪到今天。点一下清空。

或者直接长按拖拽，在周视图里都能用。

不想每次被打断，设置里能关掉。

加「拖了几次」是因为我自己有个毛病。有件事一直往后挪，挪到第五次才发现，根本不是排不进去，是我不想干。现在这个数字摆在那儿，躲不掉。

## 提醒

两个提醒默认都关着。打开时第一次会申请通知权限，Android 13 以后必须显式申请，不申请一条都不会来。

用的是非精确闹钟，晚几分钟到十几分钟都正常。精确闹钟在 Android 14 要跳系统设置页授权，为这点精度折腾一圈不值。

小米、华为、OPPO、vivo 这些系统还要手动给自启动和后台运行权限，否则可能完全不响。这是系统限制，所有 App 都一样。

重启手机后提醒会自己恢复，manifest 里注册了 boot receiver。

## 项目结构

```
lib/
├── main.dart                         # 装配 Provider、主题、外壳
├── core/
│   ├── theme/
│   │   ├── app_palette.dart          # 颜色只在这里定义
│   │   ├── app_theme.dart            # ThemeData 构建
│   │   └── app_tokens.dart           # 间距、圆角、阴影、动画时长
│   ├── utils/day_x.dart              # 日期键、周一起点、ISO 周号
│   └── widgets/
│       ├── press_scale.dart          # 按压回弹，所有可点区域都套这层
│       ├── check_circle.dart         # 勾选圆，对勾自己画出来
│       ├── ring_progress.dart        # 环形进度
│       └── donut_chart.dart          # 分类分布
├── data/
│   ├── models/task.dart
│   ├── db/app_database.dart          # 建表和 v1 到 v3 的迁移
│   ├── repositories/task_repository.dart
│   └── services/
│       ├── ai_planner.dart           # 模型通道加本地规则通道
│       ├── notification_service.dart # 每晚和每周提醒
│       └── update_checker.dart       # 读版本文件
├── viewmodels/
│   ├── task_store.dart               # 唯一状态源
│   └── settings_model.dart
└── views/
    ├── home_shell.dart
    ├── ai/ai_sheet.dart
    ├── review/review_sheet.dart
    ├── week/
    ├── stats/stats_screen.dart
    └── settings/
```

颜色只在一个文件里定义，别处没有写死的十六进制值。

图表全部用 `CustomPainter` 画，没有引图表库。

## 技术选型

| 层 | 选择 | 原因 |
|---|---|---|
| 框架 | Flutter 3.50 / Dart 3.14 | 一套代码双端，自绘方便 |
| 状态 | provider 加 ChangeNotifier | 单用户 App，比 Riverpod 少写样板 |
| 存储 | sqflite 和 shared_preferences | 离线，体积小，按日期建了索引 |
| 图表 | 手写 CustomPainter | 不加依赖，样子完全可控 |
| AI | http 加 OpenAI 兼容接口 | 不绑某一家厂商 |

直接依赖八个：`provider`、`sqflite`、`path`、`shared_preferences`、`http`、`url_launcher`、`flutter_local_notifications`、`timezone`。

## 自己打包

需要 Flutter 3.5x、JDK 17，Android SDK 要有 platform 36 和 build-tools 36。

```bash
git clone https://github.com/Alphia-1/weeklist.git
cd weeklist
flutter pub get
flutter build apk --release --split-per-abi
```

产物在 `build/app/outputs/flutter-apk/`。拷进手机点开装，允许未知来源就行。

首次构建要拉 Gradle 和全部依赖，等几分钟。

### 发版时两处版本号要一起改

`pubspec.yaml` 的 `version: 1.2.0+3`，和 `lib/data/services/update_checker.dart` 里的 `AppVersion.code = 3`。

## 已知限制

只做了 Android。Dart 代码是双端的，但出 iOS 包得有 Mac 和苹果开发者账号。

没有云同步，数据都在一台手机上。换设备前先用导出。

没有专注计时，所以分类分布按已完成任务数算，不是按小时。

还没有重复任务。每周固定的事要重新填一遍，好在 AI 排程填起来快。

release 包用的是调试签名，自己用没问题，上架不行。

App 能发现新版本并打开下载页，但不能自己装。这是 Android 的限制。

没有桌面小组件。

## 致谢

功能和设计参考过下面这些项目，没有复制任何一行代码，只借鉴了思路和交互方式。版权保护的是表达，不是想法。

| 项目 | 参考了什么 |
|---|---|
| [FriesI23/mhabit](https://github.com/FriesI23/mhabit) | 习惯打分和长期趋势的可视化 |
| [InlitX/streak](https://github.com/InlitX/streak) | 强调色体系、活动热力图的呈现 |
| [designDo/flutter-checkio](https://github.com/designDo/flutter-checkio) | 主题和字体切换 |
| [eomapps/habittrack_flutter](https://github.com/eomapps/habittrack_flutter) | Provider、MVVM 和 sqflite 的分层 |
| [kpanko/todoistScheduler](https://github.com/kpanko/todoistScheduler) | 每日容量上限，超了往后顺延 |
| [Henry-Li-R/SnapNShift](https://github.com/Henry-Li-R/SnapNShift) | 一键批量顺延逾期任务 |
| [kaustubhjadhav-cs/TodoLoggerApp](https://github.com/kaustubhjadhav-cs/TodoLoggerApp) | 记录任务被推迟了多少天 |
| [YZune/WakeupSchedule_Kotlin](https://github.com/YZune/WakeupSchedule_Kotlin) | 课表导入走截图加模型解析（还没做） |
| [dan-labs-ai/flutter-claw](https://github.com/dan-labs-ai/flutter-claw) | Flutter 端 agent 的 tool-calling 架构（还没做） |
| [3d-jq/personal-agent-app](https://github.com/3d-jq/personal-agent-app) | agent 工具白名单和只读隔离（还没做） |

其余是自己写的：全部 Dart 代码、图标（`tool/make_icon.py` 生成的，没用第三方素材）、配色、本地规则解析器。

## 许可

MIT，版权 2026 Alphia-1。

所有依赖都是宽松许可（BSD-3-Clause、MIT、BSD-2-Clause、Apache-2.0）。Flutter 构建时会把它们的许可证文本打包进 APK 的 NOTICES 文件。
