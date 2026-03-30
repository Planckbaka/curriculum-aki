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
import Foundation
import Observation
import SwiftData

@MainActor
@Observable
final class ScheduleViewModel {
    // MARK: - Published State
    private(set) var courses: [Course] = []
    private(set) var isLoading = false
    private(set) var errorMessage: String?

    // MARK: - Dependencies
    private let aiService: AIServiceProtocol
    private let modelContext: ModelContext

    // MARK: - Initialization
    init(aiService: AIServiceProtocol, modelContext: ModelContext) {
        self.aiService = aiService
        self.modelContext = modelContext
    }

    // MARK: - Intent Methods (called by views)
    func loadCourses() async {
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

    func deleteCourse(_ course: Course) {
        modelContext.delete(course)
        courses.removeAll { $0.id == course.id }
    }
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

## Protocol-Based Dependency Injection

Define service protocols so ViewModels can be tested with mocks:

```swift
// Services/AIService.swift -- Protocol
protocol AIServiceProtocol: Sendable {
    func sendChat(_ messages: [ChatMessage]) async throws -> String
    func streamChat(_ messages: [ChatMessage]) -> AsyncThrowingStream<String, Error>
}

// Services/AIService.swift -- Concrete implementation
struct AIService: AIServiceProtocol {
    private let apiKey: String
    private let baseURL: URL

    func sendChat(_ messages: [ChatMessage]) async throws -> String {
        // Real HTTP implementation
    }

    func streamChat(_ messages: [ChatMessage]) -> AsyncThrowingStream<String, Error> {
        // SSE streaming implementation
    }
}

// Tests/MockAIService.swift
struct MockAIService: AIServiceProtocol {
    var chatResult: String = "Mock response"

    func sendChat(_ messages: [ChatMessage]) async throws -> String {
        chatResult
    }

    func streamChat(_ messages: [ChatMessage]) -> AsyncThrowingStream<String, Error> {
        AsyncThrowingStream { continuation in
            continuation.yield("Mock ")
            continuation.yield("stream")
            continuation.finish()
        }
    }
}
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
            messages.append(ChatMessage(role: .assistant, content: responseText))
        } catch is CancellationError {
            // Silently ignore cancellation
        } catch {
            self.error = error
        }

        isStreaming = false
    }
}
```

### Retry with Exponential Backoff

For AI API calls that may return 429/500/529 errors:

```swift
func withRetry<T>(
    maxAttempts: Int = 3,
    baseDelay: TimeInterval = 1.0,
    operation: () async throws -> T
) async throws -> T {
    var lastError: Error?
    for attempt in 0..<maxAttempts {
        do {
            return try await operation()
        } catch let error as AIServiceError {
            if !error.isRetryable { throw error }
            lastError = error
            let delay = baseDelay * pow(2.0, Double(attempt))
            try await Task.sleep(for: .seconds(delay))
        }
    }
    throw lastError!
}
```

---

## Cancellation Management

### Task cancellation in ViewModels

```swift
@MainActor
@Observable
final class ScheduleViewModel {
    private var loadTask: Task<Void, Never>?

    func loadSchedule(for date: Date) {
        // Cancel previous load if user scrolls to a new week quickly
        loadTask?.cancel()

        loadTask = Task {
            isLoading = true
            defer { isLoading = false }

            do {
                try Task.checkCancellation()
                let items = try await fetchItems(for: date)
                try Task.checkCancellation()
                scheduleItems = items
            } catch is CancellationError {
                // Silently ignore cancelled tasks
            } catch {
                errorMessage = error.localizedDescription
            }
        }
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

Provide static preview instances for use in #Preview blocks:

```swift
extension ScheduleViewModel {
    static var preview: ScheduleViewModel {
        let vm = ScheduleViewModel(
            aiService: MockAIService(),
            modelContext: previewModelContext
        )
        vm.courses = Course.samples
        return vm
    }

    static var emptyPreview: ScheduleViewModel {
        ScheduleViewModel(
            aiService: MockAIService(),
            modelContext: previewModelContext
        )
    }

    static var errorPreview: ScheduleViewModel {
        let vm = ScheduleViewModel(
            aiService: MockAIService(),
            modelContext: previewModelContext
        )
        vm.errorMessage = "Failed to load courses"
        return vm
    }
}
```

---

## Actor Isolation (Swift 6)

Swift 6 enforces strict concurrency:

```swift
// ViewModels driving UI must be @MainActor
@MainActor
@Observable
final class ScheduleViewModel {
    var courses: [Course] = []

    func loadCourses() async {
        // Already on MainActor -- safe to update UI properties
        let result = await aiService.sendChat(/* ... */)
        courses = result
    }
}

// Services doing network I/O should NOT be @MainActor
struct AIService: AIServiceProtocol {
    func streamChat(_ messages: [ChatMessage]) -> AsyncThrowingStream<String, Error> {
        // Runs on cooperative thread pool
    }
}
```

---

## Common Mistakes

| Mistake | Fix |
|---------|-----|
| `@StateObject` with `@Observable` | Use `@State` -- `@StateObject` is for `ObservableObject` |
| `@EnvironmentObject` with `@Observable` | Use `@Environment(Type.self)` |
| `@Published` in `@Observable` | Not needed -- `@Observable` tracks all properties automatically |
| ViewModel importing SwiftUI | ViewModels must stay framework-independent |
| Singleton ViewModels | Use @Environment injection instead |
| Missing `@MainActor` on ViewModel | Add `@MainActor` to ViewModels that drive UI |
| Blocking async calls on main thread | Use `async/await`, never synchronous URLSession |
| Ignoring Task cancellation | Check `Task.checkCancellation()` in loops |

---

## Forbidden Patterns

- **ObservableObject** -- Do NOT use in new iOS 17+ code; use @Observable instead
- **@Published** -- Do NOT use in new code; @Observable tracks changes automatically
- **@StateObject / @ObservedObject / @EnvironmentObject** -- Legacy patterns for ObservableObject
- **ViewModel importing SwiftUI** -- ViewModels must stay framework-independent
- **Singleton ViewModels** -- Use @Environment injection instead of `static let shared`
- **Blocking async calls** -- Never use synchronous URLSession; always use async/await
- **Task.detached without reason** -- Use `Task { }` for structured concurrency
