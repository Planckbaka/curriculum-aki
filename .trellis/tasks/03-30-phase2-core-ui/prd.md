# Phase 2: 核心课表 UI

## Goal

实现完整的课表管理 UI，包括周视图、日视图、课程 CRUD、学期管理、单双周切换和实时冲突检测。

## Dependencies

- Phase 1 完成（数据模型和导航框架就绪）

## Requirements

### 周视图课表
- 使用 LazyVGrid 构建 7 列（周一-周日）× 时段行网格
- 课程卡片显示：课程名、教室、教师、颜色
- 支持手势：点击查看详情、长按进入编辑
- 当前时间指示线

### 日视图
- 单日课程时间线展示
- 滑动切换日期

### 课程 CRUD
- 添加课程 Sheet：课程名、教师、教室、颜色选择、上课时段设置
- 编辑课程：修改已有课程信息
- 删除课程：滑动删除 + 确认对话框
- 时段管理：一门课可添加多个上课时段

### 课程颜色分类
- 预设颜色选择器（8-10 种常用颜色）
- 颜色以 hex string 存储

### 学期管理
- 创建/切换学期
- 设置学期起止日期和总周数
- 当前学期标识

### 单双周切换
- 周次选择器（1-N 周）
- 根据当前周次过滤显示单/双周课程
- WeekType 过滤逻辑

### 实时冲突检测
- 添加/编辑时段时检测时间冲突
- 冲突提示 UI（高亮冲突时段）
- ConflictDetector 工具类

## Acceptance Criteria

- [ ] 周视图正确展示课程（7 列网格 + 时段行）
- [ ] 日视图正确展示单日课程
- [ ] 课程 CRUD 完整可用（添加/编辑/删除）
- [ ] 颜色选择器正常工作
- [ ] 学期创建/切换功能正常
- [ ] 单双周课程按周次正确过滤显示
- [ ] 时间冲突检测实时工作（添加时检测）
- [ ] ViewModel 使用 @Observable，不含 SwiftUI import
- [ ] View body < 40 行
- [ ] SwiftLint 通过

## Technical Notes

- 参考 .trellis/spec/frontend/component-guidelines.md 的 View 分解规则
- 参考 .trellis/spec/frontend/hook-guidelines.md 的 ViewModel 模式
- 参考 .trellis/spec/backend/database-guidelines.md 的 ConflictDetector 实现
- ViewModel 使用 @MainActor + @Observable
- SwiftData @Query 驱动 UI 更新
- #Predicate 用于服务端过滤
- SwiftUI .sheet 用于 CRUD 表单
