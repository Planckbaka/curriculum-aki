# Phase 2.5: UX 基础设施

## Goal

建立统一的 UX 基础组件：错误提示、加载状态、空状态、以及 HSR ViewModifier 复用体系。这是所有 View 重设计的前置依赖。

## Requirements

### HSR ViewModifier 提取
- `HSRCardModifier`: ChamferedCornerShape + surface fill + subtle shadow + shimmer overlay
- `HSRGlowCardModifier`: 同上 + amber/violet/cyan glow
- `HSRNeonSeparator`: neonGradient 分隔线
- `HSRButtonStyle`: 琥珀金渐变按钮
- `HSRTextFieldStyle`: 暗色主题输入框

### 错误提示组件
- `ErrorBannerView`: 顶部滑入的错误提示条
- 自动 3 秒消失
- 支持 success/warning/error 三种样式
- 绑定 viewModel.errorMessage

### 加载状态
- `ShimmerView`: 骨架屏 shimmer 效果
- `HSRActivityIndicatorView`: 星穹风格加载指示器
- 各 ViewModel 正确设置 isLoading

### 空状态
- `EmptyStateView`: 图标 + 标题 + 描述 + 操作按钮
- 用于：无课程、无学期、无搜索结果等场景
- HSR 风格：DiamondShape 装饰 + 琥珀金图标

## Acceptance Criteria

- [ ] 5+ 个 HSR ViewModifier 可复用
- [ ] ErrorBannerView 正确显示/消失
- [ ] ShimmerView 骨架屏效果
- [ ] EmptyStateView 覆盖所有空数据场景
- [ ] 所有新组件有 #Preview
- [ ] 现有 View 中的错误消息改为使用 ErrorBannerView

## Technical Notes

- ViewModifier 定义在 Utilities/ViewModifiers/ 目录
- 使用 ViewModifier protocol + extension View 便利方法
- Shimmer 用 .mask + Animation.linear.repeatForever 实现
