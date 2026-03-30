# State Management (SwiftUI + Swift 6)

> How state is managed in the iOS Curriculum App using Observation framework and SwiftData.

## State Categories

| Category | Mechanism | Scope |
|----------|----------|-------|
| View-local UI state | `@State` | Single view lifecycle |
| Shared business state | `@Observable` + `@Environment` | App-wide |
| Two-way parent-child binding | `@Binding` | Parent ↔ Child |
| Persisted data | SwiftData `@Model` + `@Query` | Persistent |
| AI streaming state | `@Observable` ViewModel | Feature-scoped |

## @State — View-Local State

Use for simple values owned by a single view:

```swift
struct CourseEditView: View {
    @State private var name = ""
    @State private var selectedColor: Color = .blue
    @State private var isPresentingConfirmation = false
}
```

**Rules:**
- Always `private`
- Only for value types (String, Int, Bool, Enum, struct)
- Never pass `@State` across views — use `@Binding` instead

## @Observable — Shared State (ViewModels)

Use the Observation framework (iOS 17+) for ViewModels:

```swift
@Observable
class ScheduleViewModel {
    var courses: [Course] = []
    var selectedWeek: Int = 1
    var isLoading = false

    func loadCourses(context: ModelContext) {
        // Business logic here
    }
}
```

**Inject via @Environment:**

```swift
// In App:
@State private var scheduleVM = ScheduleViewModel()

ContentView()
    .environment(scheduleVM)

// In any child view:
@Environment(ScheduleViewModel.self) var scheduleVM
```

**Inject via @State for local ownership:**

```swift
struct ScheduleView: View {
    @State private var viewModel = ScheduleViewModel()
}
```

## @Binding — Two-Way Connection

Use when a child view needs to read AND write a parent's state:

```swift
struct WeekSelector: View {
    @Binding var selectedWeek: Int

    var body: some View {
        Picker("周次", selection: $selectedWeek) {
            ForEach(1...20, id: \.self) { week in
                Text("第\(week)周").tag(week)
            }
        }
    }
}
```

## @Bindable — Creating Bindings from @Observable

Use `@Bindable` when you need `$` syntax (bindings) from an `@Observable`:

```swift
struct CourseEditView: View {
    @Bindable var course: Course  // Course is @Observable

    var body: some View {
        TextField("课程名", text: $course.name)  // $ works via @Bindable
        // Use Color(hex: course.colorHex) for display
    }
}
```

## SwiftData — Persisted State

```swift
@Model
class Course {
    var id: UUID
    var name: String
    var colorHex: String
    var scheduleItems: [ScheduleItem]

    init(name: String, colorHex: String = "#4A90D9") {
        self.id = UUID()
        self.name = name
        self.colorHex = colorHex
        self.scheduleItems = []
    }
}

// In views:
@Query(sort: \Course.name) var courses: [Course]
@Environment(\.modelContext) var context

// Fetch with predicate:
@Query(filter: #Predicate<Course> { $0.colorHex == "#4A90D9" },
       sort: \Course.name)
var blueCourses: [Course]
```

## AI Streaming State Pattern

For SSE streaming (AI responses):

```swift
@Observable
class AIScheduleViewModel {
    var inputText = ""
    var responseText = ""
    var isStreaming = false
    var error: Error?

    func parseCourseFromNaturalLanguage() async {
        isStreaming = true
        defer { isStreaming = false }

        do {
            for try await chunk in aiService.streamChat(inputText) {
                responseText += chunk
            }
        } catch {
            self.error = error
        }
    }
}
```

## Common Mistakes

| Mistake | Fix |
|---------|-----|
| `@StateObject` with `@Observable` | Use `@State` — `@StateObject` is for `ObservableObject` |
| `@EnvironmentObject` with `@Observable` | Use `@Environment(Type.self)` |
| `@Published` in `@Observable` | Not needed — `@Observable` tracks all properties automatically |
| Creating `@Observable` in `body` | Create in `@State` or inject via `@Environment` |
| Sharing `@State` across views | Use `@Binding` or `@Environment` |
