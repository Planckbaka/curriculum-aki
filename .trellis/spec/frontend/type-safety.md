# Type Safety (Swift)

> Swift type system conventions for the iOS Curriculum App.

## Naming Conventions

| Category | Convention | Example |
|----------|-----------|---------|
| Types (class, struct, enum) | UpperCamelCase | `Course`, `ScheduleItem`, `WeekType` |
| Functions, variables | lowerCamelCase | `fetchCourses()`, `selectedWeek` |
| Booleans | read as assertion | `isEmpty`, `hasConflict`, `canSave` |
| Protocols (capability) | -able, -ible | `Fetchable`, `Cacheable` |
| Protocols (identity) | Noun | `Collection`, `ScheduleProvider` |
| Abbreviations | Treat as words (except URL, ID, API) | `urlRequest`, `itemId`, `apiClient` |

## Enums — Prefer for Finite States

Use enums for anything with a fixed set of values:

```swift
enum WeekType: String, Codable, CaseIterable {
    case all = "all"        // 每周
    case odd = "odd"        // 单周
    case even = "even"      // 双周

    var displayName: String {
        switch self {
        case .all: "每周"
        case .odd: "单周"
        case .even: "双周"
        }
    }
}

enum Weekday: Int, Codable, CaseIterable, Sendable {
    case monday = 1, tuesday, wednesday, thursday, friday, saturday, sunday

    var displayName: String {
        switch self {
        case .monday: "周一"
        case .tuesday: "周二"
        case .wednesday: "周三"
        case .thursday: "周四"
        case .friday: "周五"
        case .saturday: "周六"
        case .sunday: "周日"
        }
    }
}
```

## Optionals — Never Force Unwrap

```swift
// FORBIDDEN in production:
let name = course.name!

// REQUIRED — guard let:
guard let semester = currentSemester else { return }

// REQUIRED — if let:
if let index = courses.firstIndex(where: { $0.id == id }) {
    courses.remove(at: index)
}

// OK — nil coalescing:
let displayName = course.name ?? "未命名课程"

// OK — optional chaining:
let count = course.scheduleItems?.count ?? 0
```

## Sendable Conformance (Swift 6)

Types crossing actor boundaries must be `Sendable`:

```swift
// Value types are automatically Sendable if all properties are Sendable
struct ChatMessage: Sendable, Codable, Identifiable {
    let id: UUID
    let role: String
    let content: String

    init(role: String, content: String) {
        self.id = UUID()
        self.role = role
        self.content = content
    }
}

// Enums with associated values
enum AIServiceError: Sendable, LocalizedError {
    case invalidURL
    case networkError(underlying: Error)
    case unauthorized
    case rateLimited(retryAfter: TimeInterval?)

    var errorDescription: String? {
        switch self {
        case .invalidURL: "无效的 URL"
        case .networkError(let error): "网络错误: \(error.localizedDescription)"
        case .unauthorized: "API Key 无效"
        case .rateLimited: "请求过于频繁，请稍后重试"
        }
    }
}
```

## Protocol-Based Abstractions

Define services as protocols for testability:

```swift
protocol AIServiceProtocol: Sendable {
    func sendChat(_ messages: [ChatMessage]) async throws -> String
    func streamChat(_ messages: [ChatMessage]) -> AsyncThrowingStream<String, Error>
}

protocol CourseRepository {
    func fetchAll() async throws -> [Course]
    func save(_ course: Course) async throws
    func delete(_ course: Course) async throws
}
```

## Type Organization

| Type | Location | Example |
|------|----------|---------|
| Data models | `Models/` | `Course.swift`, `Semester.swift` |
| View models | `ViewModels/` | `ScheduleViewModel.swift` |
| Service protocols | `Services/` | `AIService.swift` |
| Shared enums | `Utilities/Constants.swift` or co-located | `WeekType` in `ScheduleItem.swift` |
| Extensions | `Utilities/Extensions/` | `Date+Extensions.swift` |

## Common Mistakes

| Mistake | Fix |
|---------|-----|
| Force unwrap (`!`) | Use `guard let`, `if let`, or `??` |
| `Any` type | Use generics or protocols |
| Stringly-typed APIs | Use enums (e.g., `WeekType` not `"odd"/"even"`) |
| Massive enum with all cases | Split by domain (e.g., `APIError`, `WeekType`) |
| Missing `Codable` on models | Add `Codable` to all `@Model` classes |
| Missing `Sendable` on cross-actor types | Add `Sendable` conformance |
