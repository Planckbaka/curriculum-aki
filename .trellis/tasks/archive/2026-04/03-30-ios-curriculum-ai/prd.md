# iOS 课表 App + AI 服务集成

## Goal

构建一个全功能 iOS 原生课表管理应用，集成 AI 能力（使用智谱 AI 原生 API），允许用户自定义 base_url 和 API key，提供智能课表管理体验。

## Requirements (Final)

### 核心功能（课表管理）
- 创建/编辑/删除课程
- 周/日视图展示课表
- 学期/周次管理
- 课程颜色分类
- 课表冲突检测（实时）
- 单双周课程支持

### AI 功能
- **智能排课助手**：自然语言输入课程（如"周二下午3点有高数"），AI 自动解析为课表条目
- **课程摘要/总结**：为每门课程生成学习笔记摘要、考试复习建议
- 用户可自定义 base_url 和 API key
- 使用智谱 AI 原生 API（OpenAI 兼容格式）
- SSE 流式响应支持
- 模型选择（可选不同 AI 模型）

### 增强功能
- 课前通知提醒（本地通知）
- 今日课表 Widget（WidgetKit）
- 课表导入导出（iCal 格式 / 图片分享）

### 设置
- AI 服务配置（base_url、API key、模型选择）
- 通知偏好设置
- 学期/周次配置

## Acceptance Criteria

- [ ] App 能正常展示周视图课表（含单双周切换）
- [ ] 能增删改查课程
- [ ] 实时课表冲突检测
- [ ] AI 配置（base_url + API key）可正常保存到 Keychain
- [ ] 自然语言输入能正确解析为课表条目
- [ ] 课程摘要功能正常工作（SSE 流式输出）
- [ ] 课前通知正常触发
- [ ] Widget 展示今日课表
- [ ] 课表可导入导出
- [ ] 通过 SwiftLint 检查
- [ ] 无内存泄漏

## Definition of Done

* 单元测试覆盖核心逻辑（数据模型、冲突检测、API 解析）
* SwiftLint 通过
* 在真机和模拟器上验证
* 无明显内存泄漏
* 代码遵循 Swift 社区惯例

## Technical Approach

### 架构：MVVM + @Observable + SwiftData
- **View (SwiftUI)** → 观察 → **ViewModel (@Observable)** → 协调 → **Service/Repository** → **SwiftData / API**
- @Observable（iOS 26+）提供细粒度 UI 更新
- SwiftData @Model 定义数据模型，@Query 自动绑定 SwiftUI
- Protocol-based DI via @Environment

### 网络层：URLSession + async/await
- 直接 HTTP 调用智谱 AI API（OpenAI 兼容格式）
- SSE 流式：URLSession.shared.bytes(for:) + 逐行解析
- 指数退避重试（429/500/529）
- API Key 存储于 Keychain

### 数据模型
- Course（课程）: name, instructor, location, color, scheduleItems
- ScheduleItem（上课时段）: weekday, startTime, endTime, weekType(单/双/全)
- Semester（学期）: name, startDate, endDate, weekCount
- AIConfig（AI 配置）: baseURL, apiKey, model (stored in Keychain)
- ChatMessage（AI 对话记录）: role, content, timestamp

### 项目结构
```
Curriculum-aki/
├── App/                     # @main 入口
├── Models/                  # SwiftData @Model
├── ViewModels/              # @Observable classes
├── Views/
│   ├── Schedule/            # 周视图、日视图
│   ├── Course/              # 课程 CRUD
│   ├── AI/                  # AI 排课助手、课程摘要
│   ├── Settings/            # AI 配置、通知设置
│   └── Shared/              # 可复用组件
├── Services/
│   ├── AIService.swift             # API 客户端（Protocol + 实现）
│   ├── SSEParser.swift          # SSE 解析
│   └── NotificationService.swift
├── Utilities/               # Extensions, Constants, KeychainService
├── Widget/                  # WidgetKit extension
└── Resources/               # Assets, Localizable
```

## Decision (ADR-lite)

**Context**: 选择 iOS 原生架构和 AI 集成方案
**Decision**:
1. MVVM + @Observable + SwiftData（而非 TCA 或 Clean Architecture）——社区主流，学习曲线适中
2. URLSession 直接调用（而非第三方 SDK）——无官方 Swift SDK，自定义 base_url 更灵活
3. SwiftData 2.0（而非 CoreData）——iOS 26+ 目标允许使用现代 API
4. 纯本地存储（无 iCloud 同步）——简化 MVP
5. 全功能一次性交付——用户要求

**Consequences**: 项目较大但结构清晰，需要良好的分阶段实施计划

## Out of Scope

* Android 版本
* 后端服务器
* 社交/分享功能（课表图片分享除外）
* 多语言支持（仅中文）
* iCloud 同步
* 用户账号系统

## Implementation Plan

### Phase 1: 项目基础 & 数据层
- 重构项目目录结构
- 定义 SwiftData 数据模型（Course, ScheduleItem, Semester）
- 配置 ModelContainer
- 基础导航框架（TabView + NavigationStack）

### Phase 2: 核心课表 UI
- 周视图课表网格（自定义 LazyVGrid）
- 日视图
- 课程 CRUD（添加/编辑/删除 sheet）
- 课程颜色分类
- 学期管理
- 单双周切换
- 实时冲突检测

### Phase 3: AI 服务层
- ZhipuAIService（URLSession + async/await）
- SSE 流式解析器
- Keychain 存储 API 配置
- API 配置 UI（base_url, api_key, model）
- 错误处理 & 重试逻辑

### Phase 4: AI 功能实现
- 智能排课助手（自然语言 → 课程结构化数据）
- Prompt 设计（System prompt 引导 AI 输出 JSON）
- 课程摘要功能（每门课生成学习笔记）
- SSE 流式 UI（打字机效果）

### Phase 5: 增强功能
- 本地通知服务（课前提醒）
- WidgetKit 今日课表小组件
- 课表导出（iCal / 图片）

### Phase 6: 质量保证
- 单元测试（数据模型、冲突检测、API 解析）
- SwiftLint 配置
- 性能优化
- 内存泄漏检查
- 真机测试

## Technical Notes

* Xcode 项目已创建：Curriculum-aki.xcodeproj
* Bundle ID: linmeiq.Curriculum-aki
* Swift 6 strict concurrency（默认启用）
* iOS 26+ 部署目标（支持 SwiftData 2.0、@Observable、@Bindable）
* 智谱 AI API: POST {baseURL}/chat/completions (OpenAI 兼容格式)
* 默认 Base URL: https://open.bigmodel.cn/api/paas/v4
* 认证: Authorization: Bearer {api_key}
* 可用模型: glm-4, glm-4-flash, glm-4-plus, glm-5, glm-5.1 等
* API Key 格式: {id}.{secret}
