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

Every service has a protocol. Create a mock for each protocol in the test target:

```swift
struct MockAIService: AIServiceProtocol {
    var mockResponse: String = "Mock response"
    var shouldThrow: Error?

    func sendChat(_ messages: [ChatMessage]) async throws -> String {
        if let error = shouldThrow { throw error }
        return mockResponse
    }

    func streamChat(_ messages: [ChatMessage]) -> AsyncThrowingStream<String, Error> {
        AsyncThrowingStream { continuation in
            if let error = shouldThrow {
                continuation.finish(throwing: error)
                return
            }
            continuation.yield(mockResponse)
            continuation.finish()
        }
    }
}
```

---

## Testing SwiftData with In-Memory Containers

Always use `isStoredInMemoryOnly: true` in tests and previews:

```swift
@MainActor
struct TestModelContainer {
    let container: ModelContainer

    init() throws {
        let schema = Schema([Course.self, ScheduleItem.self, Semester.self])
        let config = ModelConfiguration(isStoredInMemoryOnly: true)
        self.container = try ModelContainer(for: schema, configurations: [config])
    }

    var context: ModelContext { container.mainContext }
}
```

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
