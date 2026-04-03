# Phase 6: 质量保证

## Goal

编写单元测试、配置 SwiftLint、进行性能优化和内存泄漏检查，确保代码质量。

## Dependencies

- Phase 1-5 全部完成

## Requirements

### 单元测试
- 使用 Swift Testing 框架（@Test, #expect）
- **数据模型测试**：
  - Course 创建/验证
  - ScheduleItem 时间计算
  - Semester 周次计算
- **冲突检测测试**：
  - 同一时段冲突
  - 跨周次不冲突
  - 单双周不冲突
  - 部分重叠冲突
- **AI API 解析测试**：
  - SSEParser 单元测试
  - JSON 响应解析测试
  - 错误映射测试
- **Mock 服务**：
  - MockAIService
  - MockURLProtocol

### SwiftLint 配置
- .swiftlint.yml 配置文件
- 自定义规则：body < 40 行, 禁止 force unwrap
- 排除目录：Pods/, .build/, DerivedData/
- 集成到 Xcode Build Phase

### 性能优化
- @Query 优化（使用 #Predicate 服务端过滤）
- LazyVGrid 性能调优
- 大量课程时的渲染性能

### 内存泄漏检查
- Instruments Leaks 工具检查
- [weak self] 在闭包中的使用
- Task 取消时的资源清理

## Acceptance Criteria

- [ ] 数据模型测试全部通过
- [ ] 冲突检测测试全部通过（至少 6 个测试用例）
- [ ] SSE 解析测试全部通过
- [ ] MockAIService 可替代真实服务进行测试
- [ ] SwiftLint 配置正确，零 warning
- [ ] Xcode Build Phase 集成 SwiftLint
- [ ] 无明显内存泄漏（Instruments 验证）
- [ ] 大量课程（50+）时 UI 流畅

## Technical Notes

- Swift Testing 框架（非 XCTest）：使用 @Test macro 和 #expect
- 参考 .trellis/spec/backend/quality-guidelines.md 的 mock 策略
- 参考 .trellis/spec/frontend/quality-guidelines.md 的 SwiftLint 配置
- In-memory ModelContainer 用于测试隔离
- MockURLProtocol 拦截 URLSession 请求
- 测试文件组织：Tests/ 目录，与源码目录镜像
