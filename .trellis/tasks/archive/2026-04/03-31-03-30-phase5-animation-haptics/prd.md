# Phase 5: 动画·触觉·Liquid Glass

## Goal

为课表 App 添加统一的动画系统、触觉反馈和 iOS 26 Liquid Glass 融合，提升交互质感和视觉高级感。

## Requirements

### 统一动画系统
- 页面切换动画 (NavigationStack transition)
- 卡片状态变化动画 (选中/取消/长按)
- 课程块出现/消失动画
- 加载 shimmer 动画
- 底部 Tab 切换视差效果
- 使用 withAnimation(.spring()) 作为默认

### 触觉反馈
- 按钮点击: UIImpactFeedbackGenerator(.light)
- 卡片长按: UIImpactFeedbackGenerator(.medium)
- 成功操作: UINotificationFeedbackGenerator(.success)
- 错误操作: UINotificationFeedbackGenerator(.error)
- 周选择器切换: UIImpactFeedbackGenerator(.light)

### iOS 26 Liquid Glass 融合
- TabBar 使用 Liquid Glass 材质
- Sheet 底层使用 .glass effect
- 保持 HSR 琥珀金配色同时融入 Liquid Glass

## Acceptance Criteria

- [ ] 统一动画系统定义在 AppTheme.Animation 命名空间
- [ ] 所有交互按钮有触觉反馈
- [ ] NavigationStack 自定义转场
- [ ] Liquid Glass 在 iOS 26 设备上正确显示
- [ ] iOS 26 以下设备 graceful fallback
- [ ] 动画不影响 60fps 滚动性能

## Out of Scope

- 复杂粒子效果
- 自定义字体动画
- 3D 翻转卡片
