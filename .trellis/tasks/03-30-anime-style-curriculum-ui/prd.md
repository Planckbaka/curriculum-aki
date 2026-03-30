# 星穹铁道风格课表 UI 重设计 + 设计系统规范

## Goal

以崩坏：星穹铁道的视觉语言为基调，为 iOS 课表 App 建立完整的二次元暗色主题设计系统，先产出视觉规范文档和 frontend-design skill，再按规范重设计所有现有 View。

## What I already know

* 当前 UI 使用标准 iOS SwiftUI 默认样式：纯色背景、RoundedRectangle(cornerRadius: 4)、系统字体
* 没有任何主题系统、设计令牌或视觉规范
* 10 个预设课程颜色（柔和、低饱和度）
* 15 个 View 文件，涵盖 Schedule/Course/Semester/Shared/AI/Settings
* 用户选择 **星穹铁道风格**（宇宙深色 + 琥珀金 + 切角卡片 + 星座几何）
* 产出顺序：**先 Spec 后实现**

## Decision (ADR-lite)

**Context**: 需要选择一个明确的视觉方向来指导整个设计系统
**Decision**: 采用 Honkai: Star Rail (星穹铁道) 视觉风格
**Consequences**:
- 配色以宇宙深色 + 琥珀金为主，科幻感强
- 卡片使用切角/斜切设计（chamfered corner）
- 装饰元素：六角形、星座线条、扫描线
- 与日系二次元审美一致，符合大学生喜好

## Research Notes

### Honkai: Star Rail 视觉语言（选定风格）

**配色体系：**
- 背景：宇宙深色 `#0D1117` → `#161B22`，带星空纹理
- 主强调：开拓琥珀金 `#E8A838` → `#F0C060`
- 次强调：量子紫 `#8B5CF6` → `#A78BFA`
- 辅助色：温暖金 `#D4A843`
- 文字：冷白 `#E2E8F0`，次要 `#94A3B8`
- 激活/悬停：`rgba(232,168,56,0.15)` 叠加

**卡片设计：**
- 比原神更锐利：角切 (chamfered corner) 6-8pt + 单角斜切为签名元素
- 六角形装饰 + 连接线
- 从左下到右上的对角渐变
- 卡片边框发光颜色表示稀有度/类别

**排版：**
- 几何无衬线（Exo 2/Orbitron 风格）
- 比原神更紧凑、技术感
- 数字使用等宽字体
- 锐利、干净的字母形态

**装饰元素：**
- 星座图案（星星、六角形、连线）
- 装饰性细线连接 UI 元素
- 低透明度扫描线叠加

**导航：**
- 底部标签栏
- 导航切换时背景微妙视差
- 顶部路径指示器

### 优秀课表 App 参考

| App | 关键设计亮点 |
|-----|------------|
| WakeUp 课程表 | 极简主义，干净卡片设计，大量留白，周选择器清晰 |
| 课程格子 | 半透明卡片，自定义背景，个性化主题 |
| Fantastical | 优质 iOS 原生设计，优雅暗色模式，流畅动画 |
| Timepage | Moleskine 文具美学，拨盘日期选择器，独特身份 |

**可借鉴的模式：**
- 课程卡片信息层次：名称 > 地点 > 教师 > 时间
- 周选择器：药丸按钮 + 平滑滚动
- 暗色模式下的课程颜色需要更高饱和度
- 网格线应当细而隐约（而非粗分隔线）

## Final Color Palette

### 品牌色（Brand Colors）

| 角色 | 名称 | Hex | 用途 |
|------|------|-----|------|
| 背景(主) | Cosmic Dark | `#0D1117` | 主屏幕背景 |
| 背景(次) | Nebula Surface | `#161B22` | 卡片、列表背景 |
| 背景(三) | Elevated Dark | `#1E2A3A` | 弹出层、Sheet |
| 主强调 | Trailblaze Amber | `#E8A838` | 主操作、Tab 激活、CTA |
| 次强调 | Quantum Violet | `#8B5CF6` | AI 功能、特殊状态 |
| 三强调 | Star Cyan | `#00D4FF` | 选中、高亮、链接 |
| 文字(主) | Cool White | `#E2E8F0` | 标题、主要文字 |
| 文字(次) | Nebula Gray | `#94A3B8` | 副标题、说明 |
| 成功 | Celestia Green | `#34D399` | 保存成功、确认 |
| 警告 | Amber Glow | `#FBBF24` | 警告、即将事件 |
| 错误 | Crimson Pulse | `#F87171` | 冲突、删除、错误 |

### 课程颜色（高饱和度暗色适配）

| 名称 | Hex | 旧值 |
|------|-----|------|
| Trailblaze Blue | `#60A5FA` | #4A90D9 |
| Fire Red | `#F87171` | #E74C3C |
| Quantum Green | `#34D399` | #2ECC71 |
| Preservation Amber | `#FBBF24` | #F39C12 |
| Abundance Violet | `#A78BFA` | #9B59B6 |
| Harmony Teal | `#22D3EE` | #1ABC9C |
| Destruction Pink | `#F472B6` | #E91E63 |
| Nihility Steel | `#64748B` | #34495E |
| Hunt Lime | `#A3E635` | #8BC34A |
| Erudition Rust | `#FB923C` | #795548 |

## Typography

| 角色 | SwiftUI | 用途 |
|------|---------|------|
| 大标题 | `.system(.largeTitle, design: .monospaced).weight(.heavy)` | 页面标题 |
| 区块标题 | `.system(.title3, design: .monospaced).weight(.bold)` | 区块标题 |
| 卡片标题 | `.system(.headline, design: .monospaced)` | 课程名 |
| 正文 | `.system(.body)` | 描述文字 |
| 说明文字 | `.system(.caption, design: .monospaced).weight(.medium)` | 地点、教师 |
| 标签/徽章 | `.system(.caption2, design: .monospaced).weight(.bold)` | 周类型 |

## Shape & Spacing

| 令牌 | 值 | 用途 |
|------|-----|------|
| radiusSharp | 4pt | 课程块（紧凑感） |
| radiusStandard | 8pt | 卡片、按钮 |
| radiusMedium | 12pt | Sheet、大面板 |
| radiusFull | 50% | 圆形指示器 |
| cutSize | 8pt | 切角大小（签名元素） |

| 间距 | 值 |
|------|-----|
| xs | 4pt |
| sm | 8pt |
| md | 12pt |
| lg | 16pt |
| xl | 24pt |

## Shadow & Glow System

| 级别 | 实现 |
|------|------|
| subtle | `shadow(color:.black.opacity(0.3), radius:4, y:2)` |
| standard | `shadow(color:.black.opacity(0.5), radius:8, y:4)` |
| amberGlow | 双层 `shadow(color:#E8A838.opacity(0.6), radius:8)` + `shadow(color:#E8A838.opacity(0.3), radius:20)` |
| cyanGlow | 双层 `shadow(color:#00D4FF, radius:8)` + `shadow(color:#00D4FF, radius:20)` |
| violetGlow | 双层 `shadow(color:#8B5CF6, radius:8)` + `shadow(color:#8B5CF6, radius:20)` |

## Requirements

### 阶段一：设计规范（当前 Task）

1. 创建 `visual-design-system.md` — 完整视觉设计规范文档
   - 配色体系（品牌色 + 课程色）
   - 排版体系
   - 形状与圆角
   - 阴影与发光
   - 装饰元素（切角、六角形、星座线、扫描线）
   - SwiftUI 实现代码示例
2. 创建 `AppTheme.swift` — 设计令牌枚举（Colors/Typography/Spacing/Shadows）
3. 创建自定义 Shape（`ChamferedCornerShape`, `DiamondShape` 等）
4. 更新 `.trellis/spec/frontend/index.md` 纳入设计系统
5. 创建 `frontend-design` skill（或更新现有）用于指导后续 UI 实现

### 阶段二：UI 实现（后续 Task）

- 按 spec 重设计所有 15 个 View
- 升级课程颜色
- 强制暗色主题

## Acceptance Criteria

### 阶段一
- [ ] `visual-design-system.md` 规范完整（配色、排版、形状、效果、代码示例）
- [ ] `AppTheme.swift` 设计令牌实现
- [ ] 自定义 Shape 实现（ChamferedCornerShape 等）
- [ ] `frontend/index.md` 更新，纳入设计系统引用
- [ ] Lint / typecheck 通过

### 阶段二（后续）
- [ ] 所有 View 应用新主题样式
- [ ] 课程颜色升级
- [ ] 暗色主题在真机上视觉效果确认

## Definition of Done

* 设计规范文档完整且可执行（有代码示例）
* AppTheme 可编译且类型安全
* 自定义 Shape 正确实现
* 前端 spec 体系完整
* Lint / typecheck 通过

## Out of Scope

* 自定义字体嵌入（使用系统 monospaced design）
* 动画/过渡效果（后续 task）
* Widget 视觉重设计
* 实际 View 重设计（阶段二）
* 新功能开发

## Technical Notes

* SwiftUI 关键技术：双层 shadow 发光、ChamferedCornerShape、.ultraThinMaterial、渐变边框
* 使用 .preferredColorScheme(.dark) 强制暗色
* Canvas 用于扫描线/星座装饰（性能好）
* 星穹铁道签名元素：单角切角、六角形装饰、琥珀金发光
* 参考 App：WakeUp（极简）、课程格子（个性化）、Fantastical（暗色模式）
