# Phase 5: 增强功能

## Goal

实现课前通知提醒、今日课表 Widget 和课表导入导出功能。

## Dependencies

- Phase 2 完成（课表数据就绪）
- Phase 3 完成（KeychainService 可用于 Widget 共享配置）

## Requirements

### 本地通知服务
- `NotificationService` class：使用 UserNotifications framework
- 课前 15 分钟提醒（可配置）
- 权限请求 UI
- 通知内容：课程名、教室、教师
- 通知管理：批量注册/取消
- **注意：iOS 本地通知限制 64 条，需优先调度近期通知**

### WidgetKit 今日课表
- Widget Extension target
- 显示今日课程列表（时间、课程名、教室）
- Small/Medium/Large 三种尺寸
- 共享 SwiftData store（需配置 App Groups）
- TimelineProvider：按课程时间刷新
- Deep link：点击课程跳转到 App 对应页面

### 课表导出
- iCal 格式导出（.ics 文件）
- 每门课程生成 VEVENT（含 RRULE 单双周规则）
- ShareSheet 分享
- **可选**：课表截图分享（RenderKit 渲染课表视图为图片）

## Acceptance Criteria

- [ ] 课前 15 分钟本地通知正常触发
- [ ] 通知内容包含课程名和教室信息
- [ ] 通知权限请求正常弹出
- [ ] Widget 正确显示今日课程列表
- [ ] Widget 支持至少 Medium 尺寸
- [ ] Widget 数据与 App 数据同步（App Groups）
- [ ] iCal 导出文件可被系统日历识别
- [ ] 单双周课程在 iCal 中正确表示（RRULE）
- [ ] ShareSheet 分享功能正常
- [ ] SwiftLint 通过

## Technical Notes

- Widget 需要配置 App Group（共享 ModelContainer）
- App Group ID 格式：group.linmeiq.Curriculum-aki
- Widget 的 ModelContainer 需使用 App Group 的 shared URL
- 本地通知有 64 条上限，需优先调度最近一周的通知
- iCal RRULE 示例：
  - 每周：`RRULE:FREQ=WEEKLY;COUNT=16`
  - 单周：`RRULE:FREQ=WEEKLY;INTERVAL=2;COUNT=8`
  - 双周：`RRULE:FREQ=WEEKLY;INTERVAL=2;COUNT=8;WKST=MO`
- 参考 .trellis/spec/backend/ 目录下的服务模式
