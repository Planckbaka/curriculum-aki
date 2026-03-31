# Phase 4.5: Live Activity + Widget

## Goal

实现 Live Activity（灵动岛/锁屏下一节课倒计时）和 Widget（今日课程速览），创造竞品没有的差异化体验。

## Requirements

### Live Activity (Dynamic Island)
- 锁屏/灵动岛显示下一节课信息：课程名、教室、倒计时
- 更新时机：课前 30 分钟启动，上课后显示进度
- 紧凑态：课程名 + 倒计时
- 展开态：课程名 + 教室 + 教师 + 剩余时间进度条
- 使用 ActivityKit framework

### Widget (WidgetKit)
- 小号 Widget (2x2)：今日课程列表 (3-4节)
- 中号 Widget (4x2)：今日课程 + 时间轴
- 使用 AppTheme 暗色主题
- ChamferedCornerShape 小切角课程块
- 点击课程跳转到对应页面

### 数据共享
- App Group 共享 SwiftData 数据库
- Timeline Provider 读取今日课程数据

## Acceptance Criteria

- [ ] Live Activity 在锁屏正确显示下一节课倒计时
- [ ] Dynamic Island 紧凑/展开态正确切换
- [ ] Widget 显示今日课程，支持深色主题
- [ ] App Group 数据共享正常
- [ ] 点击 Widget/Live Activity 跳转到课表页

## Technical Notes

- 需要 ActivityKit (iOS 16.1+) 和 WidgetKit
- 需要新建 Widget Extension target
- App Group identifier 配置
- 参考: WidgetKit 交互式 Widget (iOS 17+)
