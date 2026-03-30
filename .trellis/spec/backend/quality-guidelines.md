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

    @Test("Odd/even weeks same slot should not conflict", .tags(.critical))
    func noConflictOddEvenWeeks() {
        let oddItem = ScheduleItem(weekday: 2, startHour: 14, endHour: 16, weekType: "odd")
        let evenItem = ScheduleItem(weekday: 2, startHour: 14, endHour: 16, weekType: "even")
        #expect(!ConflictDetector.hasConflict(oddItem, evenItem, currentWeek: 1))
    }
}
```

---

## Protocol-Based Mocking

Every service has a protocol. Create a mock for each protocol in the test target:

```swift
// Tests/Mocks/MockAIService.swift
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
            for char in mockResponse {
                continuation.yield(String(char))
            }
            continuation.finish()
        }
    }
}
```

Using mocks in tests:

```swift
@Suite("AI Schedule Parsing")
struct AIScheduleParsingTests {

    @Test("Parse natural language into course schedule")
    func parseNaturalLanguage() async throws {
        let mock = MockAIService(mockResponse: """
            {"name":"Advanced Math","weekday":2,"startHour":15,"endHour":17}
            """)
        let viewModel = AIScheduleViewModel(service: mock)
        viewModel.inputText = "Tuesday 3pm-5pm Advanced Math"
        try await viewModel.parseCourseFromNaturalLanguage()
        #expect(viewModel.parsedCourse?.name == "Advanced Math")
    }

    @Test("Handle API error gracefully")
    func handleAPIError() async {
        let mock = MockAIService(shouldThrow: AIServiceError.invalidAPIKey)
        let viewModel = AIScheduleViewModel(service: mock)

        await viewModel.generateSchedule(from: "test", context: [])
        #expect(viewModel.errorMessage != nil)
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

    var context: ModelContext {
        container.mainContext
    }
}

@Suite("Course CRUD")
struct CourseCRUDTests {

    @Test("Insert and fetch course")
    func insertAndFetch() throws {
        let testContainer = try TestModelContainer()
        let context = testContainer.context

        let course = Course(name: "Physics")
        context.insert(course)
        try context.save()

        let descriptor = FetchDescriptor<Course>()
        let courses = try context.fetch(descriptor)
        #expect(courses.count == 1)
        #expect(courses.first?.name == "Physics")
    }

    @Test("Cascade delete removes schedule items")
    func cascadeDelete() throws {
        let testContainer = try TestModelContainer()
        let context = testContainer.context

        let course = Course(name: "Chemistry")
        let item = ScheduleItem(dayOfWeek: 2, startTime: Date(), endTime: Date())
        item.course = course
        course.scheduleItems.append(item)
        context.insert(course)
        try context.save()

        context.delete(course)
        try context.save()

        let items = try context.fetch(FetchDescriptor<ScheduleItem>())
        #expect(items.isEmpty)
    }
}
```

---

## Network Testing with MockURLProtocol

Mock HTTP traffic using a custom `URLProtocol` subclass:

```swift
// Tests/Mocks/MockURLProtocol.swift
class MockURLProtocol: URLProtocol {
    static var mockResponse: (Data, HTTPURLResponse)?
    static var mockError: Error?

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        if let error = Self.mockError {
            client?.urlProtocol(self, didFailWithError: error)
        } else if let (data, response) = Self.mockResponse {
            client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
            client?.urlProtocol(self, didLoad: data)
        }
        client?.urlProtocolDidFinishLoading(self)
    }

    override func stopLoading() {}
}

// Usage in test:
@Suite("Zhipu AI Response Parsing")
struct ZhipuAIParsingTests {

    @Test("Parses successful JSON response")
    func parseSuccess() throws {
        let json = """
        {"choices": [{"message": {"content": "Schedule generated"}}]}
        """
        let data = json.data(using: .utf8)!
        let response = HTTPURLResponse(
            url: URL(string: "https://open.bigmodel.cn/api/paas/v4/chat/completions")!,
            statusCode: 200,
            httpVersion: nil,
            headerFields: nil
        )!

        MockURLProtocol.mockResponse = (data, response)
        // Create URLSession with MockURLProtocol, then test parsing
    }

    @Test("Maps 429 to rateLimited error")
    func rateLimitMapping() {
        let error = mapHTTPError(statusCode: 429)
        if case .rateLimited = error {
            // expected
        } else {
            Issue.record("Expected rateLimited, got \(error)")
        }
    }
}
```

---

## Concurrency Safety (Swift 6)

- **`@MainActor` on ViewModels** -- `@MainActor @Observable class ScheduleViewModel`
- **`Sendable` on cross-actor types** -- `struct ChatMessage: Sendable`
- **`actor` for shared mutable state** -- `actor DataCache { ... }`
- **No global mutable state** -- Use dependency injection instead of singletons.
- **`nonisolated` for pure functions** -- `nonisolated func computeHash() -> String`
- **All error enums must be `Sendable`** -- `enum AIServiceError: Error, Sendable { ... }`

---

## Performance Testing

```swift
@Suite("SSE Parser Performance")
struct SSEParserPerformanceTests {

    @Test("Parses 1000 SSE lines under 50ms")
    func parsePerformance() throws {
        let lines = (0..<1000).map { "data: {\"token\": \"word\($0)\"}" }

        let start = CFAbsoluteTimeGetCurrent()
        for line in lines {
            _ = SSEParser.parse(line: line)
        }
        let elapsed = (CFAbsoluteTimeGetCurrent() - start) * 1000

        #expect(elapsed < 50, "SSE parsing took \(elapsed)ms, expected < 50ms")
    }
}
```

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
- [ ] Network tests use `MockURLProtocol`, not live endpoints
- [ ] SwiftData tests use in-memory containers
- [ ] No `try!`, unlogged `try?`, or empty `catch` blocks

---

## FORBIDDEN Patterns

- **Using `XCTestCase` for new tests** -- Use Swift Testing (`@Test`, `#expect`).
- **Testing implementation details** -- Test behavior, not internal state.
- **Not mocking external services** -- Use protocol-based mocks for all I/O.
- **Using on-disk SwiftData in tests** -- Always use `isStoredInMemoryOnly: true`.
- **`sleep()` in tests** -- Use `Task.sleep` or Swift Testing expectations.
- **Shared mutable test state** -- Each test must be independent.
- **Ignoring strict-concurrency warnings** -- Fix all concurrency warnings.
- **Flaky async tests without timeouts** -- Use Swift Testing timeout traits.
- **`@MainActor` on test structs that do not need it** -- Only annotate when testing UI code.
