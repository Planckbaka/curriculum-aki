# ViewModel & Reusable Logic Patterns

> How ViewModels and reusable logic are structured in this project.
> (Note: This file covers ViewModel patterns -- the iOS equivalent of "hooks" in web development.)

---

## Overview

This project uses **@Observable (Observation framework, iOS 26+)** for ViewModels.
ViewModels are responsible for:

1. **State management** -- Holding the data that views render
2. **Business logic** -- Filtering, sorting, validation, conflict detection
3. **Service coordination** -- Calling APIs (Zhipu AI), saving to SwiftData

ViewModels do NOT import SwiftUI. They are plain Swift classes observed by the Observation framework.

---

## @Observable Class Patterns

### Basic ViewModel Structure

```swift
@MainActor
@Observable
final class ScheduleViewModel {
    private(set) var courses: [Course] = []
    private(set) var isLoading = false
    private(set) var errorMessage: String?

    private let aiService: AIServiceProtocol
    private let modelContext: ModelContext

    init(aiService: AIServiceProtocol, modelContext: ModelContext) {
        self.aiService = aiService
        self.modelContext = modelContext
    }

    func loadCourses() async { /* fetch and update state */ }
    func deleteCourse(_ course: Course) { /* remove from context and array */ }
}
```

### Key Convention: `private(set)` for collections

ViewModel state that views should read but not mutate directly uses `private(set)`:

```swift
private(set) var courses: [Course] = []       // View reads, ViewModel writes
private(set) var isLoading = false             // View reads, ViewModel writes
var searchText = ""                            // View writes directly (via @Bindable)
```

---

## ViewModel Responsibility Boundaries

### What belongs in a ViewModel

| Responsibility | Example |
| --- | --- |
| Data transformation | `filteredCourses`, `coursesForWeek(n)` |
| Async operations | `loadCourses()`, `generateSummary()` |
| Validation | `isFormValid`, `hasTimeConflict()` |
| State tracking | `isLoading`, `errorMessage`, `isStreaming` |
| Service coordination | `aiService.streamChat()`, `modelContext.save()` |

### What does NOT belong in a ViewModel

| Anti-pattern | Correct Location |
| --- | --- |
| SwiftUI view modifiers | View body |
| Layout logic (spacing, padding) | View body |
| Color / font constants | View or theme utility |
| `import SwiftUI` | ViewModel must never import SwiftUI |

---

## @State (owns lifecycle) vs @Environment (injected)

### @State -- View owns the ViewModel lifecycle

Use when the ViewModel is only used by one view hierarchy and created locally:

```swift
struct CourseEditView: View {
    @State private var viewModel = CourseFormViewModel()

    var body: some View {
        Form {
            TextField("Course Name", text: $viewModel.name)
        }
    }
}
```

### @Environment -- ViewModel is injected and shared

Use when the ViewModel needs to be shared across multiple views or injected for testability:

```swift
// Inject at app root or parent view
@State private var scheduleVM = ScheduleViewModel(
    aiService: ZhipuAIService(),
    modelContext: modelContext
)

ContentView()
    .environment(scheduleVM)

// Consume in any child view
struct WeekView: View {
    @Environment(ScheduleViewModel.self) private var viewModel

    var body: some View {
        List(viewModel.courses) { course in
            Text(course.name)
        }
    }
}
```

### Decision Tree

```text
Is this ViewModel shared across multiple views?
  YES --> @Environment (inject at parent)
  NO  --> @State (owned by the view)

Is this ViewModel needed in tests with mock services?
  YES --> @Environment (inject mock via .environment())
  NO  --> @State is acceptable
```

---

## Async Operation Patterns

### Loading Pattern (standard CRUD)

```swift
func loadCourses() async {
    guard !isLoading else { return }  // Prevent duplicate loads
    isLoading = true
    defer { isLoading = false }

    do {
        let descriptor = FetchDescriptor<Course>(
            sortBy: [SortDescriptor(\.name)]
        )
        courses = try modelContext.fetch(descriptor)
        errorMessage = nil
    } catch {
        errorMessage = error.localizedDescription
    }
}
```

### Streaming Pattern (for AI chat responses)

```swift
@MainActor
@Observable
final class AIScheduleViewModel {
    var inputText = ""
    var responseText = ""
    var isStreaming = false
    var error: Error?

    func sendChat() async {
        let userMessage = ChatMessage(role: .user, content: inputText)
        messages.append(userMessage)
        responseText = ""
        isStreaming = true

        do {
            for try await chunk in aiService.streamChat(messages) {
                try Task.checkCancellation()
                responseText += chunk
            }
            // Capture value before string interpolation to avoid
            // "@Observable requires explicit self" error
            let response = responseText
            messages.append(ChatMessage(role: .assistant, content: response))
        } catch is CancellationError {
            // Silently ignore cancellation
        } catch {
            self.error = error
        }

        isStreaming = false
    }
}
```

> **Important:** When accessing `@Observable` properties inside closures or string interpolation,
> capture into a local variable first to avoid "requires explicit use of 'self'" errors.

---

## Cancellation Management

### Task cancellation in ViewModels

Store `Task` references and cancel previous work when new requests arrive:

```swift
private var loadTask: Task<Void, Never>?

func loadSchedule(for date: Date) {
    loadTask?.cancel()
    loadTask = Task {
        // ... fetch and check Task.checkCancellation()
    }
}
```

### SwiftUI .task auto-cancellation

SwiftUI's `.task` modifier automatically cancels when the view disappears:

```swift
.task {
    await viewModel.loadCourses()
    // Automatically cancelled if view disappears
}

.task(id: selectedWeek) {
    // Re-launches when selectedWeek changes, cancelling previous
    await viewModel.loadSchedule(for: selectedWeek)
}
```

---

## Preview Helpers

Provide static preview instances for use in `#Preview` blocks. Define `preview`, `emptyPreview`, and `errorPreview` static vars on each ViewModel, using `PreviewData` for mock data.

See [quality-guidelines.md](./quality-guidelines.md) for `#Preview` usage patterns.

---

## Actor Isolation (Swift 6)

- ViewModels driving UI: `@MainActor`
- Services doing network I/O: NOT `@MainActor` (run on cooperative thread pool)

---

> See [quality-guidelines.md](./quality-guidelines.md) for Common Mistakes and Forbidden Patterns.
