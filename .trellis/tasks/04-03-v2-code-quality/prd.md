# Code Quality: Accessibility, Dedup, Fixes

## Goal

修复已识别的代码质量问题：Dynamic Type 适配、VoiceOver 标签、Widget/Main 重复代码消除、硬编码修复。

## Requirements

### Accessibility - Dynamic Type
- `AppTheme.Typography` 所有字体方法使用 `.scaled()` 或 `@ScaledProperty`
- 关键文字添加 `minimumScaleFactor(0.7)`
- 确保所有 Text 视图响应 Dynamic Type 设置

### Accessibility - VoiceOver
- AIChatView: 添加 streaming 文本的 accessibility label
- CourseGeneratorView: 添加输入框和结果卡片的 VoiceOver 标签
- CourseSummaryView: 添加课程选择和摘要的 VoiceOver 标签
- StreamingTextView: 添加实时文本更新通知 (accessibility value change)
- ExportOptionsView: 添加导出选项的 VoiceOver 标签
- ImportPreviewView: 添加预览数据的 VoiceOver 标签
- DataManagerView: 添加数据管理选项的 VoiceOver 标签

### 去重 - Widget/Main 共享代码
- 将 `NextClassAttributes` 和 `WidgetNextClassAttributes` 统一到一个共享文件
- 将 `SharedScheduleItem` 和 `WidgetScheduleItem` 统一
- 将 `AppGroupConstants` 和 `AppGroup` 枚举统一
- 提取 `sanitizedFileName(from:)` 到 String extension（在 Utilities/）

### 硬编码修复
- 版本号: 从 `Bundle.main.infoDictionary?["CFBundleShortVersionString"]` 读取
- iCal 时区: 使用 `TimeZone.current.identifier` 替代硬编码 `Asia/Shanghai`
- DateFormatter: 缓存为 static let（ICalExportService 和 ExamListView）
- 移除死代码: 删除 `AIPlaceholderView.swift`

## Acceptance Criteria

- [ ] Dynamic Type 在所有 View 生效（调大文字尺寸后 UI 正常）
- [ ] VoiceOver 可正确导航所有 AI 功能和数据管理功能
- [ ] Widget/Main App 无重复模型定义
- [ ] `sanitizedFileName` 只存在一份（在 String extension 中）
- [ ] 版本号从 Bundle 动态读取
- [ ] iCal 导出使用用户当前时区
- [ ] 无 DateFormatter 在循环中重复创建
- [ ] AIPlaceholderView.swift 已删除
- [ ] Build 通过
- [ ] Lint 通过

## Technical Notes

- 共享代码方案: 在 `Curriculum-aki/Models/Shared/` 中保留一份，Widget target 通过 Xcode group membership 引用
- Dynamic Type: 使用 `Font.scaledFont(for:)` 或自定义 `@ScaledProperty` 包装
- String extension 文件: `Curriculum-aki/Utilities/String+Sanitization.swift`
