# Phase C: AI 功能实现

## Goal

利用已有 AI 服务层（AIServiceProtocol + ZhipuAIService + SSE），实现 AI Tab 内容：自然语言添加课程 + 智能课表分析。

## Parent

`03-31-curriculum-import-export`

## Requirements

### C1. 自然语言添加课程

* AI Tab 替换空占位符
* 输入框：用户输入 "帮我添加高数，周一和周三 1-2 节，A301，张教授"
* AI 解析为结构化课程数据（Course + ScheduleItem）
* 预览确认后保存到 SwiftData
* SSE 流式输出解析过程
* 错误处理：AI 无法解析时提示用户手动输入

### C2. 智能课表分析

* 分析当前课表结构
* 建议：空闲时段推荐自习、课程密度分析
* 冲突预警（未来冲突检测）
* 一键优化建议

## Acceptance Criteria

- [ ] AI Tab 有完整功能 UI（非空占位符）
- [ ] 自然语言输入 → AI 解析 → 结构化预览 → 保存
- [ ] SSE 流式输出正常显示
- [ ] 解析失败有优雅降级提示
- [ ] 课表分析：生成有意义的建议

## Definition of Done

* 功能在真机可用
* HSR 主题一致
* AI 服务复用已有 AIServiceProtocol
* SSE 流式正常
* Lint / typecheck 通过

## Technical Approach

### AI 解析流程

```
用户输入 → AIService.streamChat(prompt)
  → SSE 流式返回
  → 解析 JSON 响应（课程结构化数据）
  → 预览 View
  → 用户确认 → 保存到 SwiftData
```

### Prompt 设计

```
你是课表助手。用户会描述课程信息，请解析为 JSON：
{
  "courses": [{
    "name": "string",
    "instructor": "string",
    "location": "string",
    "color": "#hex",
    "schedules": [{
      "weekday": 1-7,
      "startHour": 0-23,
      "startMinute": 0-59,
      "endHour": 0-23,
      "endMinute": 0-59,
      "weekType": "all|odd|even",
      "startWeek": 1-16,
      "endWeek": 1-16
    }]
  }]
}
```

### 文件结构

```
ViewModels/
  ├── AIChatViewModel.swift
  └── CourseGeneratorViewModel.swift
Views/AI/
  ├── AIChatView.swift          // 替换 AIPlaceholderView
  ├── AICoursePreviewView.swift // AI 生成课程预览
  └── AIAnalysisView.swift      // 课表分析
```

## Out of Scope

* AI 训练/微调
* 多轮对话历史持久化
* AI 生成长图/海报
