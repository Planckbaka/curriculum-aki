# Quality Guidelines (Services & Data)

> Testing, concurrency safety, and code quality for the data/service layer.

---

## Testing with Swift Testing

Use the Swift Testing framework (not XCTest) for all new tests:

```swift
import Testing
import SwiftData
@testable import Curriculum_aki

@Suite("Conflict Detection")
struct ConflictDetectorTests {

    @Test("Same time slot different courses should conflict")
    func detectsTimeOverlap() {
        let item1 = ScheduleItem(weekday: 2, startHour: 14, endHour: 16)
        let item2 = ScheduleItem(weekday: 2, startHour: 15, endHour: 17)
        #expect(ConflictDetector.hasConflict(item1, item2, currentWeek: 1))
    }

    @Test("Different weekdays should not conflict")
    func noConflictDifferentDays() {
        let item1 = ScheduleItem(weekday: 2, startHour: 14, endHour: 16)
        let item2 = ScheduleItem(weekday: 4, startHour: 14, endHour: 16)
        #expect(!ConflictDetector.hasConflict(item1, item2, currentWeek: 1))
    }
}
```

---

## Protocol-Based Mocking

Every service has a protocol. Create a mock for each protocol in the test target.
Use the domain error type (e.g., `AIServiceError?`) instead of `Error?` for type-safe error simulation:

```swift
struct MockAIService: AIServiceProtocol {
    var mockResponse: String = "Mock AI response"
    var shouldThrow: AIServiceError?

    func sendChat(messages: [ChatMessage], model: String) async throws -> String {
        if let error = shouldThrow { throw error }
        return mockResponse
    }

    func streamChat(messages: [ChatMessage], model: String) -> AsyncThrowingStream<String, any Error> {
        AsyncThrowingStream { continuation in
            if let error = shouldThrow {
                continuation.finish(throwing: error)
                return
            }
            // Simulate streaming by yielding character by character
            for char in mockResponse {
                continuation.yield(String(char))
            }
            continuation.finish()
        }
    }
}
```

### Gotcha: Mock signatures must match protocol exactly

The `AIServiceProtocol` methods take `messages:` and `model:` parameters. Mock implementations must match these signatures exactly or the compiler will not recognize protocol conformance.

---

## Testing SwiftData with In-Memory Containers

Always use `isStoredInMemoryOnly: true` in tests and previews. The schema must include **all** model types used by the app:

```swift
@MainActor
struct TestModelContainer {
    let container: ModelContainer

    init() throws {
        let schema = Schema([
            Course.self, ScheduleItem.self, Semester.self,
            AIConversation.self, AIChatMessage.self, Exam.self,
        ])
        let config = ModelConfiguration(isStoredInMemoryOnly: true)
        self.container = try ModelContainer(for: schema, configurations: [config])
    }

    var context: ModelContext { container.mainContext }

    // Factory methods for common test data
    @discardableResult
    func createCourse(name: String = "Test Course", ...) -> Course { ... }
    @discardableResult
    func createScheduleItem(weekday: Int = 1, ...) -> ScheduleItem { ... }
    @discardableResult
    func createSemester(name: String = "Test Semester", ...) -> Semester { ... }
}
```

### Gotcha: Schema must include ALL model types

If you add a new `@Model` type but forget to add it to the `TestModelContainer` schema, tests that reference the missing type will crash at runtime with a SwiftData schema mismatch error.

For HTTP-level mocking, use `MockURLProtocol` subclass to intercept `URLSession` traffic.

---

## Concurrency Safety (Swift 6)

- **`@MainActor` on ViewModels** -- `@MainActor @Observable class ScheduleViewModel`
- **`Sendable` on cross-actor types** -- `struct ChatMessage: Sendable`
- **`actor` for shared mutable state** -- `actor DataCache { ... }`
- **No global mutable state** -- Use dependency injection instead of singletons
- **`nonisolated` for pure functions** -- `nonisolated func computeHash() -> String`
- **All error enums must be `Sendable`** -- `enum AIServiceError: Error, Sendable { ... }`

---

## Code Coverage Targets

| Layer              | Min Coverage | Priority |
|--------------------|-------------|----------|
| Models             | 80%         | High     |
| Services (AI, etc) | 70%         | High     |
| ViewModels         | 60%         | Medium   |
| Conflict Detection | 90%         | Critical |
| SSE Parser         | 90%         | Critical |
| Views              | UI tests    | Low      |

---

## Code Review Checklist

- [ ] Service is defined as a protocol + concrete type
- [ ] Errors use typed enums with `LocalizedError`
- [ ] No `print()` statements in production code
- [ ] No API keys or secrets logged
- [ ] Mutable state is protected by an actor
- [ ] Public types conform to `Sendable`
- [ ] Unit tests cover success and error paths
- [ ] SwiftData tests use in-memory containers
- [ ] No `try!`, unlogged `try?`, or empty `catch` blocks

---

See [frontend/quality-guidelines.md](../frontend/quality-guidelines.md) for complete forbidden patterns.
