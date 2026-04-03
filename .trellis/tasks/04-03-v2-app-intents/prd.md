# App Intents + Spotlight + Shortcuts

## Goal

为 iOS Curriculum App 添加 App Intents 框架集成，实现 Siri 语音查课、Spotlight 搜索课程、Shortcuts 自动化。

## Requirements

### App Shortcuts (Siri)
- "我下节课是什么" → 返回下一节课信息（课程名、教室、时间）
- "今天有什么课" → 返回今日课程列表
- "这周有几门课" → 返回本周课程统计
- 定义 `CourseEntity` (AppEntity) 用于 Siri 返回结构化数据

### Spotlight Indexing
- 使用 `CSSearchableItem` 索引所有 Course 记录
- 搜索结果显示课程名、教师、教室
- 点击搜索结果通过 Deep Link 打开 App

### Shortcuts Integration
- 预定义 Intent actions:
  - `GetTodaySchedule`: 获取今日课程列表
  - `GetNextClass`: 获取下一节课信息
  - `GetWeekSchedule`: 获取本周课程
- 用户可在 Shortcuts app 中组合自定义自动化
- 支持 AppEntity based queries

### Control Center Widget (iOS 18+)
- `NextClassControl`: 显示下一节课倒计时的 Control Center 控件
- 使用 `ControlWidget` protocol
- 点击打开 App 课表页面

## Acceptance Criteria

- [ ] Siri 可查询今日/下节/本周课程
- [ ] Spotlight 搜索课程名可找到对应课程
- [ ] Shortcuts app 中可使用课程相关 action
- [ ] App Shortcuts 提供至少 3 个语音短语
- [ ] CourseEntity 正确定义并可供 Shortcuts 使用
- [ ] Control Center 显示下一节课倒计时
- [ ] ViewModel 不 import SwiftUI
- [ ] Build + Lint 通过

## Technical Notes

- 框架: `AppIntents` (iOS 16+), `CoreSpotlight` (iOS 16+), `ControlCenter` (iOS 18+)
- AppEntity 需要 `static var typeDisplayRepresentation` 和 `static var defaultQuery`
- App Shortcuts 使用 `AppShortcut` + `AppShortcutsProvider`
- Spotlight 用 `CSSearchableIndex.default().index()` 在数据变更时更新
- Deep Link 已有: `curriculumaki://schedule`, `curriculumaki://ai`
- 新增 Entity 后需更新 `handleDeepLink` 处理 Spotlight 点击
- 参考 Apple 文档: App Intents framework
- 数据来源: 已有 `ScheduleDataService` + SwiftData `Course`/`ScheduleItem` 模型
