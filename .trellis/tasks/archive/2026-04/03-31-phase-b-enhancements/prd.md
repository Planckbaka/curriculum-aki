# Phase B: 课表功能增强

## Goal

围绕课表核心场景增强：考试管理、本地通知、课程搜索、课程统计。

## Parent

`03-31-curriculum-import-export`

## Requirements

### B1. 考试日程管理

* `Exam` @Model：name、date、startTime、endTime、location、seatNumber、notes、关联 Course?
* ExamViewModel：CRUD、倒计时计算
* ExamListView：按日期排序、倒计时显示
* ExamEditView：添加/编辑表单
* Settings 或独立 Tab 入口（待定）

### B2. 本地通知

* `NotificationService`：课前 N 分钟提醒
* 可配置提醒时间（5/10/15/30 分钟）
* 仅在有课日发送
* 每周自动重排（周一调度本周通知）
* Settings 通知开关
* 需请求通知权限

### B3. 课程搜索

* 激活 CourseViewModel.searchText
* 按课程名/教师/地点过滤
* 搜索栏 UI（searchable modifier）
* 复用 EmptyStateView.noSearchResults

### B4. 课程统计

* 本周课时数 / 本周课程数
* 空闲时段分析（哪几个时段没课）
* 学期进度（已过周数 / 总周数）
* 统计面板 UI（HSR 卡片风格）

## Acceptance Criteria

- [ ] Exam 模型 + CRUD 完整
- [ ] 考试列表 + 倒计时显示
- [ ] 通知调度：每周自动重排 + 课前提醒
- [ ] Settings 通知开关
- [ ] 搜索栏：可按课程名/教师/地点搜索
- [ ] 统计面板：课时数 + 空闲分析 + 学期进度

## Definition of Done

* 功能在真机可用
* HSR 主题一致
* SwiftData 数据完整
* Lint / typecheck 通过

## Technical Approach

### Exam 模型

```swift
@Model
final class Exam {
    var id: UUID
    var name: String
    var examDate: Date
    var startTime: DateComponents  // hour + minute
    var endTime: DateComponents
    var location: String
    var seatNumber: String
    var notes: String
    var course: Course?
}
```

### NotificationService

```swift
actor NotificationService {
    func requestPermission() async -> Bool
    func scheduleWeeklyReminders(semester: Semester, courses: [Course]) async
    func cancelAll()
}
```

### 文件结构

```
Models/
  └── Exam.swift
Services/
  └── NotificationService.swift
ViewModels/
  ├── ExamViewModel.swift
  └── StatisticsViewModel.swift
Views/
  ├── Exam/ExamListView.swift
  ├── Exam/ExamEditView.swift
  └── Shared/StatisticsCardView.swift
```

## Out of Scope

* 考试提醒推送通知（仅本地通知）
* 考试倒计时 Widget
