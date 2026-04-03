# Attendance Tracking

## Goal

添加课程考勤追踪功能，支持自报告式签到、出勤统计和考勤提醒。

## Requirements

### Attendance Model
- 新增 `Attendance` SwiftData 模型
- 字段: `id: UUID`, `date: Date`, `status: AttendanceStatus`, `scheduleItem: ScheduleItem?`, `course: Course?`
- `AttendanceStatus` enum: `present`, `absent`, `late`, `excused`
- Schema V3→V4 迁移（新增 Attendance 表）

### 签到 UI
- 课表视图中在课程块上显示考勤状态标记（小图标）
- 课程详情页添加"记录考勤"按钮
- 考勤记录界面: 选择日期 + 状态（present/absent/late/excused）
- 考勤历史列表: 按课程分组，可按日期筛选

### 通知提醒
- 课后 15 分钟推送本地通知: "你上了 XXX 课吗？"
- 通知 action 按钮: "已到" / "缺课" / "迟到"
- 用户可在设置中开关考勤提醒

### 考勤统计
- 每门课出勤率 (百分比 + 缺课次数)
- 学期总出勤率
- 在统计面板中显示考勤摘要

## Acceptance Criteria

- [ ] Attendance 模型正确创建并迁移 (V3→V4)
- [ ] 可为任意课程+日期添加考勤记录
- [ ] 课表视图显示考勤状态图标
- [ ] 课后通知正确触发
- [ ] 通知 action 可快速签到
- [ ] 考勤历史列表可按课程/日期筛选
- [ ] 出勤率统计正确计算
- [ ] ViewModel 不 import SwiftUI
- [ ] @MainActor on ViewModel
- [ ] Build + Lint 通过

## Technical Notes

- Attendance 迁移: 新增表，空 stages（轻量级迁移）
- 通知使用 `UNNotificationAction` + `UNNotificationCategory`
- 考勤状态图标: present=✓(绿), absent=✗(红), late=⏰(黄), excused=📝(蓝)
- 复用现有 `NotificationService` 添加考勤通知类别
