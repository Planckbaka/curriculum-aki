# Visual Design System — Honkai: Star Rail Theme

> Complete visual specification for the iOS Curriculum App dark theme, inspired by Honkai: Star Rail's visual language.

---

## Overview

This design system defines the visual identity of the Curriculum App using Honkai: Star Rail (HSR) aesthetics:

- **Cosmic dark backgrounds** with subtle star-field texture
- **Trailblaze Amber** (`#E8A838`) as the primary accent
- **Chamfered corner cards** as the signature UI element
- **Geometric decorations**: hexagons, constellation lines, scanline overlays
- **Monospaced typography** for headings (technical, sci-fi feel)

All values are available as design tokens in `AppTheme.swift`. Prefer tokens over raw values.

---

## Brand Colors

| Token | Name | Hex | Usage |
|-------|------|-----|-------|
| `AppTheme.Colors.background` | Cosmic Dark | `#0D1117` | Main screen background |
| `AppTheme.Colors.surface` | Nebula Surface | `#161B22` | Card and list background |
| `AppTheme.Colors.elevated` | Elevated Dark | `#1E2A3A` | Popups, sheets, elevated layers |
| `AppTheme.Colors.accent` | Trailblaze Amber | `#E8A838` | Primary actions, tab active, CTAs |
| `AppTheme.Colors.secondary` | Quantum Violet | `#8B5CF6` | AI features, special states |
| `AppTheme.Colors.tertiary` | Star Cyan | `#00D4FF` | Selection, highlights, links |
| `AppTheme.Colors.textPrimary` | Cool White | `#E2E8F0` | Headings, primary text |
| `AppTheme.Colors.textSecondary` | Nebula Gray | `#94A3B8` | Subtitles, descriptions |
| `AppTheme.Colors.success` | Celestia Green | `#34D399` | Save success, confirmations |
| `AppTheme.Colors.warning` | Amber Glow | `#FBBF24` | Warnings, upcoming events |
| `AppTheme.Colors.error` | Crimson Pulse | `#F87171` | Conflicts, deletions, errors |
| `AppTheme.Colors.accentOverlay` | Amber Overlay | `rgba(232,168,56,0.15)` | Hover/pressed state overlay |
| `AppTheme.Colors.separator` | Subtle Line | `rgba(226,232,240,0.08)` | Separator lines |

```swift
// Example: Applying brand colors to a card
VStack {
    Text("高等数学")
        .foregroundStyle(AppTheme.Colors.textPrimary)
        .font(AppTheme.Typography.cardTitle())

    Text("教学楼 A301")
        .foregroundStyle(AppTheme.Colors.textSecondary)
        .font(AppTheme.Typography.caption())
}
.padding(AppTheme.Spacing.md)
.background(AppTheme.Colors.surface)
.clipShape(RoundedRectangle(cornerRadius: AppTheme.CornerRadius.standard))
```

---

## Course Colors

High-saturation colors optimized for dark backgrounds. Each color is named after a Star Rail path.

| Token | Name | Hex | Swatch |
|-------|------|-----|--------|
| `CourseColors.trailblazeBlue` | Trailblaze Blue | `#60A5FA` | Blue |
| `CourseColors.fireRed` | Fire Red | `#F87171` | Red |
| `CourseColors.quantumGreen` | Quantum Green | `#34D399` | Green |
| `CourseColors.preservationAmber` | Preservation Amber | `#FBBF24` | Amber |
| `CourseColors.abundanceViolet` | Abundance Violet | `#A78BFA` | Violet |
| `CourseColors.harmonyTeal` | Harmony Teal | `#22D3EE` | Teal |
| `CourseColors.destructionPink` | Destruction Pink | `#F472B6` | Pink |
| `CourseColors.nihilitySteel` | Nihility Steel | `#64748B` | Steel |
| `CourseColors.huntLime` | Hunt Lime | `#A3E635` | Lime |
| `CourseColors.eruditionRust` | Erudition Rust | `#FB923C` | Orange |

```swift
// Iterating all course colors
ForEach(Array(AppTheme.CourseColors.all.enumerated()), id: \.offset) { index, entry in
    HStack {
        RoundedRectangle(cornerRadius: 4)
            .fill(entry.color)
            .frame(width: 24, height: 24)
        Text(entry.name)
            .foregroundStyle(AppTheme.Colors.textPrimary)
    }
}
```

---

## Typography Scale

| Token | SwiftUI | Usage |
|-------|---------|-------|
| `Typography.heroTitle()` | `.system(.largeTitle, design: .monospaced).weight(.heavy)` | Page titles |
| `Typography.sectionTitle()` | `.system(.title3, design: .monospaced).weight(.bold)` | Section headings |
| `Typography.cardTitle()` | `.system(.headline, design: .monospaced)` | Course names, card titles |
| `Typography.body()` | `.system(.body)` | Body text, descriptions |
| `Typography.caption()` | `.system(.caption, design: .monospaced).weight(.medium)` | Location, instructor labels |
| `Typography.badge()` | `.system(.caption2, design: .monospaced).weight(.bold)` | Week type badges, tags |

```swift
// Example: Card with full typography hierarchy
VStack(alignment: .leading, spacing: AppTheme.Spacing.xs) {
    Text("周二 · 第3-4节")
        .font(AppTheme.Typography.badge())
        .foregroundStyle(AppTheme.Colors.accent)

    Text("高等数学 A")
        .font(AppTheme.Typography.cardTitle())
        .foregroundStyle(AppTheme.Colors.textPrimary)

    Text("张教授 · 教学楼 A301")
        .font(AppTheme.Typography.caption())
        .foregroundStyle(AppTheme.Colors.textSecondary)
}
```

---

## Shape System

### Corner Radii

| Token | Value | Usage |
|-------|-------|-------|
| `CornerRadius.sharp` | 4pt | Course blocks (compact feel) |
| `CornerRadius.standard` | 8pt | Cards, buttons |
| `CornerRadius.medium` | 12pt | Sheets, large panels |

### Chamfered Corner (Signature Element)

The HSR signature shape: a rectangle with one or more corners cut at an angle.

| Property | Value |
|----------|-------|
| Default cut size | 8pt (`AppTheme.Chamfer.cutSize`) |
| Default corners | Top-right (`ChamferedCorners.signature`) |

```swift
// Signature HSR card (top-right chamfer)
ChamferedCornerShape()
    .fill(AppTheme.Colors.surface)
    .overlay(
        ChamferedCornerShape()
            .stroke(AppTheme.Colors.accent, lineWidth: 1)
    )

// All corners chamfered
ChamferedCornerShape(cutSize: 12, corners: .all)
    .fill(AppTheme.Colors.elevated)

// Left-side chamfered (for sidebar items)
ChamferedCornerShape(corners: .left, cutSize: 6)
    .fill(AppTheme.Colors.surface)
```

### Custom Shapes

| Shape | File | Usage |
|-------|------|-------|
| `ChamferedCornerShape` | `Shapes/ChamferedCornerShape.swift` | Cards, panels, buttons |
| `DiamondShape` | `Shapes/DiamondShape.swift` | Accent markers, decorative bullets |
| `HexagonShape` | `Shapes/HexagonShape.swift` | Badges, background patterns, decorations |

```swift
// Diamond as a bullet marker
HStack(spacing: AppTheme.Spacing.sm) {
    DiamondShape()
        .fill(AppTheme.Colors.accent)
        .frame(width: 8, height: 8)

    Text("周一")
        .font(AppTheme.Typography.caption())
        .foregroundStyle(AppTheme.Colors.textSecondary)
}

// Hexagon badge overlay
HexagonShape()
    .fill(AppTheme.Colors.accent.opacity(0.2))
    .overlay(
        HexagonShape()
            .stroke(AppTheme.Colors.accent, lineWidth: 1)
    )
    .frame(width: 24, height: 24)
    .overlay(
        Text("AI")
            .font(AppTheme.Typography.badge())
            .foregroundStyle(AppTheme.Colors.accent)
    )
```

---

## Spacing Scale

| Token | Value | Usage |
|-------|-------|-------|
| `Spacing.xs` | 4pt | Tight gaps, inline spacing |
| `Spacing.sm` | 8pt | Between related elements |
| `Spacing.md` | 12pt | Card internal padding |
| `Spacing.lg` | 16pt | Section spacing, standard padding |
| `Spacing.xl` | 24pt | Screen edge padding, large gaps |

```swift
VStack(spacing: AppTheme.Spacing.sm) {
    // Tight spacing between label pairs
    HStack(spacing: AppTheme.Spacing.xs) { /* ... */ }
}
.padding(.horizontal, AppTheme.Spacing.lg)
.padding(.vertical, AppTheme.Spacing.md)
```

---

## Shadow & Glow System

| Level | Token | SwiftUI Implementation |
|-------|-------|----------------------|
| Subtle | `Shadows.subtle()` | `shadow(color:.black.opacity(0.3), radius:4, y:2)` |
| Standard | `Shadows.standard()` | `shadow(color:.black.opacity(0.5), radius:8, y:4)` |
| Amber Glow | `Shadows.amberGlow()` | Double-layer: `shadow(#E8A838.opacity(0.6), r:8)` + `shadow(#E8A838.opacity(0.3), r:20)` |
| Cyan Glow | `Shadows.cyanGlow()` | Double-layer: `shadow(#00D4FF.opacity(0.6), r:8)` + `shadow(#00D4FF.opacity(0.3), r:20)` |
| Violet Glow | `Shadows.violetGlow()` | Double-layer: `shadow(#8B5CF6.opacity(0.6), r:8)` + `shadow(#8B5CF6.opacity(0.3), r:20)` |

```swift
// Card with amber glow (active/important state)
ChamferedCornerShape()
    .fill(AppTheme.Colors.surface)
    .modifier(AppTheme.Shadows.amberGlow())
    .overlay(
        ChamferedCornerShape()
            .stroke(AppTheme.Colors.accent, lineWidth: 1)
    )

// Card with subtle shadow (default state)
RoundedRectangle(cornerRadius: AppTheme.CornerRadius.standard)
    .fill(AppTheme.Colors.surface)
    .modifier(AppTheme.Shadows.subtle())
```

---

## Gradient Definitions

| Token | Direction | Colors | Usage |
|-------|-----------|--------|-------|
| `Gradients.background` | Vertical (top to bottom) | `#0D1117` to `#161B22` | Main screen background |
| `Gradients.amberAccent` | Horizontal (leading to trailing) | `#E8A838` to `#F0C060` | Accent bars, CTA buttons |
| `Gradients.cardShimmer` | Diagonal (bottomLeading to topTrailing) | White `0.0` to `0.03` to `0.0` | Subtle card shine overlay |
| `Gradients.neonSeparator` | Horizontal (leading to trailing) | Amber `0.0` to `0.4` to `0.0` | Neon divider lines |

```swift
// Screen background
ZStack {
    AppTheme.Gradients.background.ignoresSafeArea()

    // Content
    ScrollView { /* ... */ }
}

// Neon separator between sections
AppTheme.Gradients.neonSeparator
    .frame(height: 1)
    .padding(.vertical, AppTheme.Spacing.sm)

// Card with shimmer overlay
ChamferedCornerShape()
    .fill(AppTheme.Colors.surface)
    .overlay(
        ChamferedCornerShape()
            .fill(AppTheme.Gradients.cardShimmer)
    )
```

---

## Decorative Elements

### Star Constellation Lines

Thin lines connecting small dots to create constellation patterns. Used as background decoration.

```swift
struct ConstellationDecoration: View {
    let points: [CGPoint]

    var body: some View {
        Canvas { context, size in
            // Draw connecting lines
            var path = Path()
            if let first = points.first {
                path.move(to: first)
                for point in points.dropFirst() {
                    path.addLine(to: point)
                }
            }
            context.stroke(
                path,
                with: .color(AppTheme.Colors.accent.opacity(0.15)),
                lineWidth: 0.5
            )

            // Draw star dots
            for point in points {
                let rect = CGRect(x: point.x - 1.5, y: point.y - 1.5, width: 3, height: 3)
                context.fill(
                    Path(ellipseIn: rect),
                    with: .color(AppTheme.Colors.textSecondary.opacity(0.3))
                )
            }
        }
    }
}
```

### Hexagonal Accents

Small hexagon outlines used as repeating background patterns.

```swift
struct HexPatternDecoration: View {
    var body: some View {
        Canvas { context, size in
            let hexSize: CGFloat = 30
            let spacing: CGFloat = 40
            let cols = Int(size.width / spacing) + 1
            let rows = Int(size.height / spacing) + 1

            for row in 0..<rows {
                for col in 0..<cols {
                    let offsetX = row % 2 == 0 ? 0 : spacing / 2
                    let cx = CGFloat(col) * spacing + offsetX
                    let cy = CGFloat(row) * spacing

                    let hexRect = CGRect(
                        x: cx - hexSize / 2,
                        y: cy - hexSize / 2,
                        width: hexSize,
                        height: hexSize
                    )
                    context.stroke(
                        HexagonShape().path(in: hexRect),
                        with: .color(AppTheme.Colors.accent.opacity(0.04)),
                        lineWidth: 0.5
                    )
                }
            }
        }
    }
}
```

### Scanline Overlay

Horizontal lines at low opacity creating a CRT/scanline effect.

```swift
struct ScanlineOverlay: View {
    var body: some View {
        Canvas { context, size in
            let lineSpacing: CGFloat = 4
            var y: CGFloat = 0
            while y < size.height {
                var path = Path()
                path.move(to: CGPoint(x: 0, y: y))
                path.addLine(to: CGPoint(x: size.width, y: y))
                context.stroke(
                    path,
                    with: .color(.white.opacity(0.015)),
                    lineWidth: 0.5
                )
                y += lineSpacing
            }
        }
        .allowsHitTesting(false)
    }
}
```

### Diamond Markers

Small diamond shapes used as decorative accents inline with text.

```swift
HStack(spacing: AppTheme.Spacing.sm) {
    DiamondShape()
        .fill(AppTheme.Colors.accent)
        .frame(width: 6, height: 6)

    Text("开拓琥珀主题")
        .font(AppTheme.Typography.caption())
        .foregroundStyle(AppTheme.Colors.textSecondary)
}
```

---

## View Composition Patterns

### Standard HSR Card

The default card pattern used throughout the app:

```swift
ChamferedCornerShape(corners: .signature)
    .fill(AppTheme.Colors.surface)
    .modifier(AppTheme.Shadows.subtle())
    .overlay(
        ChamferedCornerShape(corners: .signature)
            .stroke(AppTheme.Colors.accent.opacity(0.2), lineWidth: 1)
    )
    .overlay(
        // Card shimmer effect
        ChamferedCornerShape(corners: .signature)
            .fill(AppTheme.Gradients.cardShimmer)
    )
    .overlay(
        // Card content with proper padding
        VStack(alignment: .leading, spacing: AppTheme.Spacing.xs) {
            Text("Title")
                .font(AppTheme.Typography.cardTitle())
                .foregroundStyle(AppTheme.Colors.textPrimary)
            Text("Subtitle")
                .font(AppTheme.Typography.caption())
                .foregroundStyle(AppTheme.Colors.textSecondary)
        }
        .padding(AppTheme.Spacing.md)
    )
```

### Active/Selected Card State

```swift
// Same card with amber glow for selected state
ChamferedCornerShape(corners: .signature)
    .fill(AppTheme.Colors.surface)
    .modifier(AppTheme.Shadows.amberGlow())
    .overlay(
        ChamferedCornerShape(corners: .signature)
            .stroke(AppTheme.Colors.accent, lineWidth: 1.5)
    )
```

### Neon Separator

```swift
AppTheme.Gradients.neonSeparator
    .frame(height: 1)
    .padding(.vertical, AppTheme.Spacing.xs)
```

### AI Feature Accent (Quantum Violet)

```swift
ChamferedCornerShape(corners: .signature)
    .fill(AppTheme.Colors.surface)
    .modifier(AppTheme.Shadows.violetGlow())
    .overlay(
        ChamferedCornerShape(corners: .signature)
            .stroke(AppTheme.Colors.secondary, lineWidth: 1)
    )
```

---

## Widget & App Icon Guidelines

### Widget

- Use `AppTheme.Colors.background` as the widget background
- Apply `AppTheme.Gradients.background` for gradient variant
- Course blocks should use `ChamferedCornerShape(cutSize: 4, corners: .all)` (all corners, smaller cut)
- Text follows the same typography scale
- No glow effects on widgets (performance constraint)

### App Icon

- Background: Cosmic Dark gradient
- Foreground: Stylized hexagon with Trailblaze Amber accent
- Avoid text in the icon

---

## Forbidden Patterns

| Pattern | Reason | Use Instead |
|---------|--------|-------------|
| Light mode / `colorScheme(.light)` | Breaks HSR theme | `.preferredColorScheme(.dark)` |
| Pure black `#000000` backgrounds | Too harsh, loses depth | `AppTheme.Colors.background` (`#0D1117`) |
| Low-saturation course colors | Invisible on dark backgrounds | `AppTheme.CourseColors.*` |
| `RoundedRectangle(cornerRadius: 16+)` | Too soft for HSR aesthetic | `ChamferedCornerShape` or max 12pt |
| Hardcoded color values | Breaks consistency | `AppTheme.Colors.*` tokens |
| `NavigationView` | Deprecated | `NavigationStack` |
| Standard `Rectangle` for cards | No visual identity | `ChamferedCornerShape` |

---

## Quick Reference: AppTheme API

```swift
// Colors
AppTheme.Colors.background      // #0D1117
AppTheme.Colors.surface         // #161B22
AppTheme.Colors.elevated        // #1E2A3A
AppTheme.Colors.accent          // #E8A838
AppTheme.Colors.secondary       // #8B5CF6
AppTheme.Colors.tertiary        // #00D4FF
AppTheme.Colors.textPrimary     // #E2E8F0
AppTheme.Colors.textSecondary   // #94A3B8

// Typography (call as functions)
AppTheme.Typography.heroTitle()
AppTheme.Typography.sectionTitle()
AppTheme.Typography.cardTitle()
AppTheme.Typography.body()
AppTheme.Typography.caption()
AppTheme.Typography.badge()

// Spacing
AppTheme.Spacing.xs  // 4
AppTheme.Spacing.sm  // 8
AppTheme.Spacing.md  // 12
AppTheme.Spacing.lg  // 16
AppTheme.Spacing.xl  // 24

// Corner Radius
AppTheme.CornerRadius.sharp     // 4
AppTheme.CornerRadius.standard  // 8
AppTheme.CornerRadius.medium    // 12

// Shadows (use as .modifier())
AppTheme.Shadows.subtle()
AppTheme.Shadows.standard()
AppTheme.Shadows.amberGlow()
AppTheme.Shadows.cyanGlow()
AppTheme.Shadows.violetGlow()

// Gradients
AppTheme.Gradients.background
AppTheme.Gradients.amberAccent
AppTheme.Gradients.cardShimmer
AppTheme.Gradients.neonSeparator

// Shapes
ChamferedCornerShape()                                    // top-right chamfer
ChamferedCornerShape(cutSize: 12, corners: .all)          // all corners
DiamondShape()                                            // diamond marker
HexagonShape()                                            // hexagon badge
```
