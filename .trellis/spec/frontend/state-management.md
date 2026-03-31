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

**Injection:** Use `@State` for local ownership, `@Environment(Type.self)` for shared across views. See [hook-guidelines.md](./hook-guidelines.md) for the @State vs @Environment decision tree.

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
}

// In views:
@Query(sort: \Course.name) var courses: [Course]
@Environment(\.modelContext) var context
```

> See [quality-guidelines.md](./quality-guidelines.md) for Common Mistakes.
