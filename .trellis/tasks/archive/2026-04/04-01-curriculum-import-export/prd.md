# Curriculum XLS Import/Export

## Goal

为 iOS Curriculum App 添加 XLS/XLSX 格式的课程表导入和导出功能，支持解析华东理工大学教务系统导出的课程表 XLS 文件，以及将应用内数据导出为 XLSX 文件。

## What I already know

* 现有 JSON 导入/导出功能完整（ExportService/ImportService 协议）
* DTO 模型体系完善（SemesterDTO, CourseDTO, ScheduleItemDTO, CurriculumBackup）
* ImportViewModel 已有冲突检测和多种导入策略
* XLS 样本文件为 CDFV2 Microsoft Excel 格式（二进制 .xls）
* XLS 文件为大学课程表网格布局（行=节次，列=星期）

## XLS 文件格式解析

### 文件结构
- Row 0: 标题 "华东理工大学 张伟煌 学生个人课表"
- Row 1: 学期信息 "学年学期：2025-2026-2 班级：生工241 ..."
- Row 2: 表头 [空, 星期一, 星期二, ..., 星期日]
- Row 3-10: 课程数据（01~02节 ~ 11~12节，含午休和下午休分隔行）
- Row 11: 备注

### 单元格格式（每个课程块）
```
课程名
教师(职称)
周次[周]  (如 "1-16[周]" 或 "9-16[周]")
教室       (如 "C103")
```

### 时间节次映射
| 节次 | 时间范围 |
|------|----------|
| 01~02 | 08:00-09:40 |
| 03~04 | 10:00-11:40 |
| 05~06 | 13:00-14:40 |
| 07~08 | 15:00-16:40 |
| 09~10 | 18:00-19:40 |
| 11~12 | 19:50-21:30 |

### 特殊情况
- 同一单元格可能有多门课（不同周次，如 "1-8[周]" 和 "9-16[周]"）
- 某些课程没有教室信息（如体育课）
- 单周课程标记为奇数周，双周课程标记为偶数周

## Requirements

### XLS 导入
- 支持 .xls 和 .xlsx 格式文件
- 解析网格布局的课程表文件
- 自动提取学期信息（从 Row 1）
- 智能解析单元格中的多门课程（按周次拆分）
- 自动映射时间节次到具体时间
- 处理缺失字段（无教室、无教师等）
- 复用现有冲突检测机制

### XLS 导出
- 导出为标准 .xlsx 格式
- 生成与教务系统类似的网格布局
- 包含学期信息和课程统计
- 支持分享（ShareSheet）

### UI 集成
- DataManagerView 添加 XLS 导入入口
- ExportOptionsView 添加 XLS 导出选项
- 复用现有 ImportPreviewView 预览流程

## Acceptance Criteria

- [ ] 能成功解析样本 XLS 文件，提取所有课程和排课信息
- [ ] 同一单元格的多门课程被正确拆分为独立课程
- [ ] 时间节次正确映射到小时/分钟
- [ ] 周次信息正确解析（包括单周/双周）
- [ ] 导出的 XLSX 可被 Excel/Numbers 正确打开
- [ ] 冲突检测正常工作
- [ ] 错误情况有友好的中文提示
- [ ] Lint 和类型检查通过

## Definition of Done

- 单元测试覆盖 XLS 解析逻辑
- Lint / typecheck 通过
- 无硬编码值（时间映射等使用配置）

## Technical Approach

### 新增文件
1. `Services/XLSParserService.swift` — XLS 文件解析服务
2. `Services/XLSExportService.swift` — XLS 导出服务
3. `Models/XLSTimeSlot.swift` — 节次时间映射配置

### 修改文件
1. `Services/CurriculumImportService.swift` — 扩展支持 XLS
2. `ViewModels/ImportViewModel.swift` — 添加 XLS 导入方法
3. `ViewModels/ExportViewModel.swift` — 添加 XLS 导出方法
4. `Views/Settings/DataManagerView.swift` — 添加 XLS 入口
5. `Views/Export/ExportOptionsView.swift` — 添加 XLS 导出按钮

### iOS 端 XLS 解析方案
- .xls 格式：在 iOS 上无法直接用系统框架解析（二进制 OLE2 格式）
- 方案：使用纯 Swift 的 CSV 中间格式，或引导用户先转换为 .xlsx
- **最终方案**：在 iOS 端使用 `CoreXLS` 或手动解析，考虑到复杂性，建议：
  1. 优先支持 .xlsx（ZIP + XML，可用 Foundation 解析）
  2. .xls 提示用户用 Numbers/Excel 转换后导入
  3. 或使用第三方库（如 CoreXLS）

**Decision**: 先在 Mac 端用 Python 将 .xls 转换为 .xlsx 作为预处理，iOS 端实现 .xlsx 解析。这样最稳定且避免引入重依赖。

## Out of Scope

- 不支持 .csv 格式
- 不支持其他学校的课表格式（仅适配华东理工格式）
- 不做课表智能识别（固定格式解析）

## Technical Notes

- 样本文件：`Personal Course Schedule.xls`（项目根目录）
- 现有协议：ExportService, ImportService
- 节次时间映射需可配置
- XLS 解析在 iOS 上有限制，需考虑替代方案
