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

Add `.swiftlint.yml` to project root:

```yaml
disabled_rules:
  - trailing_whitespace
  - line_length

opt_in_rules:
  - force_unwrapping
  - empty_count
  - closure_spacing
  - first_where
  - sorted_imports

excluded:
  - .trellis
  - .build
  - DerivedData

identifier_name:
  min_length:
    error: 2
  excluded:
    - id
    - url
    - api

type_name:
  min_length: 3
```

---

## SwiftUI Performance

### Use Lazy Containers for Long Lists

```swift
// BAD: Eagerly loads all items
ScrollView {
    VStack {
        ForEach(courses) { course in
            CourseRow(course: course)  // ALL rendered at once
        }
    }
}

// GOOD: Lazy loading for long lists
List(courses) { course in
    CourseRow(course: course)
}

// GOOD: For custom layouts
ScrollView {
    LazyVStack {
        ForEach(scheduleItems) { item in
            ScheduleItemCard(item: item)
        }
    }
}
```

### Avoid Heavy Computation in body

```swift
// BAD: Computation runs on every re-render
var body: some View {
    let sorted = items.sorted { $0.date < $1.date }
    List(sorted) { ... }
}

// GOOD: Use @Query with sort descriptor
@Query(sort: \ScheduleItem.date) private var items: [ScheduleItem]

// GOOD: Compute once in ViewModel
@Observable
final class ScheduleViewModel {
    private(set) var sortedItems: [ScheduleItem] = []

    func loadItems() async {
        sortedItems = fetchItems().sorted { $0.date < $1.date }
    }
}
```

### Use Equatable for Complex Views

```swift
struct CourseRow: View, Equatable {
    let course: Course

    static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.course.id == rhs.course.id &&
        lhs.course.name == rhs.course.name
    }

    var body: some View {
        // SwiftUI skips re-rendering if equatable check passes
    }
}

// Usage
CourseRow(course: course)
    .equatable()
```

---

## Memory Management

### Rules

1. ViewModels marked `@Observable final class` should be `@MainActor`
2. Use `[weak self]` in long-lived closures (timers, NotificationCenter observers)
3. Avoid retain cycles: View -> ViewModel -> Service -> View (should not happen)
4. Cancel Tasks on view disappearance to prevent memory leaks

```swift
// GOOD: [weak self] in long-lived closures
NotificationCenter.default.addObserver(
    forName: .NSCalendarDayChanged,
    object: nil,
    queue: .main
) { [weak self] notification in
    self?.refreshSchedule()
}

// GOOD: Task cancellation on view disappear
.task(id: selectedDate) {
    await viewModel.loadSchedule(for: selectedDate)
    // Auto-cancelled when selectedDate changes or view disappears
}

// BAD: Strong reference cycle
class BadViewModel {
    var onUpdate: (() -> Void)?

    func setup() {
        onUpdate = {       // Captures self strongly
            self.refresh() // Cycle: self -> onUpdate -> self
        }
    }
}

// GOOD: Break the cycle
class GoodViewModel {
    var onUpdate: (() -> Void)?

    func setup() {
        onUpdate = { [weak self] in
            self?.refresh()
        }
    }
}
```

---

## Testing Strategy

### Test Pyramid

```text
         /  UI Tests  \           Few, slow, end-to-end
        / Integration   \         Some, test service + model
       /   Unit Tests    \        Many, fast, ViewModel logic
```

### Unit Tests (Swift Testing Framework preferred)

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

    @Test("Filter courses by search text")
    func filterCourses() {
        let viewModel = CourseViewModel.preview
        viewModel.searchText = "Math"

        let filtered = viewModel.filteredCourses
        #expect(filtered.allSatisfy { $0.name.contains("Math") })
    }

    @Test("Form validation rejects empty name")
    func formValidation() {
        let viewModel = CourseFormViewModel()
        viewModel.name = ""

        #expect(viewModel.isValid == false)
    }
}
```

### XCTest (also acceptable)

```swift
import XCTest
@testable import Curriculum_aki

final class SSEParserTests: XCTestCase {
    func testParseValidSSEStream() throws {
        let rawData = "data: {\"content\": \"Hello\"}\n\n"
        let parser = SSEParser()
        let results = parser.parse(rawData)

        XCTAssertEqual(results.count, 1)
        XCTAssertEqual(results.first?.content, "Hello")
    }
}
```

### Test Conventions

| Convention | Rule |
| --- | --- |
| Test file location | `Curriculum-akiTests/{Category}/` |
| Test file naming | `{TypeName}Tests.swift` |
| Test method naming | Descriptive: `testFilterCoursesBySearchText()` |
| Use `@testable import` | Access internal types in test target |
| In-memory ModelContext | `ModelConfiguration(isStoredInMemoryOnly: true)` |

### In-Memory SwiftData for Tests

```swift
@MainActor
func makeTestContainer() -> ModelContainer {
    let schema = Schema([Course.self, ScheduleItem.self])
    let config = ModelConfiguration(isStoredInMemoryOnly: true)
    return try! ModelContainer(for: schema, configurations: [config])
}
```

---

## #Preview for Rapid Iteration

Always add previews. They serve as visual documentation and catch layout regressions.

```swift
// Basic preview
#Preview {
    ScheduleView()
}

// Preview with mock data
#Preview("Loaded Schedule") {
    ScheduleView()
        .modelContainer(SchedulePreview.container)
        .environment(ScheduleViewModel.preview)
}

// Preview for specific states
#Preview("Empty") {
    CourseListView()
        .environment(CourseViewModel.emptyPreview)
}

#Preview("Error State") {
    CourseListView()
        .environment(CourseViewModel.errorPreview)
}

// Preview with Dynamic Type
#Preview("Dynamic Type - XXXL") {
    CourseListView()
        .environment(\.dynamicTypeSize, .xxxLarge)
}
```

---

## Accessibility

### Checklist

For every interactive view:

- VoiceOver: All controls have meaningful labels
- Dynamic Type: Layout works at extra large text sizes
- Contrast: Text meets WCAG AA (4.5:1 for normal text)
- Touch targets: Minimum 44x44 pt
- Color independence: Information is not conveyed by color alone

### VoiceOver Labels

```swift
// GOOD
ScheduleItemCard(item: item)
    .accessibilityElement(children: .ignore)
    .accessibilityLabel("\(item.course.name), \(item.room ?? "no room")")
    .accessibilityHint("Double tap to view details")
    .accessibilityAddTraits(.isButton)

// BAD: No accessibility
Image(systemName: "plus")
    .onTapGesture { addItem() }
    // VoiceOver reads nothing meaningful
```

---

## Xcode Build Pitfalls

> Lessons learned from Phase 1 build issues.

### ModelContainer with Migration Plan

The `.modelContainer(for:migrationPlan:)` view modifier does **not** exist.
When using `SchemaMigrationPlan`, create the container manually:

```swift
// BAD: Compilation error — no such overload
.modelContainer(for: [Course.self], migrationPlan: Plan.self)

// BAD: Also fails — can't pass plan type as model type
.modelContainer(for: Plan.self)

// GOOD: Manual init
let container = try ModelContainer(
    for: Course.self, ScheduleItem.self,
    migrationPlan: CurriculumMigrationPlan.self
)
// Then: .modelContainer(container)
```

### No .gitkeep in Source Directories

`PBXFileSystemSynchronizedRootGroup` includes ALL files in the build output.
`.gitkeep` files cause `Multiple commands produce` errors. Don't use them.

### CoreData First-Run Warnings

Verbose CoreData `error:` logs on first simulator launch are normal — SwiftData
auto-creates the Application Support directory. These only appear once.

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
