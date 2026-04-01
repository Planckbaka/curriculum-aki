# brainstorm: 课表功能丰富化 — 流程深度分析

> 本文档是 `03-31-curriculum-import-export/prd.md` 的补充，聚焦于流程、依赖和风险评估。

---

## 一、自评：方案是过度设计还是设计不足？

**判断：偏过度设计（overengineered）**

原始方案 3 模块 11 子功能，对单个迭代来说偏重。核心问题：
- Phase A 5 个子功能（JSON导出/导入/iCal/截图/剪贴板）已经够一个完整迭代
- Phase B 4 个子功能（考试/通知/搜索/统计）跨越模型层、系统框架、UI 三层
- Phase C 2 个子功能（AI 解析/AI 分析）依赖 Phase A 的 DTO 层

**简化方案**：保留全部功能愿景，但拆为更小的可交付单元，每批 2-3 个功能。

---

## 二、当前 App 导航流程

```
TabView
├── Tab "课表" → NavigationStack → SchedulePlaceholderView
│   └── ScheduleView
│       ├── toolbar "+" → .sheet → CourseEditView(course: nil)  ← 唯一创建入口
│       ├── tap course block → .sheet → CourseDetailView
│       └── long-press → .sheet → CourseEditView(course: existing)
│
├── Tab "AI" → NavigationStack → AIChatView（已有 SSE 聊天 UI）
│
└── Tab "设置" → NavigationStack → SettingsPlaceholderView
    ├── NavigationLink → AIConfigView
    ├── NavigationLink → SemesterListView
    │   └── "+" / tap → .sheet → SemesterEditView
    └── NavigationLink → CourseListView
        └── "+" / tap → .sheet → CourseEditView
```

**关键发现**：
1. 课程创建只有一条路径：CourseEditView → CourseViewModel → ModelContext
2. Settings 是唯一的"功能管理中心"，新功能入口应加在这里
3. AI Tab 已经不是空占位符（已有 AIChatView），但只有通用聊天，无课表专用功能
4. 所有数据流都通过 `@Query` + `ModelContext`，没有 Service 层介入数据 CRUD

---

## 三、新增功能流程设计

### A1. JSON 导出 — 流程

```
用户路径：
  Settings → "数据管理" → "导出课表" → 选择学期 → 选择格式(JSON) → 系统分享 Sheet

数据流：
  @Query<Semester> → Semester.toDTO() → Course.toDTO() → ScheduleItem.toDTO()
  → CurriculumBackup(version: 1, exportedAt: Date(), semester:, courses:)
  → JSONEncoder().encode() → Data
  → FileManager.temporaryDirectory → file.json
  → ShareLink(item: fileURL)

技术要点：
  - DTO 层必须处理 @Relationship 的循环引用
  - JSONEncoder.dateEncodingStrategy = .iso8601
  - 临时文件生命周期：ShareLink 完成前不能删除
  - Security-scoped resource 不适用于导出（仅导入需要）

错误场景：
  - 无学期数据 → EmptyStateView
  - 无课程数据 → 提示"当前学期无课程"
  - 编码失败 → AppError.database
```

### A2. JSON 导入 — 流程

```
用户路径：
  Settings → "数据管理" → "导入课表" → fileImporter(.json)
  → 解析 → ImportPreviewView → 显示学期信息+课程数
  → 冲突检测 → ConflictResolveView → 用户选择策略
  → 确认导入 → 写入 SwiftData → 成功/失败

数据流：
  fileImporter → url.startAccessingSecurityScopedResource()
  → Data(contentsOf: url) → JSONDecoder().decode(CurriculumBackup.self)
  → url.stopAccessingSecurityScopedResource()
  → CurriculumBackup → SemesterDTO → Semester (new UUID)
  → CourseDTO → Course (new UUID, set semester)
  → ScheduleItemDTO → ScheduleItem (set course)
  → ConflictDetector.findConflicts() → [Conflict]
  → 用户选择：跳过/覆盖/保留两者
  → modelContext.insert() + modelContext.save()

⚠️ 关键陷阱：
  1. security-scoped URL 必须在 defer 中 stopAccessing
  2. 导入的 UUID 必须重新生成（避免与现有数据冲突）
  3. semester 关系必须从 "one" 侧设置（semester.courses = [...]）
  4. @Relationship cascade delete 意味着删除 semester 会删所有子数据
  5. 用户取消 fileImporter 时返回 CancellationError，不要当错误处理

冲突检测流程：
  对每个导入的 ScheduleItem:
    ConflictDetector.findConflicts(candidate: imported, existing: allExisting, currentWeek: nil)
    → 如果 currentWeek 为 nil，需要在所有周检测（遍历 1-16）
    → 现有 ConflictDetector 只检测单周，需要扩展或多次调用
```

### A3. iCal 导出 — 流程

```
用户路径：
  Settings → "数据管理" → "导出到日历" → 选择学期
  → 选择：分享 .ics 文件 / 保存到系统日历
  → 如果保存到系统日历：请求权限 → 逐课程创建 EKEvent → 完成

数据流（.ics 文件生成）：
  Semester.startDate + weekday → 计算 DTSTART
  ScheduleItem.weekType + startWeek/endWeek → RRULE
  → 逐 ScheduleItem 生成 VEVENT
  → 组装 VCALENDAR
  → 写入临时文件 .ics
  → ShareLink 分享

数据流（系统日历保存）：
  EKEventStore.requestFullAccessToEvents()
  → EKEventStore.defaultCalendarForNewEvents
  → 对每个 ScheduleItem:
    计算所有实际日期（展开 RRULE）
    → 每个日期创建一个 EKEvent（设置 title, location, startDate, endDate, timeZone）
    → eventStore.save(event, span: .thisEvent)
  → eventStore.commit()

⚠️ 关键陷阱：
  1. Info.plist 需添加 NSCalendarsFullAccessUsageDescription
  2. iOS 17+ 用 requestFullAccessToEvents()，iOS 16 用 requestAccess(to: .event)
  3. WeekType.odd/.even 不能直接映射 EKRecurrenceRule → 必须展开为单独事件
  4. RRULE 方案：
     - .all: FREQ=WEEKLY;COUNT=16 （单个 VEVENT）
     - .odd: FREQ=WEEKLY;INTERVAL=2;COUNT=8 （单个 VEVENT）
     - .even: FREQ=WEEKLY;INTERVAL=2;COUNT=8, DTSTART 从偶数周开始
     - 自定义周范围: FREQ=WEEKLY;COUNT=(endWeek-startWeek+1), DTSTART 偏移
  5. .ics 文件使用 CRLF (\r\n) 换行符
  6. 时区标记 DTSTART;TZID=Asia/Shanghai:20260302T080000
```

### A4. 截图/长图分享 — 流程

```
用户路径：
  ScheduleView → toolbar "分享"按钮 → 选择"导出图片"
  → 渲染 → 预览 → ShareLink 分享

数据流：
  ImageRenderer(content:
    WeekScheduleExportView(weekSchedule: items, semester: semester)
      .environment(\.colorScheme, .dark)  // 强制暗色
      .environment(\.modelContext, context) // ⚠️ @Query 不工作！
      .frame(width: 1080, height: calculatedHeight)
  )
  renderer.scale = 3.0
  → renderer.uiImage → pngData()
  → ShareLink(item: imageData)

⚠️ 关键陷阱：
  1. @Query 在 ImageRenderer 中不工作！必须通过参数传入数据
  2. 必须显式设置 .frame(width:height:)，否则图像为零尺寸
  3. 必须设置 .environment(\.colorScheme, .dark) 保持 HSR 主题
  4. 复杂视图 3x 渲染可能耗时 → 需要加载指示器
  5. 需要单独的导出用 View（WeekScheduleExportView），不能复用 WeekScheduleGridView

解决方案：创建 ExportScheduleView，接收 [ScheduleItem] + Semester 作为参数，
不使用 @Query，通过 ViewModel 传入数据。
```

### A5. 剪贴板导入 — 流程

```
用户路径：
  Settings → "数据管理" → "粘贴导入"
  → 读取剪贴板 → AI 解析 → 预览 → 确认保存

数据流：
  UIPasteboard.general.string → rawText
  → AIService.streamChat(prompt + rawText)
  → SSE 流式返回 JSON
  → 解析为 [CourseDTO]
  → ImportPreviewView 显示
  → 用户确认 → toModel() → modelContext.save()

AI Prompt 设计要点：
  - 要求 AI 输出严格 JSON（无 markdown 包裹）
  - 包含字段说明：weekday 1-7, startHour/startMinute, weekType "all"|"odd"|"even"
  - 允许多课程同时解析
  - 如果无法解析某字段，设为 null，UI 中要求用户补充

⚠️ 关键陷阱：
  1. SSE 流式输出可能包含不完整 JSON → 需要缓冲直到 [DONE]
  2. AI 可能返回 markdown 包裹的 JSON → 需要提取 ```json ... ```
  3. 剪贴板可能为空或非文本 → 需要前置校验
  4. 网络不可用时 → 降级到正则解析模式
```

---

## 四、Phase B 流程分析

### B1. 考试日程 — 流程

```
新增模型：
  Exam @Model
    id, name, date, startTime, endTime, location, seatNumber, notes, course?

导航入口：
  Settings → "考试管理" → ExamListView
  或 Tab 课表 → 添加"考试"视图切换

数据流：
  ExamListView → @Query<Exam> → 列表显示
  ExamEditView → ExamViewModel → ModelContext CRUD
  考试倒计时 = exam.date - Date.now

模型关系：
  Exam.course: Course? （可选关联）
  Course 需要新增 exams: [Exam] 关系？
  → 决策：先不加反向关系，避免改 Course model + migration
  → Exam 只存 courseName: String，不建立 SwiftData Relationship
```

### B2. 本地通知 — 流程

```
用户路径：
  Settings → "提醒设置" → 开启/关闭 + 提前时间选择
  → 后台自动调度

数据流（调度）：
  UNUserNotificationCenter.requestAuthorization()
  → 遍历本周的 ScheduleItem
  → 对每个有课日，创建 UNCalendarNotificationTrigger
  → 设置 title: "即将上课", body: "高等数学 · 教学楼A301 · 5分钟后"
  → 每周日 23:00 自动调度下周通知

⚠️ 关键陷阱：
  1. 通知有 64 条上限 → 需要优先级排序
  2. 学期变更时需要重新调度
  3. App 被杀后通知仍然触发（本地通知机制）
  4. 需要在 App 启动时检查并更新调度
```

### B3. 搜索 — 流程

```
用户路径：
  CourseListView → .searchable(text: $viewModel.searchText)
  → 实时过滤

数据流：
  CourseViewModel.searchText → .onChange
  → 过滤 @Query<Course> 结果
  → 按名称/教师/地点模糊匹配

⚠️ 注意：
  - searchText 已声明但未使用，激活它即可
  - 需要添加 .searchable modifier 到 CourseListView
  - EmptyStateView.noSearchResults 已存在，可直接复用
```

### B4. 统计 — 流程

```
用户路径：
  ScheduleView → toolbar "统计"按钮 → StatisticsSheet
  或 Settings → "课程统计"

数据流：
  @Query<ScheduleItem> → 计算统计
  → 每周课时数 = scheduleItems.count
  → 每日分布 = group by weekday
  → 空闲时段 = 计算每个 weekday 的空闲时间块
  → 学期进度 = (当前周 / totalWeeks) * 100%

纯计算逻辑，无持久化。
```

---

## 五、功能依赖关系图

```
         ┌─────────────┐
         │  DTO 层     │ ← 基础层，A1/A2/A3/A5 都依赖
         └──────┬──────┘
                │
    ┌───────────┼───────────┐
    │           │           │
    ▼           ▼           ▼
┌───────┐  ┌───────┐  ┌───────┐
│ A1    │  │ A2    │  │ A5    │
│JSON   │  │JSON   │  │剪贴板 │──→ 依赖 AIService
│导出   │  │导入   │  │导入   │
└───┬───┘  └───┬───┘  └───────┘
    │          │
    │     ┌────┴────┐
    │     ▼         ▼
    │  冲突检测   ImportPreview
    │  (已有)     (新建 View)
    │
    ▼
┌───────┐  ┌───────┐
│ A3    │  │ A4    │
│iCal   │  │截图   │
│导出   │  │分享   │
└───────┘  └───────┘
    │
    ▼
EventKit (新增框架依赖)

═════════════════════════════

Phase B（独立于 Phase A）：

┌───────┐  ┌───────┐  ┌───────┐  ┌───────┐
│ B1    │  │ B2    │  │ B3    │  │ B4    │
│考试   │  │通知   │  │搜索   │  │统计   │
│(新模型)│  │(新框架)│  │(激活) │  │(计算) │
└───────┘  └───────┘  └───────┘  └───────┘

Phase C（依赖 DTO 层 + AIService）：

┌───────────────┐  ┌───────────────┐
│ C1            │  │ C2            │
│自然语言添加   │  │智能分析       │
│(AIService)    │  │(AIService)    │
└───────────────┘  └───────────────┘
```

---

## 六、风险评估

| 风险 | 影响 | 概率 | 缓解措施 |
|------|------|------|---------|
| SwiftData Model 结构变更（加 Exam）需要 migration | 高 | 高 | Schema V2 已存在，新增 V3 + migration stage |
| @Query 在 ImageRenderer 中不工作 | 高 | 确定 | 创建专用 ExportView，参数传数据 |
| AI 解析课表文本不稳定（格式多变） | 中 | 高 | 正则兜底 + 用户手动修正 |
| EventKit 权限被拒绝 | 中 | 中 | 降级为仅 .ics 文件分享 |
| 导入 UUID 冲突 | 高 | 中 | 导入时重新生成所有 UUID |
| ConflictDetector 不支持"全周扫描" | 中 | 确定 | 扩展为遍历 1-16 周逐周检测 |
| 64 条本地通知上限 | 低 | 高 | 优先调度本周+下周，滚动调度 |
| 临时文件未清理 | 低 | 中 | App 进入后台时清理 temp 目录 |

---

## 七、修订后的实施顺序

原始方案（A→B→C 三大批）改为 **5 个小批次**，每批 2-3 个功能：

### Batch 1: DTO 层 + JSON 导出/导入（基础层）
- DTO 结构体（CurriculumBackup, SemesterDTO, CourseDTO, ScheduleItemDTO）
- ExportService（JSON encode + ShareLink）
- ImportService（JSON decode + 预览 + 冲突检测 + 写入）
- Settings "数据管理" 入口

### Batch 2: iCal + 截图（导出增强）
- iCal 生成器（.ics 文件）
- EventKit 日历保存（可选）
- 截图/长图导出（ImageRenderer + ExportView）

### Batch 3: 搜索 + 统计（轻量增强）
- 激活 searchText + .searchable
- 课程统计面板

### Batch 4: 考试 + 通知（新模型 + 系统框架）
- Exam 模型 + Schema V3 migration
- ExamListView + ExamEditView
- NotificationService + Settings 开关

### Batch 5: AI 功能（智能层）
- 剪贴板 AI 解析导入
- 自然语言添加课程
- 智能课表分析

---

## 八、Settings 页面改造计划

```
SettingsPlaceholderView（改造后）
├── Section "AI 服务"
│   └── NavigationLink → AIConfigView
├── Section "学期"
│   └── NavigationLink → SemesterListView
├── Section "课程"
│   └── NavigationLink → CourseListView
├── Section "数据管理"        ← 新增
│   ├── NavigationLink → ExportOptionsView
│   ├── NavigationLink → ImportView
│   └── NavigationLink → ExamListView     ← Batch 4
├── Section "提醒"            ← 新增 (Batch 4)
│   └── Toggle "课前提醒" + 时间选择
└── Section "关于"
    └── Text "版本 1.0.0"
```

---

## 九、关键代码路径分析

### 现有 ConflictDetector 的局限性

当前 `ConflictDetector.findConflicts(candidate:existing:currentWeek:)` 接受一个 `currentWeek: Int` 参数。这意味着：

1. **只检测单周冲突** — 对于导入场景，需要检测所有周的冲突
2. **解决方案**：添加新方法 `findAllWeekConflicts(candidate:existing:totalWeeks:)` 遍历 1-16 周

### Model 层变更（Exam）需要 Migration

```
CurriculumSchemaV1 → V2: 已有（AIConversation + AIChatMessage 加入）
CurriculumSchemaV2 → V3: 新增 Exam 模型
```

MigrationPlan 需要添加 stage。但 Exam 是新增模型（不修改现有模型），所以 migration 可能很简单。

### @Query 过滤模式统一

当前所有 View 都用 `#Predicate<Semester> { $0.isCurrent == true }` 过滤当前学期。
导入时需要支持"非当前学期"的数据，确保 ImportService 不依赖 isCurrent。

---

## 十、总结

### 必须先建的基础

1. **DTO 层** — 所有导入/导出功能的基础
2. **Settings "数据管理"入口** — 所有新功能的 UI 入口

### 最有用户价值的功能（MVP）

1. **JSON 导出** — 备份数据，换设备迁移
2. **JSON 导入** — 恢复数据
3. **搜索** — 激活已有代码，最小投入

### 技术风险最高的功能

1. **ImageRenderer 截图** — @Query 不工作，需要特殊处理
2. **EventKit 日历保存** — 权限处理 + WeekType 展开为单独事件
3. **AI 解析** — 输出格式不稳定，需要兜底机制

### 推荐实施策略

**先做 Batch 1（DTO + JSON 导入导出），它是所有后续功能的基础。**
完成后用户立即获得数据备份/迁移能力，投入产出比最高。
