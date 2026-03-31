# View Guidelines (SwiftUI)

> How SwiftUI views are built, decomposed, and styled in this project.

## View Decomposition

**Rule: A view body should be readable without scrolling (~30-40 lines max).**

Extract a subview when:
- A section has its own state
- A visual block is reused elsewhere
- The body exceeds 40 lines
- A section handles a distinct concern

```swift
// GOOD: Decomposed
struct ScheduleView: View {
    @State private var viewModel = ScheduleViewModel()

    var body: some View {
        VStack(spacing: 0) {
            ScheduleHeaderView(semester: viewModel.currentSemester)
            WeekSelectorView(selectedWeek: $viewModel.selectedWeek)
            WeeklyGridView(courses: viewModel.weekCourses)
        }
    }
}
```

## View File Structure

Standard order inside a view file:

```swift
import SwiftUI
import SwiftData

struct CourseEditView: View {
    // MARK: - Properties
    @Environment(\.modelContext) private var modelContext
    @State private var name = ""
    @State private var instructor = ""

    // MARK: - Body
    var body: some View {
        NavigationStack {
            Form { /* fields */ }
        }
    }

    // MARK: - Private Helpers
    private func save() { /* ... */ }
}

// MARK: - Preview
#Preview("Course Edit") {
    CourseEditView()
}
```

> See [state-management.md](./state-management.md) for Property Wrapper Decision Matrix.

Chain modifiers in this order (platform convention):

```swift
Text(course.name)
    .font(.headline)           // Typography first
    .foregroundStyle(.primary) // Color
    .padding(.horizontal, 12)  // Spacing
    .background(course.color)  // Background
    .clipShape(RoundedRectangle(cornerRadius: 8)) // Shape
    .accessibilityLabel(course.name)  // Accessibility last
```

## Navigation

Use `NavigationStack` (never the deprecated `NavigationView`). Use path-based navigation for complex flows, `.sheet(item:)` for modals.

## Accessibility

Every interactive element must have:

```swift
Button(action: addCourse) {
    Image(systemName: "plus")
}
.accessibilityLabel("添加课程")
.accessibilityHint("点击添加新课程")
```

> See [quality-guidelines.md](./quality-guidelines.md) for Common Mistakes.
