# Phase 1: 项目基础 & 数据层

## Goal

搭建 iOS 课表 App 的项目基础架构，包括目录结构、SwiftData 数据模型、基础导航框架，以及 SwiftLint/Logger/Error Types 等基础设施。

## Requirements

### 数据模型（SwiftData @Model）
- **Course**: id, name, instructor, location, colorHex, createdAt, updatedAt, scheduleItems(@Relationship cascade), semester(optional)
- **ScheduleItem**: id, weekday(1-7), startHour, startMinute, endHour, endMinute, weekType("all"/"odd"/"even"), startWeek, endWeek, course(inverse)
- **Semester**: id, name, startDate, endDate, totalWeeks, isCurrent, courses(@Relationship cascade)

### 共享枚举类型
- **WeekType**: all/odd/even (String, Codable, CaseIterable) — 含 displayName
- **Weekday**: monday-sunday (Int 1-7, Codable, CaseIterable, Sendable) — 含 displayName
  - 注意：Swift Calendar 的 weekday 是 1=Sunday，本项目用 1=Monday，需在文档注释中明确

### 基础设施
- **SwiftLint** 配置（.swiftlint.yml，内容来自 frontend/quality-guidelines.md）
- **Logger 扩展**（Logger+Categories.swift：app, ai, data, notification 分类）
- **AppError 错误类型**（database, validation 分支，network 留给 Phase 3）
- **Constants.swift**（App 常量：subsystem ID、default color 等）
- **PreviewData.swift**（in-memory preview 容器 + 样本数据工厂）

### 模型验证
- Course.isValid: name 非空，colorHex 格式 #RRGGBB
- ScheduleItem.isValid: weekday 1-7，时间合理，startWeek ≤ endWeek
- Semester.isValid: startDate < endDate，totalWeeks > 0

### 导航框架
- TabView（课表/AI/设置三个 tab）
- NavigationStack 作为每个 tab 的根
- 占位视图（SchedulePlaceholderView, AIPlaceholderView, SettingsPlaceholderView）

### App 入口
- @main Curriculum_akiApp：ModelContainer 配置 + TabView
- Migration plan 骨架（CurriculumSchemaV1 + CurriculumMigrationPlan）

### 目录结构
```
Curriculum-aki/
├── App/
│   └── Curriculum_akiApp.swift
├── Models/
│   ├── Course.swift
│   ├── ScheduleItem.swift
│   └── Semester.swift
├── ViewModels/          (Phase 2+)
├── Views/
│   ├── Schedule/
│   ├── AI/
│   ├── Settings/
│   └── Shared/
├── Services/            (Phase 3+)
├── Utilities/
│   ├── Extensions/
│   ├── Constants.swift
│   ├── Logger+Categories.swift
│   ├── PreviewData.swift
│   └── ConflictDetector.swift  (骨架，Phase 2 实现)
└── Resources/
    └── Assets.xcassets
```

## Acceptance Criteria

- [ ] 项目按目标目录结构组织
- [ ] Course/ScheduleItem/Semester 三个 @Model 定义正确，含 @Relationship 和 deleteRule
- [ ] Cascade chain: Semester → Course → ScheduleItem 正确配置
- [ ] WeekType 和 Weekday 枚举定义正确（Codable + CaseIterable + Sendable + displayName）
- [ ] ModelContainer 配置正确（含 migration plan），App 可编译运行
- [ ] In-memory preview 容器可用（含样本数据）
- [ ] TabView 导航正常（课表/AI/设置三个 tab，各有占位视图）
- [ ] Logger 扩展就绪（app, ai, data, notification 四个分类）
- [ ] AppError 错误类型定义（database, validation 分支）
- [ ] 模型验证扩展（isValid）就绪
- [ ] Constants.swift 含 subsystem ID 和默认常量
- [ ] .swiftlint.yml 配置文件创建
- [ ] Swift 6 strict concurrency 无警告
- [ ] SwiftLint 通过
- [ ] 每个 View 都有 #Preview

## Definition of Done

* App 在模拟器编译运行无错误
* SwiftLint 检查通过
* 无并发警告
* 目录结构与 spec 一致

## Technical Approach

### Cascade 删除策略（已确认）
- Semester → Course: `.cascade`（删除学期时课程无意义）
- Course → ScheduleItem: `.cascade`（删除课程时上课时段无意义）

### Swift 6 并发注意事项
- 项目设置 `SWIFT_DEFAULT_ACTOR_ISOLATION = MainActor`
- @Model 类默认 @MainActor，SwiftData 操作本身也需要 MainActor
- 服务层（Phase 3+）需用 `nonisolated` 或 struct 避免不必要的 MainActor 隔离
- 所有跨 actor 边界的类型需 Sendable

### Xcode 项目特性
- `PBXFileSystemSynchronizedRootGroup` — 文件系统自动同步，无需编辑 pbxproj
- 直接在文件系统创建文件/文件夹即可

### TabView 设计
- 使用 iOS 18+ 的 `Tab` API（非废弃的 `.tabItem`）
- 三个 tab：课表（calendar icon）、AI（sparkles icon）、设置（gear icon）

## Decision (ADR-lite)

**Context**: 确定 Phase 1 的范围和基础设施
**Decision**:
1. Semester→Course 用 cascade 删除（用户确认）
2. 全量搭建基础设施（SwiftLint/Logger/ErrorTypes/PreviewData/Validation），而非仅 PRD 最小范围
3. Weekday 用 Int 1=Monday（非 Calendar 的 1=Sunday），需明确注释

**Consequences**: Phase 1 产出更完整，后续 Phase 可以直接使用基础设施；但 Phase 1 工作量稍大

## Out of Scope

- ViewModel 实现（Phase 2+）
- Service 实现（Phase 3+）
- AI 功能相关代码
- Widget 扩展
- 测试 Target 创建（Phase 6）

## Technical Notes

* Xcode 26.4 / iOS 26.4 SDK / Swift 5.0 (Swift 6 concurrency)
* Bundle ID: linmeiq.Curriculum-aki
* SwiftData 2.0 @Model macro
* `SWIFT_DEFAULT_ACTOR_ISOLATION = MainActor` — 所有类型默认 MainActor
* `PBXFileSystemSynchronizedRootGroup` — 无需编辑 pbxproj
* 参考 spec 文件：
  - database-guidelines.md: 模型定义、CRUD、ModelContainer、Migration
  - type-safety.md: 枚举定义、Sendable、Protocol 模式
  - error-handling.md: AppError、AIServiceError
  - logging-guidelines.md: Logger 分类
  - quality-guidelines.md: SwiftLint 配置、#Preview 要求
  - directory-structure.md: 目录布局
  - state-management.md: @State/@Observable/@Binding 模式
  - component-guidelines.md: View 分解、导航模式
