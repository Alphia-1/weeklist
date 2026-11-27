# WeekList

**A weekly planner for people who think in weeks, not in lists.**

Open the app and you see all seven days at once — tick things off as you go, and the week tells you how it went.

Flutter · Android · offline-first · no account · no tracking · data stays on your device

---

# English

## Why another to-do app

Most to-do lists are flat. You add things, they pile up, and you lose the sense of *when*. WeekList is built around a single idea: **a week is the smallest unit you can actually feel**.

So the home screen is not a list — it is seven day-cards side by side, with today outlined and scrolled into view. Unfinished things don't quietly disappear; the app asks you about them.

## Features

| Feature | What it does |
|---|---|
| **Week board** | Seven day-cards in one scroll. Today is outlined and auto-scrolled into view |
| **Ticking off** | Tap the circle — it fills with an elastic animation, the check mark draws itself in, with a light haptic tap |
| **Add / edit / delete** | Floating `+` or the dashed row in each card. Tap a task title to edit; deletion is undoable |
| **Drag across days** | Long-press a task and drop it on another day-card; the target lights up |
| **Week navigation** | Arrows in the header. Once you leave the current week, a "back to this week" pill appears |
| **Folding** | More than 5 tasks in a day collapses into "N more · expand" |
| **Statistics** | Weekly completion ring, seven-day bar chart, 30-day area trend, full-clear streak, best day |
| **Categories** | Six of them (Work / Study / Life / Health / Read / Other). The ring colour of each checkbox *is* its category colour |
| **Three accents** | Coral (default) / Lilac / Ocean, switchable live in Settings |
| **Light & dark** | Follow system, or force either |
| **Font scale** | Standard / Larger / Large |
| **AI scheduling** | Say what you need in one sentence; it becomes dated, categorised tasks |
| **Overdue review** | On launch the app gathers everything you left unfinished and asks you about it |
| **Postpone counter** | Every task remembers how many times it has been pushed — the ones you keep avoiding become visible |
| **Daily & weekly reminders** | 20:30 every night, Sundays 21:00. Both off by default, both configurable |
| **Export** | Copies all tasks as JSON to the clipboard |

### Gestures

| Action | Result |
|---|---|
| Tap the circle | Tick / untick |
| Tap the task title | Open the editor sheet |
| Long-press a task | Pick it up; drop on another day to move it |
| Tap "Add task" in a card | New task, pre-set to that day |
| Tap the floating `+` | New task, default today |

## AI scheduling

Tap **✨** next to the month and describe your day in plain language:

```
Meeting tomorrow 3pm for two hours, lab report due before Thursday
```

It returns dated, categorised tasks — **as a preview, not written directly**. You can delete individual rows, change a category with one tap, then confirm.

Two engines:

| Engine | When | Capability |
|---|---|---|
| **Local rules** | No API key configured | Fully offline. Understands today/tomorrow/next Monday/this weekend/end of month, morning/afternoon/evening + hour, and common category keywords |
| **LLM** | API key configured | Handles complex phrasing; spills tasks onto later days when one day can't hold them |

The LLM path uses the **OpenAI-compatible format**, so DeepSeek, Qwen, Kimi and most relay services work. Point the base URL at `/v1`. If the request fails or the network is down, it silently falls back to local rules and tells you why in the panel — it never crashes.

**Your API key is stored only on the device.** Nothing is uploaded anywhere else.

## When plans change

Three entry points, ordered by how little effort they cost:

**1. The review sheet (main path)** — appears on launch

Everything you didn't finish in the past 7 days, one row each:

| Button | Result |
|---|---|
| Do it today | Moves to today, postpone counter +1 |
| Another day | Horizontal date picker, any day in the next two weeks |
| Drop it | Deleted |

Plus two bulk actions: **move all to today** / **let them all go** (the latter asks once).

Turn it off in Settings → "Review overdue tasks on launch".

**2. The amber strip on past days** — a past card with unfinished work shows `3 unfinished · move to today ›` at the bottom. One tap moves them all.

**3. Long-press and drag** — drop any task on another day-card.

> **Why count postponements.** Something pushed four times isn't a scheduling problem, it's an avoidance problem. Making that number visible does more than any reminder.

## Reminders — the honest version

1. **Off by default.** Turning them on requests notification permission (Android 13+ requires it explicitly; without it nothing is delivered at all).
2. **Inexact alarms**, so expect a delay of a few minutes. This is deliberate: exact alarms require a trip to the system settings on Android 14, and that is not worth it for minute-level precision.
3. **Chinese OEMs need manual approval.** MIUI / EMUI / ColorOS / OriginOS restrict background work aggressively. You need to grant "autostart" and "allow background activity" to WeekList, or reminders may not fire. This affects every app on those ROMs — it is not a bug in WeekList.
4. **Reminders survive a reboot** (a boot receiver is declared in the manifest).

## Project structure

```
lib/
├── main.dart                         # entry: providers, theme, shell
├── core/
│   ├── theme/
│   │   ├── app_palette.dart          # the only place colours are defined
│   │   ├── app_theme.dart            # ThemeData builder
│   │   └── app_tokens.dart           # spacing / radius / shadow / durations
│   ├── utils/day_x.dart              # day keys, Monday-based weeks, ISO week number
│   └── widgets/
│       ├── press_scale.dart          # press feedback used by every tappable surface
│       ├── check_circle.dart         # hand-drawn checkbox with a growing tick
│       ├── ring_progress.dart        # gradient progress ring
│       └── donut_chart.dart          # category distribution ring
├── data/
│   ├── models/task.dart
│   ├── db/app_database.dart          # schema + migrations (v1 → v3)
│   ├── repositories/task_repository.dart
│   └── services/
│       ├── ai_planner.dart           # LLM channel + local rule channel
│       ├── notification_service.dart # daily / weekly local reminders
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

Changing the colour scheme touches exactly one file: `lib/core/theme/app_palette.dart`. No hard-coded hex values anywhere else.

All charts are drawn with `CustomPainter` — no charting library.

## Tech stack

| Layer | Choice | Why |
|---|---|---|
| Framework | Flutter 3.50 / Dart 3.14 | One codebase, strong custom-drawing support |
| State | `provider` + `ChangeNotifier` | Less boilerplate than Riverpod for a single-user app |
| Storage | `sqflite` + `shared_preferences` | Offline, small, indexed by date |
| Charts | hand-drawn `CustomPainter` | Zero dependencies, full control |
| AI | `http` + OpenAI-compatible API | Not tied to any vendor |

Seven direct dependencies: `provider` `sqflite` `path` `shared_preferences` `http` `url_launcher` `flutter_local_notifications` `timezone`.

## Build from source

Requirements: Flutter 3.5x, JDK 17, Android SDK with platform 36 and build-tools 36.

```bash
git clone https://github.com/Alphia-1/weeklist.git
cd weeklist
flutter pub get
flutter build apk --release --split-per-abi
```

Output: `build/app/outputs/flutter-apk/app-arm64-v8a-release.apk`

Copy it to your phone and open it — you'll need to allow "install from unknown sources".

> First build downloads the Gradle distribution and all dependencies, so expect it to take several minutes.

## Known limitations

1. **Android only.** The code is cross-platform, but building for iOS needs a Mac plus an Apple Developer account (99 USD/year) or TestFlight.
2. **No cloud sync.** Data lives on one device. Use Export before switching phones.
3. **No focus timer.** The category distribution chart therefore counts *completed tasks*, not hours.
4. **No recurring tasks yet.** Weekly fixed items have to be re-entered (AI scheduling makes this fast).
5. **The release APK is debug-signed.** Fine for personal use; a store release needs a proper keystore.
6. **Updates cannot install silently.** Android does not allow non-system apps to do that — the app can only detect a new version and open the download.
7. **No iOS widgets, no wearable support.**

## Acknowledgements

The design and feature set were informed by the following open-source projects. **No code was copied** — only ideas and interaction patterns were borrowed (copyright protects *expression*, not *ideas*).

| Project | What was borrowed |
|---|---|
| [FriesI23/mhabit](https://github.com/FriesI23/mhabit) | Scoring and long-term trend visualisation |
| [InlitX/streak](https://github.com/InlitX/streak) | Accent-colour system, activity heatmap presentation |
| [designDo/flutter-checkio](https://github.com/designDo/flutter-checkio) | Theme and font switching |
| [eomapps/habittrack_flutter](https://github.com/eomapps/habittrack_flutter) | Provider + MVVM + sqflite layering |
| [kpanko/todoistScheduler](https://github.com/kpanko/todoistScheduler) | "Daily capacity, overflow to later days" scheduling idea |
| [Henry-Li-R/SnapNShift](https://github.com/Henry-Li-R/SnapNShift) | One-tap bulk reschedule of overdue work |
| [kaustubhjadhav-cs/TodoLoggerApp](https://github.com/kaustubhjadhav-cs/TodoLoggerApp) | The "how many days has this been postponed" metric |
| [YZune/WakeupSchedule_Kotlin](https://github.com/YZune/WakeupSchedule_Kotlin) | Timetable import via "screenshot → LLM parsing" (not yet implemented) |
| [dan-labs-ai/flutter-claw](https://github.com/dan-labs-ai/flutter-claw) | Tool-calling agent architecture for Flutter (not yet implemented) |
| [3d-jq/personal-agent-app](https://github.com/3d-jq/personal-agent-app) | Agent tool allow-listing / read-only isolation (not yet implemented) |

Entirely original: all Dart code, the app icon (generated by `tool/make_icon.py`, no third-party assets), the colour system, and the local rule parser.

## License

[MIT](LICENSE) © 2026 Alphia-1

Third-party dependencies are all permissively licensed (BSD-3-Clause / MIT / BSD-2-Clause / Apache-2.0). Flutter automatically bundles their licence texts into the APK's `NOTICES` file at build time.

---
---

# 中文版

## 为什么还要再做一个待办 App

大多数清单是平的：加进去、堆起来，然后你失去了「什么时候」的感觉。WeekList 只围绕一个想法做——**一周是你能真正感知到的最小单位**。

所以首页不是列表，而是七张日卡并排；今天那张描边高亮，打开就滚到它。没做完的事不会悄悄消失，App 会来问你。

## 这一版有什么

| 功能 | 说明 |
|---|---|
| 周历清单 | 一周七天纵向卡片，今天那张描边高亮，打开自动滚到今天 |
| 勾选完成 | 按圆圈勾，圆圈填充 + 对勾生长动画 + 极轻触感反馈 |
| 增 / 删 / 改 | 右下 `+` 新建；点任务文字编辑；编辑层里可改日期或删除（删除可撤销） |
| 跨天拖拽 | **长按任务行**拖到另一天的卡片上，卡片会亮起来接住它 |
| 周切换 | 顶部左右箭头翻周，翻走之后右上角出现「回到本周」 |
| 折叠 | 一天超过 5 条自动折叠成「还有 N 条 · 展开」 |
| 完成率 | 顶部进度条 + 百分比，统计页环形图 |
| 统计 | 本周完成率 / 七天分布柱状 / 近 30 天面积趋势 / 连续全清天数 / 最佳一天 |
| 分类 | 6 类（工作/学习/生活/健身/阅读/其他），任务圆圈的颜色就是分类色 |
| 三套配色 | 珊瑚橘（默认）/ 雾紫 / 雾蓝，在「我的 → 主题色」实时切换 |
| 深浅色 | 跟随系统 / 强制浅色 / 强制深色 |
| 字号 | 标准 / 稍大 / 大（全局缩放） |
| AI 排程 | 首页右上「✨ 排一下」，一句话说清楚要做什么，自动拆成任务、分好日期和分类 |
| 逾期回顾 | 打开 App 时自动问：之前没做完的，今天做 / 换一天 / 算了 |
| 拖了几次 | 每件任务都会记被推迟的次数，回顾面板里标「拖了 3 次」 |
| 每晚提醒 | 默认关闭。开了之后每晚 20:30 提醒收尾（时间可改） |
| 周日复盘 | 默认关闭。每周日 21:00 提醒把这周收个尾（时间可改） |
| 导出 | 「我的 → 导出备份」把全部任务复制成 JSON 到剪贴板 |

### 手势对照

| 操作 | 结果 |
|---|---|
| 点圆圈 | 勾上 / 取消 |
| 点任务文字 | 打开编辑层 |
| 长按任务行 | 进入拖拽，拖到别的日期卡片松手即移动 |
| 点卡片底部「添加任务」 | 新建并预设为那一天 |
| 点右下悬浮 `+` | 新建，默认今天 |

## AI 排程怎么用

首页月份行右边有个「✨ 排一下」，点开输入一句话：

```
明天下午三点开组会两小时，周四之前交实验报告
这周背完四级单词，每天半小时；周末去健身房
```

它会拆成：

| 任务 | 日期 | 时间 | 分类 |
|---|---|---|---|
| 开组会 | 11-28 周六 | 15:00 | 工作 |
| 交实验报告 | 12-03 周四 | — | 学习 |
| 背完四级单词 | 11-27 周五 | — | 学习 |
| 健身房 | 11-28 周六 | — | 健身 |

结果**先给你看，不直接写**：可以逐条删、点分类改，确认后「全部加入计划表」。

### 两条通道

| 通道 | 触发条件 | 能力 |
|---|---|---|
| **本地规则** | 没配 API Key | 离线可用。认识 今天/明天/后天/周几/下周/周末/月底/X月X日、上午下午晚上X点、以及常见分类词 |
| **大模型** | 「我的 → AI 排程」填了接口 | 理解复杂表达、一天排不开时自动往后顺延 |

大模型走 **OpenAI 兼容格式**，所以 DeepSeek、通义、Kimi、各种中转站都能填。地址填到 `/v1` 就行（例如 `https://api.deepseek.com/v1`），模型名留空默认 `deepseek-chat`。

**Key 只存在手机本地**，不上传任何第三方。填错或断网不会崩，会自动退回本地规则并在面板上告诉你原因。

## 计划有变的时候怎么办

三种入口，按"顺手程度"排：

**1. 打开 App 时自动弹（主入口）**

过去 7 天没勾的任务会攒成一张清单弹出来，每一条可以：

| 操作 | 结果 |
|---|---|
| 今天做 | 挪到今天，推迟次数 +1 |
| 换一天 | 弹横向日期胶囊，选未来两周内任意一天 |
| 算了 | 直接删掉 |

顶部还有两个批量键：**全部挪到今天** / **全部放下**（后者会二次确认）。

不想每次被打扰：「我的 → 启动时回顾逾期」关掉。

**2. 翻到过去某一天时的快捷条**

过去日期的卡片，只要还有没做完的，底部会出现一条橙色提示：

> 🕘 3 件没做完　　挪到今天 ›

点一下全部挪过来。

**3. 长按拖拽**

长按任意任务行拖到别的日期卡片上松手，卡片会亮起来接住它。

> **为什么记「拖了几次」**：一件被推迟 4 次的事，基本不是"没时间"，是"不想做"。让这个数字露出来，比任何提醒都管用。

## 关于提醒的几个现实

1. **默认是关的**。开了之后第一次会申请通知权限（Android 13+ 必须显式申请，不申请一条都发不出来）。
2. **用的是非精确闹钟**，误差可能几分钟到十几分钟。这是故意的：精确闹钟在 Android 14 上要跳系统设置页授权，为了几分钟精度换一个劝退弹窗不值得。
3. **国内手机要手动放行**。小米/华为/OPPO/vivo 这些系统对后台限制很严，需要在系统设置里给 WeekList 开「自启动」和「允许后台运行」，否则提醒可能不响。这是所有国产 ROM 的通病，不是 App 的 bug。
4. **手机重启后提醒会自动恢复**（manifest 里注册了 boot receiver）。

## 项目结构

```
lib/
├── main.dart                         # 入口：装配 Provider、主题、外壳
├── core/
│   ├── theme/
│   │   ├── app_palette.dart          # 三套强调色 + 深浅底色的唯一来源
│   │   ├── app_theme.dart            # ThemeData 构建（字号阶梯、圆角、组件主题）
│   │   └── app_tokens.dart           # 间距 / 圆角 / 阴影 / 动画时长
│   ├── utils/day_x.dart              # 日期键、周一起点、ISO 周号、中文星期
│   └── widgets/
│       ├── press_scale.dart          # 通用按压回弹（所有可点区域都套这层）
│       ├── check_circle.dart         # 手绘勾选圆（带描边生长动画）
│       ├── ring_progress.dart        # 环形进度（渐变弧 + 圆头）
│       └── donut_chart.dart          # 分类分布环形图
├── data/
│   ├── models/task.dart              # 任务模型（分类 + 推迟次数）
│   ├── db/app_database.dart          # SQLite 单例、建表、v1→v3 迁移
│   ├── repositories/task_repository.dart
│   └── services/
│       ├── ai_planner.dart           # AI 解析：大模型通道 + 本地规则通道
│       ├── notification_service.dart # 每晚/每周本地提醒
│       └── update_checker.dart       # 版本比较（只读版本文件，不负责安装）
├── viewmodels/
│   ├── task_store.dart               # 唯一状态源：当前周、按天分组、统计、逾期查询
│   └── settings_model.dart           # 主题/字号/AI/提醒/更新，落 SharedPreferences
└── views/
    ├── home_shell.dart               # 底部导航 + 启动时检查逾期
    ├── ai/ai_sheet.dart              # AI 排程面板
    ├── review/review_sheet.dart      # 逾期回顾面板
    ├── week/                         # 首页与日卡
    ├── stats/stats_screen.dart       # 统计（图表全部自绘）
    └── settings/                     # 我的 / AI 配置 / 检查更新
```

**改色只改一个文件**：`lib/core/theme/app_palette.dart`。页面里没有任何写死的十六进制颜色。

**加字段**：改 `data/models/task.dart` 的 `toMap/fromMap`，同时把 `app_database.dart` 的 `version` 加 1 并写 `onUpgrade`。

## 技术选型

| 层 | 选择 | 为什么 |
|---|---|---|
| 框架 | Flutter 3.50 / Dart 3.14 | 一套代码双端，自绘能力强 |
| 状态 | provider + ChangeNotifier | 比 Riverpod 少写样板，单机 App 够用 |
| 存储 | sqflite（任务）+ shared_preferences（设置） | 离线、轻、按日期建了索引 |
| 图表 | 全部 CustomPainter 手绘 | 零额外依赖，样式完全可控 |
| AI | http + OpenAI 兼容接口 | 不绑定任何一家厂商，换模型只改地址 |

直接依赖 8 个：`provider` `sqflite` `path` `shared_preferences` `http` `url_launcher` `flutter_local_notifications` `timezone`。

## 自己打包

需要 Flutter 3.5x、JDK 17、Android SDK（platform 36 + build-tools 36）。

```bash
git clone https://github.com/Alphia-1/weeklist.git
cd weeklist
flutter pub get
flutter build apk --release --split-per-abi
```

产物：`build/app/outputs/flutter-apk/app-arm64-v8a-release.apk`

拷进手机，点开安装，允许「安装未知来源应用」即可。

> 首次构建要下载 Gradle 和全部依赖，可能要几分钟到十几分钟。

### 发版时记得改两处版本号

`pubspec.yaml` 的 `version: 1.2.0+3` 和 `lib/data/services/update_checker.dart` 里的 `AppVersion.code = 3`，两处必须同步。

## 已知限制

1. **只做了 Android**。代码是双端的，但出 iOS 包必须用 Mac + 苹果开发者账号（99 美元/年）或 TestFlight。
2. **没有云同步**。数据只在当前手机，换机或卸载即丢。要迁移先用「导出备份」。
3. **没有专注计时**。所以统计页的分类分布是按「已完成任务数」算的，不是按小时。
4. **没有重复任务**。每周固定的事目前要手填，但 AI 排程可以一次说清楚排一遍。
5. **release 包用的是调试签名**。自己装着用没问题；将来要上架应用商店必须换正式签名。
6. **更新不能静默安装**。这是 Android 的限制，只能做到发现新版后跳转下载。
7. **没有桌面小组件，没有手环支持。**

## 致谢

功能和设计参考过下面这些开源项目，但**没有复制任何一行代码**，只借鉴了思路与交互范式（版权保护的是"表达"，不保护"思想"）：

| 项目 | 参考了什么 |
|---|---|
| [FriesI23/mhabit](https://github.com/FriesI23/mhabit) | 习惯打分与长期趋势的可视化思路 |
| [InlitX/streak](https://github.com/InlitX/streak) | 强调色体系、活动热力图的呈现方式 |
| [designDo/flutter-checkio](https://github.com/designDo/flutter-checkio) | 主题与字体切换的产品做法 |
| [eomapps/habittrack_flutter](https://github.com/eomapps/habittrack_flutter) | Provider + MVVM + sqflite 的分层骨架 |
| [kpanko/todoistScheduler](https://github.com/kpanko/todoistScheduler) | 「每日容量上限，超出往后顺延」的排程思路 |
| [Henry-Li-R/SnapNShift](https://github.com/Henry-Li-R/SnapNShift) | 一键把逾期任务整体顺延 |
| [kaustubhjadhav-cs/TodoLoggerApp](https://github.com/kaustubhjadhav-cs/TodoLoggerApp) | 「一个任务被推迟了几天」这个指标 |
| [YZune/WakeupSchedule_Kotlin](https://github.com/YZune/WakeupSchedule_Kotlin) | 课表导入走「截图交给大模型解析」的取巧路径（尚未实现） |
| [dan-labs-ai/flutter-claw](https://github.com/dan-labs-ai/flutter-claw) | Flutter 端 agent 的 tool-calling 架构范式（尚未实现） |
| [3d-jq/personal-agent-app](https://github.com/3d-jq/personal-agent-app) | agent 工具的白名单 / 只读隔离权限设计（尚未实现） |

完全自有的部分：全部 Dart 代码、应用图标（`tool/make_icon.py` 生成，无第三方素材）、配色方案、AI 排程的本地规则解析器。

## 许可

[MIT](LICENSE) © 2026 Alphia-1

第三方依赖全部是宽松许可（BSD-3-Clause / MIT / BSD-2-Clause / Apache-2.0），允许商用、闭源、修改，唯一义务是保留版权声明——Flutter 构建时会自动把所有依赖的许可证汇总进 APK 的 `NOTICES` 文件。
