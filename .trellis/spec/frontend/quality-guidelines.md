# Quality Guidelines (SwiftUI)

> Code quality standards for the iOS Curriculum App.

---

## Forbidden Patterns

| Pattern | Why | Fix |
| --- | --- | --- |
| Force unwrap `!` | Runtime crash | `guard let`, `if let`, `??` |
| `AnyObject` / `Any` | Type erasure | Protocols, generics |
| `try!` | Runtime crash | `try`, `try?`, `do/catch` |
| Singleton (`static let shared`) | Hidden dependency, untestable | DI via `@Environment` |
| `ObservableObject` + `@Published` | Legacy pattern | `@Observable` (iOS 17+) |
| `@StateObject` | Legacy for ObservableObject | `@State` with `@Observable` |
| `@EnvironmentObject` | Legacy for ObservableObject | `@Environment(Type.self)` |
| `NavigationView` | Deprecated | `NavigationStack` |
| API key in `UserDefaults` | Insecure | Keychain Services |
| Synchronous network calls | Blocks main thread | `async/await` with URLSession |
| Hardcoded strings | No i18n, fragile | `LocalizedStringKey` or constants |
| Global mutable state | Data races, untestable | `@Observable` + `@Environment` |

---

## Required Patterns

- Every `View` file must have a `#Preview`
- Every `@Model` must conform to `Codable`
- Every service must be defined as a protocol (for testing)
- Every `async` function must handle cancellation
- Every error must have a user-friendly `localizedDescription`
- Access control: default `internal`, mark `private` explicitly

---

## SwiftLint Configuration

A `.swiftlint.yml` exists at project root with `force_unwrapping`, `empty_count`, `closure_spacing`, `first_where`, `sorted_imports` opt-in rules. Run SwiftLint before commits.

---

## SwiftUI Performance

1. **Use Lazy containers for long lists** -- `LazyVStack`, `List` instead of `ScrollView + VStack + ForEach`
2. **No heavy computation in `body`** -- Use `@Query(sort:)` or compute in ViewModel
3. **Equatable for complex rows** -- Conform to `Equatable` and use `.equatable()` for expensive views

---

## Memory Management

1. ViewModels marked `@Observable final class` should be `@MainActor`
2. Use `[weak self]` in long-lived closures (timers, NotificationCenter observers)
3. Avoid retain cycles: View -> ViewModel -> Service -> View (should not happen)
4. Cancel Tasks on view disappearance to prevent memory leaks

---

## Testing Strategy

### Swift Testing Framework (preferred)

```swift
import Testing
import Foundation
@testable import Curriculum_aki

@Suite("ScheduleViewModel Tests")
struct ScheduleViewModelTests {

    @Test("Load courses from SwiftData")
    func loadCourses() async throws {
        let viewModel = ScheduleViewModel(
            aiService: MockAIService(),
            modelContext: inMemoryContext
        )

        await viewModel.loadCourses()

        #expect(viewModel.isLoading == false)
        #expect(viewModel.errorMessage == nil)
    }
}
```

### Test Conventions

| Convention | Rule |
| --- | --- |
| Test file location | `Curriculum-akiTests/{Category}/` |
| Test file naming | `{TypeName}Tests.swift` |
| Use `@testable import` | Access internal types in test target |
| In-memory ModelContext | `ModelConfiguration(isStoredInMemoryOnly: true)` |

---

## #Preview for Rapid Iteration

Every view file must have a `#Preview`. They serve as visual documentation and catch layout regressions.

```swift
#Preview {
    ScheduleView()
}

#Preview("Loaded Schedule") {
    ScheduleView()
        .modelContainer(SchedulePreview.container)
        .environment(ScheduleViewModel.preview)
}
```

---

## Accessibility

For every interactive view:

- VoiceOver: All controls have meaningful labels (`.accessibilityLabel`, `.accessibilityHint`)
- Dynamic Type: Layout works at extra large text sizes
- Contrast: Text meets WCAG AA (4.5:1 for normal text)
- Touch targets: Minimum 44x44 pt
- Color independence: Information is not conveyed by color alone

---

## Xcode Build Pitfalls

> Lessons learned from Phase 1 build issues.

### ModelContainer with Migration Plan

The `.modelContainer(for:migrationPlan:)` view modifier does **not** exist. Create the container manually:

```swift
let container = try ModelContainer(
    for: Course.self, ScheduleItem.self,
    migrationPlan: CurriculumMigrationPlan.self
)
// Then: .modelContainer(container)
```

### No .gitkeep in Source Directories

`PBXFileSystemSynchronizedRootGroup` includes ALL files in the build output. `.gitkeep` causes `Multiple commands produce` errors.

### CoreData First-Run Warnings

Verbose CoreData `error:` logs on first simulator launch are normal -- SwiftData auto-creates the Application Support directory.

---

## SwiftUI Type System Pitfalls

> Lessons from Phase 2.5 build errors.

### Don't return `some ViewModifier` from switch branches

Each `some ViewModifier` return is a **different opaque type** -- switching between them causes "mismatching types" errors. Resolve to concrete values (e.g., `Color`) and apply inline instead.

### ViewModifier.body must be `func`, not `var`

The `ViewModifier` protocol requires `func body(content: Content) -> some View`. Using `var` causes "Expected declaration" error.

---

## Code Review Checklist

- [ ] No force unwraps
- [ ] Views decomposed (body under 40 lines)
- [ ] `#Preview` present for every view
- [ ] `@Observable` used (not `ObservableObject`)
- [ ] `@MainActor` on ViewModels that drive UI
- [ ] `Sendable` on types crossing actor boundaries
- [ ] Error handling covers network failure
- [ ] No hardcoded API keys or URLs
- [ ] Accessibility labels on interactive elements
- [ ] No memory leaks (check `[weak self]` in closures)
- [ ] `LazyVStack` / `List` for long collections
- [ ] No heavy computation in `View.body`
