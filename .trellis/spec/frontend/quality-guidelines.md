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

A `.swiftlint.yml` exists at project root. Key configuration:

- **Opt-in rules**: `force_unwrapping`, `empty_count`, `closure_spacing`, `first_where`, `sorted_imports`, plus 20+ additional rules (`explicit_init`, `overridden_super_call`, `unused_import`, `redundant_type_annotation`, etc.)
- **Analyzer rules**: `explicit_self`, `unused_import`, `unused_declaration`
- **Custom rules**:
  - `view_body_length`: Warns if a View body exceeds 40 lines
  - `no_print_statements`: Warns on `print()` calls (use `Logger` instead)
  - `no_singleton_pattern`: Warns on `static let shared` (use DI)
- **Thresholds**: `function_body_length` warning at 40, `type_body_length` warning at 200, `file_length` warning at 400
- **Excluded**: `.trellis`, `.build`, `DerivedData`, `Pods`, `Curriculum-aki.xcodeproj`, `.agent-log`
- **Build Phase**: SwiftLint runs automatically in Xcode Build Phase (script checks for swiftlint binary)

Run SwiftLint before commits. If SwiftLint is not installed, the build phase emits a warning but does not fail the build.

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

## Property Wrapper Pitfalls

> Lessons from Phase 4 build errors.

### Never declare the same property name with two property wrappers

Swift does not allow two property wrappers with the same name in the same scope. This produces "Invalid redeclaration" errors:

```swift
// BAD — duplicate property name
@State private var selectedTab: Int = 0
@AppStorage("selectedTab") private var selectedTab: Int = 0  // ❌ Invalid redeclaration

// GOOD — use only one wrapper
@AppStorage("selectedTab") private var selectedTab: Int = 0  // ✅ Persists across launches
```

### Don't mix `GENERATE_INFOPLIST_FILE = YES` with a custom Info.plist

When `GENERATE_INFOPLIST_FILE = YES` is set AND a custom `Info.plist` exists in the target's source directory, Xcode produces "Multiple commands produce Info.plist" errors — one from auto-generation and one from the file copy.

**Fix:** Remove `INFOPLIST_FILE` from build settings and move custom keys to `INFOPLIST_KEY_*` build settings, then delete the custom `Info.plist` file.

```ruby
# GOOD — let Xcode auto-generate
GENERATE_INFOPLIST_FILE = YES;
INFOPLIST_KEY_NSSupportsLiveActivities = YES;
# (no INFOPLIST_FILE setting, no Info.plist file)
```

### ActivityAttributes.ContentState must be `Hashable`

`ActivityAttributes` requires its `ContentState` to conform to `Hashable` (not just `Codable`):

```swift
// BAD
struct ContentState: Codable, Sendable { ... }  // ❌ Missing Hashable

// GOOD
struct ContentState: Codable, Hashable, Sendable { ... }  // ✅
```

### Always cancel previous streaming Task before starting a new one

When a ViewModel manages streaming AI responses, starting a new stream without canceling the previous one causes concurrent writes to the same state:

```swift
// BAD — concurrent streams writing to same responseText
func sendMessage() {
    responseText = ""
    streamTask = Task { ... }  // ❌ Previous stream still running

// GOOD — cancel first
func sendMessage() {
    stopStreaming()            // ✅ Cancel any in-flight stream
    responseText = ""
    streamTask = Task { ... }
```

---

## Swift Concurrency Pitfalls

> Lessons from Phase 3 (AI Service Layer) build errors.

### Actors cannot access `@MainActor`-isolated static properties

`Logger.ai` and `AppConstants.subsystem` may be inferred as `@MainActor` in Swift 6 strict concurrency. From an `actor` (non-MainActor), accessing them causes "Main actor-isolated static property can not be referenced on a nonisolated actor instance".

**Fix:** Create a local logger instance with inline string literals:

```swift
// BAD — cross-actor reference
actor MyService {
    Logger.ai.error("...")           // ❌ MainActor isolated
    let sub = AppConstants.subsystem  // ❌ MainActor isolated
}

// GOOD — local instance, no cross-actor issue
actor MyService {
    private let logger = Logger(subsystem: "linmeiq.Curriculum-aki", category: "MyService")
    logger.error("...")              // ✅ Same actor
}
```

### `@Observable` properties need explicit `self` in closures

The `@Observable` macro wraps property accessors in closures. Using `someProperty` inside string interpolation within a method may trigger "Reference to property requires explicit use of 'self' to make capture semantics explicit".

**Fix:** Capture into a local variable first:

```swift
// BAD
Logger.ai.info("Saved: model=\(selectedModel.rawValue)")

// GOOD
let model = selectedModel.rawValue
Logger.ai.info("Saved: model=\(model)")
```

### `yield` is not available inside `AsyncThrowingStream` closures

`yield` keyword for `AsyncThrowingStream` requires the coroutine-based initializer which may not be available. Use the continuation-based approach instead:

```swift
// BAD — yield not recognized
func streamChat(...) -> AsyncThrowingStream<String, Error> {
    AsyncThrowingStream {
        yield content  // ❌ Compile error
    }
}

// GOOD — continuation-based
func streamChat(...) -> AsyncThrowingStream<String, Error> {
    AsyncThrowingStream { continuation in
        Task {
            // ...
            continuation.yield(content)  // ✅
            continuation.finish()
        }
        continuation.onTermination = { _ in task.cancel() }
    }
}
```

### Use `let` for non-mutating request variables

`URLRequest` created via a builder method should be `let`, not `var`. The compiler warns: "Variable was never mutated; consider changing to 'let' constant".

```swift
// BAD
var request = try buildRequest(...)

// GOOD
let request = try buildRequest(...)
```

### Avoid force-unwrap on loop-exit values

When a `for` loop always executes at least once (e.g., `for attempt in 0..<maxAttempts`), the compiler still types the trailing `throw lastError!` as force-unwrap on non-optional. Use optional with `??` fallback:

```swift
// BAD
var lastError: any Error
for attempt in 0..<maxAttempts { ... }
throw lastError!  // ❌ Cannot force unwrap non-optional

// GOOD
var lastError: AIServiceError?
for attempt in 0..<maxAttempts { ... }
throw lastError ?? .serverError  // ✅
```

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
