# SwiftUI Development Guidelines

> Best practices for building the iOS Curriculum App with SwiftUI (iOS 26+, Swift 6).

## Pre-Development Checklist

Before writing any SwiftUI view code, read:

- [ ] [Directory Structure](./directory-structure.md) — Project layout and file organization
- [ ] [View Guidelines](./component-guidelines.md) — View decomposition, naming, modifiers
- [ ] [State Management](./state-management.md) — @State, @Binding, @Observable, @Environment
- [ ] [Type Safety](./type-safety.md) — Swift type system, enums, generics, optionals
- [ ] [ViewModel Patterns](./hook-guidelines.md) — @Observable, async/await, DI, SSE streaming
- [ ] [Quality Guidelines](./quality-guidelines.md) — SwiftLint, forbidden patterns, code review
- [ ] [Visual Design System](./visual-design-system.md) — Colors, typography, shapes, effects (HSR theme)

## Guidelines Index

| Guide | Description |
|-------|-------------|
| [Directory Structure](./directory-structure.md) | iOS app directory layout, feature-based organization |
| [View Guidelines](./component-guidelines.md) | SwiftUI view decomposition, naming, modifier patterns |
| [ViewModel Patterns](./hook-guidelines.md) | @Observable ViewModels, async patterns, DI, SSE streaming |
| [State Management](./state-management.md) | @State, @Binding, @Observable, @Environment, @Bindable |
| [Quality Guidelines](./quality-guidelines.md) | SwiftLint, forbidden patterns, performance tips |
| [Type Safety](./type-safety.md) | Swift type system, enums, generics, Sendable |
| [Visual Design System](./visual-design-system.md) | HSR dark theme: colors, typography, shapes, shadows, decorations |

## Tech Stack

| Component | Technology |
|-----------|-----------|
| UI Framework | SwiftUI (iOS 26+) |
| Architecture | MVVM with @Observable |
| State | Observation framework + SwiftData 2.0 |
| Navigation | NavigationStack |
| Testing | Swift Testing (@Test, #expect) |
| Concurrency | Swift 6 strict concurrency |
