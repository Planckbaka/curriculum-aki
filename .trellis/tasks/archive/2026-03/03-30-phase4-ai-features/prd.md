# Phase 4: AI 功能实现

## Goal

基于 Phase 3 的 AI 服务层，实现智能排课助手和课程摘要两大 AI 功能，包含 Prompt 工程和 SSE 流式 UI。

## Dependencies

- Phase 2 完成（课程 UI 和数据模型就绪）
- Phase 3 完成（AI 服务层就绪）

## Requirements

### 智能排课助手
- 自然语言输入（如"周二下午3点有高数，在教一301，王老师"）
- AI 解析为结构化课程数据（Course + ScheduleItem）
- System Prompt 设计：引导 AI 输出 JSON 格式
- JSON 解析后自动填充课程创建表单
- 用户可确认/修改后保存

### System Prompt 设计
- 指导 AI 将自然语言映射到课程字段
- 定义输出 JSON schema：
  ```json
  {
    "name": "string",
    "instructor": "string",
    "location": "string",
    "weekday": 1-7,
    "startHour": 8-21,
    "startMinute": 0|30,
    "endHour": 8-21,
    "endMinute": 0|30,
    "weekType": "all"|"odd"|"even",
    "startWeek": 1,
    "endWeek": 16
  }
  ```
- 提供映射规则：周一=1, 周二=2, ..., 周日=7
- 提供常见表达映射："第一二节"→8:00-9:40, "下午3点"→15:00

### 课程摘要功能
- 为每门课程生成学习笔记摘要
- 上下文：课程名、教师、上课时段
- 考试复习建议生成
- SSE 流式输出（打字机效果）

### SSE 流式 UI
- 流式文本显示（逐字/逐词更新）
- 加载状态指示器（streaming 动画）
- 停止生成按钮
- 错误状态展示
- AI 对话记录持久化

### AI 排课助手 ViewModel
- `CourseGeneratorViewModel`（@MainActor @Observable）
- 管理 inputText, responseText, isStreaming, error 状态
- 解析 AI JSON 响应为 Course 结构
- 协调 AIService + ModelContext

## Acceptance Criteria

- [ ] 自然语言输入可被 AI 正确解析为课程 JSON
- [ ] JSON 解析结果正确映射到 Course + ScheduleItem
- [ ] 用户可在确认前修改 AI 生成的课程信息
- [ ] 课程摘要功能正常工作
- [ ] SSE 流式 UI 正确显示打字机效果
- [ ] 停止生成按钮可中断流式响应
- [ ] AI 对话记录可持久化存储
- [ ] 错误状态有友好的中文提示
- [ ] ViewModel 不 import SwiftUI
- [ ] SwiftLint 通过

## Technical Notes

- 参考 .trellis/spec/frontend/hook-guidelines.md 的 streaming pattern
- AI 对话存储为 AIConversation @Model
- Prompt engineering 是核心——需要充分测试各种自然语言输入
- JSON 解析需要容错处理（AI 可能输出非标准 JSON）
- Task.checkCancellation() 在流式循环中检查取消
- @MainActor ViewModel 协调 UI 更新和 AI 响应
