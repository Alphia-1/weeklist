# WeekList 暂定目标（三条）

> 状态：**全部暂定，未开工**。2026-11-27 由本人提出。
> 本文档的作用：等哪天说「开工」，直接从这里接着做，不用重新讨论。
>
> ⚠️ 每次开工前必守：**先调研 GitHub 同类优秀项目，说明借鉴了谁、抄了哪一层，再动手。**

---

## 目标一 · AI 排程（已有基础版，待增强）

**本人原话**：加入 AI 功能（使用更方便），用户输入任务，然后 AI 合理放进计划表。

**当前状态**：v1.1.0 已实现基础版。

- 首页「✨ 排一下」→ 输入一句话 → 拆成带日期/时间/分类的任务 → 逐条确认 → 批量写入
- 双通道：配了 Key 走大模型（OpenAI 兼容），没配走本地正则
- 局限：**一次性解析，模型看不到已有任务、不知道哪天有课**，所以「合理」是打折扣的

**增强方向**（依赖目标二、三）：
- 有课表后，排程避开上课时间
- 有每日容量上限后（参考 `kpanko/todoistScheduler` 的 TASKS_PER_DAY），超出的自动往后顺延
- 变成目标二里的一个工具，而不是独立入口

---

## 目标二 · 打入 AI agent harness

**本人原话**：打入 AI agent harness，你应该知道我什么意思，我不善表达。

**我的理解（已向本人确认过差异）**：

现在的 AI 是「翻译官」——模型只输出 JSON，App 照着写入，一步结束。
harness 是「能动手的助理」——模型通过 **function calling** 调用 App 暴露的工具，能多轮循环、能看结果调整、能自己纠错，**写操作要人确认**。

四件事的差别：

| 维度 | 现在 | harness |
|---|---|---|
| 动作能力 | 只输出文本 | 调用工具 |
| 步数 | 1 步 | 多轮循环 |
| 上下文 | 只能从一句话里猜 | 主动查询任务/课表/统计 |
| 纠错 | 无 | 工具错误回填给模型自纠 |
| 安全 | 无动作，无风险 | 写操作弹卡片确认 |

### 设计草案

```
lib/agent/
├── agent_loop.dart          # 主循环：LLM ↔ 工具，最多 8 轮防死循环
├── tools/
│   ├── tool_def.dart        # 工具接口：name / description / JSON Schema / 风险级别
│   ├── read_tools.dart      # 只读：query_tasks、query_schedule、query_stats
│   └── write_tools.dart     # 写：add_task、move_task、complete_task、reschedule_overdue
├── agent_session.dart       # 一次会话的上下文、已确认权限、轮次计数
└── ui/
    ├── agent_chat_sheet.dart  # 对话界面
    └── tool_call_card.dart    # 工具调用可视化（"正在查询本周任务…找到 12 件"）
```

**权限模型**（重点，这是本人最在意的方向）

- `ToolRisk.read` → 直接执行
- `ToolRisk.write` → 弹确认卡片：「要改这 2 件，允许吗」/ 拒绝 / 本次会话内都允许
- 单次会话轮次上限 8，超了强制收尾
- 所有工具调用留痕（可在会话里展开看）

**上下文注入**（system prompt 里带）
- 今天日期、本周范围
- 本周任务摘要（压缩成 标题|日期|状态|分类）
- 课表摘要（哪天几点有课）
- 用户偏好

### 借力对象

| 项目 | 借什么 |
|---|---|
| `dan-labs-ai/flutter-claw`（MIT） | `ClawAgent(system:, tools:[...])` → `agent.run()` 的架构范式；自称与 Claude Code 同构 |
| `3d-jq/personal-agent-app` | 13 种工具 + **工具白名单 / 只读隔离**（"Agent 只能调只读工具，用户数据零污染"）——权限设计直接借鉴 |
| `flutter_ai_toolkit`（Google 官方） | 多轮 / 流式 / function calling 的聊天 UI 范式 |

---

## 目标三 · 上传自己的课程表

**本人原话**：可以上传自己的课程表。

**为什么重要**：课表是「时间占用层」。AI 不知道你周四满课，就永远排不出合理的计划。**它是目标二的输入，不是独立功能。**

### 功能设计

**导入三条路，按实现成本排**

1. **截图导入（主路径，学 WakeUp）**
   上传教务系统截图 → 发给多模态模型（需要支持视觉的模型，如 gpt-4o / qwen-vl）→ 返回结构化课程 → 预览确认 → 导入
2. **文本粘贴（降级路径，本地能解析）**
   `周一 1-2节 高等数学 教二301` 这种格式，本地正则就能拆
3. **手动录入**
   周视图点空白格直接加

**数据结构**

```dart
class Course {
  String name;
  int weekday;        // 1-7
  int startSection;   // 第几节开始
  int endSection;
  String? location;
  String? teacher;
  List<int> weeks;    // 或 startWeek/endWeek + odd/even 单双周
  int colorIndex;     // 同名课程同色
}
```

**UI**
- 课表页：7×N 网格，今天那列高亮
- 课表不占任务列表，作为**背景占用**显示
- AI 排程时作为约束传入

### 借力对象

| 项目 | 借什么 |
|---|---|
| `YZune/WakeupSchedule_Kotlin`（WakeUp 课程表） | **不自建 OCR**，走"截图 → 大模型解析 → 粘贴导入"；同名课程同色；单双周 |
| `Ricraft/wakeup-schedule`（Windows 版） | Excel / HTML / 文本导入；冲突检测；周次管理 |

---

## 依赖关系与建议顺序

```
目标三（课表）  ──提供时间约束──▶  目标一（AI 排程变合理）
       │                                    ▲
       └──提供 query_schedule 工具──▶  目标二（harness）
```

**建议：课表 → harness → 增强排程**

理由：
1. 课表是数据基础，先有它，后面两个才有意义
2. harness 需要工具集，课表查询是其中一个工具
3. 排程增强是前两个做完后的自然结果

**但这三条目前都只是暂定，未开工。**

---

## 开工前的检查清单

- [ ] 重新调研一遍 GitHub（隔了时间，可能有新项目）
- [ ] 确认本人的 AI Key 是否支持 function calling（多数 OpenAI 兼容接口都支持，但中转站不一定）
- [ ] 确认课表截图解析用哪个视觉模型
- [ ] 决定 harness 用 `flutter_claw` 还是自己写（自己写可控性更高，且我们工具集很小）
