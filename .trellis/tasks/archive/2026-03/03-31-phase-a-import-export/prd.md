# Phase A: 数据导入/导出

## Goal

建立完整的数据导入/导出体系：DTO 层、JSON 备份/恢复、iCal 导出、截图分享、剪贴板导入。

## Parent

`03-31-curriculum-import-export`

## Requirements

### A1. DTO 层 + JSON 导出

* 定义 `CurriculumBackup`（version、exportedAt）、`SemesterDTO`、`CourseDTO`、`ScheduleItemDTO`
* 全部 Codable，与 SwiftData @Model 解耦
* `ExportService` protocol + `CurriculumExportService` 实现
* JSON 导出生成完整学期数据（semester + courses + scheduleItems）
* 通过 `ShareLink` 分享 .json 文件

### A2. JSON 导入 + 冲突处理

* `ImportService` protocol + `CurriculumImportService` 实现
* 解析 JSON → DTO → SwiftData Model
* 导入前预览：显示课程数量、冲突检测（复用 ConflictDetector）
* 冲突策略：跳过 / 覆盖 / 保留两者
* UI：ImportPreviewView + ConflictResolveView

### A3. iCal 导出 (.ics)

* 按 RFC 5545 生成 .ics 文件
* RRULE 映射：all/odd/even + startWeek/endWeek
* DTSTART 基于 semester.startDate + weekday 偏移计算
* 时区 Asia/Shanghai
* ShareLink 分享 + 可选保存到系统日历（EventKit）

### A4. 截图/长图分享

* `ImageRenderer` 渲染周课表 View
* HSR 暗色主题风格
* 包含学期名 + 周数水印
* 输出 1080px 宽高清 PNG
* ShareLink 分享

### A5. 剪贴板导入

* 解析剪贴板文本："高等数学 周一 1-2节 A301 张教授"
* 正则提取课程名、星期、节次、地点、教师
* AI 辅助模式：调用 AIService 解析自然语言课表文本
* 结果预览 → 确认保存

## Acceptance Criteria

- [ ] DTO 层：CurriculumBackup 可正确 encode/decode
- [ ] JSON 导出：生成完整学期数据文件，可在其他设备导入
- [ ] JSON 导入：解析 + 预览 + 冲突检测 + 写入，数据完整
- [ ] iCal 导出：.ics 文件可被 Apple Calendar 正确解析
- [ ] 截图分享：周课表渲染为 PNG，可分享
- [ ] 剪贴板导入：基础正则 + AI 模式均可解析课表文本
- [ ] Settings 页新增"数据管理"入口

## Definition of Done

* 所有功能在真机可用
* HSR 主题一致（ChamferedCornerShape、AppTheme）
* SwiftData 数据完整性不受影响
* ConflictDetector 复用
* Lint / typecheck 通过

## Technical Approach

### Service 层架构

```
protocol ExportService: Sendable
  → exportToJSON(semester:) -> URL
  → exportToICal(semester:) -> URL
  → renderScheduleImage(weekSchedule:) -> UIImage

protocol ImportService: Sendable
  → importFromJSON(url:) -> CurriculumBackup
  → parseClipboard(text:) -> [DraftCourse]
  → detectConflicts(drafts:existing:) -> [Conflict]
```

### 文件结构

```
Services/
  ├── ExportService.swift
  └── ImportService.swift
Models/DTO/
  ├── CurriculumBackup.swift
  ├── SemesterDTO.swift
  ├── CourseDTO.swift
  └── ScheduleItemDTO.swift
ViewModels/
  ├── ImportViewModel.swift
  └── ExportViewModel.swift
Views/
  ├── Settings/DataManagerView.swift
  ├── Import/ImportPreviewView.swift
  ├── Import/ConflictResolveView.swift
  └── Export/ExportOptionsView.swift
```

## Out of Scope

* 教务系统爬虫
* 二维码分享
* iCloud 同步
