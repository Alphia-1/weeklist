# WeekList

以「周」为单位的清单与打卡 App。打开就是本周七天并排，每天勾选任务，一眼看出这周过得怎么样。

Flutter 单机版 · 无账号 · 无联网 · 数据全在本机。

---

## 一、这一版有什么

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
| 三套配色 | 珊瑚橘（默认）/ 雾紫 / 雾蓝，在「我的 → 主题色」实时切换 |
| 深浅色 | 跟随系统 / 强制浅色 / 强制深色 |
| 字号 | 标准 / 稍大 / 大（全局缩放） |
| 导出 | 「我的 → 导出备份」把全部任务复制成 JSON 到剪贴板 |
| **AI 排程** | 首页右上「✨ 排一下」，一句话说清楚要做什么，自动拆成任务、分好日期和分类 |
| **分类** | 6 类（工作/学习/生活/健身/阅读/其他），任务圆圈的颜色就是分类色，统计页有分布环形图 |
| **检查更新** | 「我的 → 检查更新」，填一个版本 JSON 地址就能发现新版并跳转下载 |
| **逾期回顾** | 打开 App 时自动问：之前没做完的，今天做 / 换一天 / 算了 ｜可以批量"全部挪到今天" |
| **拖了几次** | 每件任务都会记被推迟的次数，回顾面板里标「拖了 3 次」，躲不掉的事一眼看得见 |
| **每晚提醒** | 默认关闭。开了之后每晚 20:30 提醒收尾（时间可改） |
| **周日复盘** | 默认关闭。每周日 21:00 提醒把这周收个尾（时间可改） |

### 手势对照

| 操作 | 结果 |
|---|---|
| 点圆圈 | 勾上 / 取消 |
| 点任务文字 | 打开编辑层 |
| 长按任务行 | 进入拖拽，拖到别的日期卡片松手即移动 |
| 点卡片底部「添加任务」 | 新建并预设为那一天 |
| 点右下悬浮 `+` | 新建，默认今天 |

---

## 一·五、AI 排程怎么用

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

结果可以逐条删、点分类改，确认后「全部加入计划表」。

### 两条通道

| 通道 | 触发条件 | 能力 |
|---|---|---|
| **本地规则** | 没配 API Key | 离线可用。认识 今天/明天/后天/周几/下周/周末/月底/X月X日、上午下午晚上X点、以及常见分类词 |
| **大模型** | 「我的 → AI 排程」填了接口 | 理解复杂表达、一天排不开时自动往后顺延 |

大模型走 **OpenAI 兼容格式**，所以 DeepSeek、通义、Kimi、各种中转站都能填。地址填到 `/v1` 就行（例如 `https://api.deepseek.com/v1`），模型名留空默认 `deepseek-chat`。

**Key 只存在手机本地**，不上传任何第三方。填错或断网不会崩，会自动退回本地规则并在面板上告诉你原因。

---

## 一·六、怎么发布新版本（让「检查更新」生效）

Android 不允许 App 自己静默安装，所以只能做到「发现新版 → 拉起下载 → 你点安装」。步骤：

1. 把 APK 传到一个能直链的地方（GitHub Releases 最省事）
2. 再放一个 JSON 文件，内容长这样：

```json
{
  "versionCode": 3,
  "versionName": "1.2.0",
  "notes": "新增专注计时",
  "apkUrl": "https://github.com/你的用户名/仓库/releases/download/v1.2.0/WeekList-arm64.apk",
  "pageUrl": "https://github.com/你的用户名/仓库/releases/latest"
}
```

3. 把这个 JSON 的地址填进 App：「我的 → 检查更新」

`versionCode` 要比当前的大（当前是 **2**）。每次发版记得同时改两处：`pubspec.yaml` 的 `version: x.y.z+n`，和 `lib/data/services/update_checker.dart` 里的 `AppVersion.code`。

---

## 一·七、逾期怎么处理（计划有变的时候）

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

> 🕘 3 件没做完 &nbsp;&nbsp; 挪到今天 ›

点一下全部挪过来。

**3. 长按拖拽**

长按任意任务行拖到别的日期卡片上松手，卡片会亮起来接住它。

> **为什么记「拖了几次」**：一件被推迟 4 次的事，基本不是"没时间"，是"不想做"。让这个数字露出来，比任何提醒都管用。

---

## 一·八、关于提醒的几个现实

1. **默认是关的**。开了之后第一次会申请通知权限（Android 13+ 必须显式申请，不申请一条都发不出来）。
2. **用的是非精确闹钟**，误差可能几分钟到十几分钟。这是故意的：精确闹钟在 Android 14 上要跳系统设置页授权，为了几分钟精度换一个劝退弹窗不值得。
3. **国内手机要手动放行**。小米/华为/OPPO/vivo 这些系统对后台限制很严，需要在系统设置里给 WeekList 开「自启动」和「允许后台运行」，否则提醒可能不响。这是所有国产 ROM 的通病，不是 App 的 bug。
4. **手机重启后提醒会自动恢复**（manifest 里注册了 boot receiver）。

---

## 二、项目结构



```
lib/
├── main.dart                     # 入口：装配 Provider、主题、外壳
├── core/
│   ├── theme/
│   │   ├── app_palette.dart      # 三套强调色 + 深浅底色的唯一来源
│   │   ├── app_theme.dart        # ThemeData 构建（字号阶梯、圆角、组件主题）
│   │   └── app_tokens.dart       # 间距 / 圆角 / 阴影 / 动画时长
│   ├── utils/day_x.dart          # 日期键、周一起点、ISO 周号、中文星期
│   └── widgets/
│       ├── press_scale.dart      # 通用按压回弹（所有可点区域都套这层）
│       ├── check_circle.dart     # 手绘勾选圆（带描边生长动画）
│       └── ring_progress.dart    # 环形进度（渐变弧 + 圆头）
├── data/
│   ├── models/task.dart          # 任务模型（分类 + 推迟次数）
│   ├── db/app_database.dart      # SQLite 单例、建表、v1→v3 迁移
│   ├── repositories/task_repository.dart  # 所有 SQL 收口在这里
│   └── services/
│       ├── ai_planner.dart       # AI 解析：大模型通道 + 本地规则通道
│       ├── notification_service.dart # 每晚/每周本地提醒
│       └── update_checker.dart   # 版本比较（只读版本文件，不负责安装）
├── viewmodels/
│   ├── task_store.dart           # 唯一状态源：当前周、按天分组、统计、逾期查询
│   └── settings_model.dart       # 主题/字号/AI/提醒/更新，落 SharedPreferences
└── views/
    ├── home_shell.dart           # 底部导航 + 启动时检查逾期
    ├── ai/ai_sheet.dart          # AI 排程面板
    ├── review/review_sheet.dart  # 逾期回顾面板（今天做/换一天/算了）
    ├── week/
    │   ├── week_screen.dart      # 首页
    │   └── widgets/
    │       ├── week_header.dart       # 周号 / 月份 / 进度条 / AI 入口
    │       ├── day_card.dart          # 一天的卡片（含拖拽接收）
    │       ├── task_tile.dart         # 任务行 + 拖拽残影
    │       └── task_editor_sheet.dart # 底部编辑层（含分类选择）
    ├── stats/stats_screen.dart    # 统计（图表全部 CustomPainter 自绘）
    └── settings/
        ├── settings_screen.dart   # 我的
        ├── ai_config_sheet.dart   # AI 接口配置
        └── update_sheet.dart      # 检查更新
```

**改色只改一个文件**：`core/theme/app_palette.dart`。页面里没有任何写死的十六进制颜色。

**加字段**：改 `data/models/task.dart` 的 `toMap/fromMap`，同时把 `app_database.dart` 的 `version` 加 1 并写 `onUpgrade`。

---

## 三、技术选型

| 层 | 选择 | 为什么 |
|---|---|---|
| 框架 | Flutter 3.50 / Dart 3.14 | 一套代码双端，自绘能力强 |
| 状态 | provider + ChangeNotifier | 比 Riverpod 少写样板，单机 App 够用 |
| 存储 | sqflite（任务）+ shared_preferences（设置） | 离线、轻、按日期建了索引 |
| 图表 | 全部 CustomPainter 手绘 | 零额外依赖，样式完全可控，构建风险最低 |
| AI | http + OpenAI 兼容接口 | 不绑定任何一家厂商，换模型只改地址 |

依赖 6 个：`provider` `sqflite` `path` `shared_preferences` `http` `url_launcher`。

---

## 四、自己重新打包

环境已经装好，全部在 D 盘，不占 C 盘：

| 组件 | 路径 |
|---|---|
| Flutter 3.50.1 | `D:\dev\flutter` |
| JDK 17.0.21.1 | `D:\dev\jdk17` |
| Android SDK | `D:\dev\android-sdk`（platform 35/36 + build-tools 36 + platform-tools） |
| pub 缓存 | `D:\dev\pub-cache` |
| Gradle 缓存 | `D:\dev\gradle` |

### 方法一：双击脚本（推荐）

双击项目根目录的 `build_apk.bat`。

### 方法二：命令行

```bat
set JAVA_HOME=D:\dev\jdk17
set ANDROID_HOME=D:\dev\android-sdk
set PUB_CACHE=D:\dev\pub-cache
set GRADLE_USER_HOME=D:\dev\gradle
set PUB_HOSTED_URL=https://pub.flutter-io.cn
set FLUTTER_STORAGE_BASE_URL=https://storage.flutter-io.cn
set PATH=D:\dev\flutter\bin;D:\dev\jdk17\bin;%PATH%

cd /d C:\Users\21019\WorkBuddy\2026-11-27-12-47-26\weeklist
flutter build apk --release
```

产物：`build\app\outputs\flutter-apk\app-release.apk`

装到手机：把 APK 拷进手机 → 文件管理器点开 → 允许「安装未知来源应用」。

---

## 五、已知限制

1. **只做了 Android**。代码是双端的，但出 iOS 包必须用 Mac + 苹果开发者账号（99 美元/年）或 TestFlight。
2. **没有云同步**。数据只在当前手机，换机或卸载即丢。要迁移先用「导出备份」。
3. **没有专注计时**。所以统计页的分类分布是按「已完成任务数」算的，不是按小时（截图那种按专注时长的饼图需要先有计时器）。
4. **没有重复任务**。每周固定的事（比如「周三跑步」）目前要手填，但 AI 排程可以一次说清楚排一遍。
5. **release 包用的是调试签名**。自己装着用没问题；将来要上架应用商店必须换正式签名。
6. **更新不能静默安装**。这是 Android 的限制，只能做到发现新版后跳转下载。
7. **提醒依赖国产 ROM 放行**。见「一·八」。

### 下一步（按优先级）

1. 专注计时 + 按专注时长的饼图（对齐你发的那张截图）
2. 重复任务（每周X自动生成）
3. WebDAV 同步

---

## 六、致谢与许可

### 许可

本项目源码使用 [MIT License](LICENSE)。

第三方依赖全部是宽松许可（BSD-3-Clause / MIT / BSD-2-Clause / Apache-2.0），允许商用、闭源、修改，唯一义务是保留版权声明——而 Flutter 构建时会自动把所有依赖的许可证汇总进 APK 的 `NOTICES` 文件，这一步构建工具已经代劳了。

### 设计上的参考

功能与设计参考过下面这些开源项目，但**没有复制任何一行代码**，只借鉴了思路与交互范式（版权保护的是"表达"，不保护"思想"）：

| 项目 | 参考了什么 |
|---|---|
| [FriesI23/mhabit](https://github.com/FriesI23/mhabit) | 习惯打分与长期趋势的可视化思路 |
| [InlitX/streak](https://github.com/InlitX/streak) | 强调色体系、活动热力图的呈现方式 |
| [designDo/flutter-checkio](https://github.com/designDo/flutter-checkio) | 主题与字体切换的产品做法 |
| [eomapps/habittrack_flutter](https://github.com/eomapps/habittrack_flutter) | Provider + MVVM + sqflite 的分层骨架 |
| [kpanko/todoistScheduler](https://github.com/kpanko/todoistScheduler) | 「每日容量上限，超出往后顺延」的排程算法思路 |
| [Henry-Li-R/SnapNShift](https://github.com/Henry-Li-R/SnapNShift) | 一键把逾期任务整体顺延（Push Mode） |
| [kaustubhjadhav-cs/TodoLoggerApp](https://github.com/kaustubhjadhav-cs/TodoLoggerApp) | 「一个任务被推迟了几天」这个指标 |
| [YZune/WakeupSchedule_Kotlin](https://github.com/YZune/WakeupSchedule_Kotlin) | 课表导入走「截图交给大模型解析」的取巧路径（尚未实现） |
| [dan-labs-ai/flutter-claw](https://github.com/dan-labs-ai/flutter-claw) | Flutter 端 agent 的 tool-calling 架构范式（尚未实现） |
| [3d-jq/personal-agent-app](https://github.com/3d-jq/personal-agent-app) | agent 工具的白名单 / 只读隔离权限设计（尚未实现） |

### 完全自有的部分

- 全部 Dart 代码
- 应用图标（由 `tool/make_icon.py` 生成，没有使用任何第三方素材）
- 配色方案（`lib/core/theme/app_palette.dart`）
- AI 排程的本地规则解析器（`lib/data/services/ai_planner.dart`）
