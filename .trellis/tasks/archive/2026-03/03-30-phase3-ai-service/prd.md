# Phase 3: AI 服务层

## Goal

实现智谱 AI API 集成的底层服务层，包括 HTTP 客户端、SSE 流式解析、Keychain 安全存储和 API 配置 UI。

## Dependencies

- Phase 1 完成（项目结构和导航框架就绪）

## Requirements

### AIService 协议与实现
- 定义 `AIServiceProtocol`（Sendable）：sendChat + streamChat
- 实现 `AIService` struct：URLSession + async/await
- 智谱 AI API 格式：POST {baseURL}/chat/completions
- 认证：Authorization: Bearer {api_key}
- 请求体：OpenAI 兼容格式（model, messages, stream）
- 默认 Base URL: https://open.bigmodel.cn/api/paas/v4

### SSE 流式解析器
- `SSEParser` struct：解析 `data: {...}` 格式的 SSE 事件
- 处理 `data: [DONE]` 终止信号
- 提取 `choices[0].delta.content` 增量内容
- URLSession.shared.bytes(for:) 逐行读取

### Keychain 安全存储
- `KeychainService` class：存储/读取/删除 API key 和 base_url
- 使用 Security.framework kSecClassGenericPassword
- 线程安全（Sendable 兼容）

### API 配置 UI
- Settings 视图中的 AI 配置区域
- base_url 输入框（默认值预填）
- API Key 安全输入框（SecureField）
- 模型选择（Picker：glm-4, glm-4-flash, glm-4-plus, glm-5, glm-5.1）
- 连接测试按钮

### 错误处理与重试
- `AIServiceError` enum：invalidURL, networkError, unauthorized, rateLimited
- 指数退避重试（429/500/529 状态码）
- 最大重试次数：3 次
- 基础延迟：1 秒

## Acceptance Criteria

- [ ] AIServiceProtocol 定义正确（Sendable）
- [ ] AIService 可发送非流式请求并返回完整响应
- [ ] SSE 流式解析正确提取增量内容
- [ ] KeychainService 可安全存储和读取 API key
- [ ] API 配置 UI 可正常保存设置到 Keychain
- [ ] 模型选择 Picker 显示所有可用模型
- [ ] 连接测试按钮可验证 API 可用性
- [ ] 错误处理覆盖网络错误/认证失败/限流
- [ ] 重试逻辑正确实现指数退避
- [ ] Swift 6 strict concurrency 无警告
- [ ] SwiftLint 通过

## Technical Notes

- 参考 .trellis/spec/backend/error-handling.md
- 参考 .trellis/spec/frontend/hook-guidelines.md 的 SSE streaming pattern
- ChatMessage struct 需遵循 Sendable + Codable + Identifiable
- SSEParser 不依赖 SwiftUI，纯 Foundation
- Keychain 操作需要 @MainActor 或 actor 隔离
- 网络请求在 cooperative thread pool 执行（非 @MainActor）
- 超时配置：request timeout 30s, resource timeout 120s（SSE）
