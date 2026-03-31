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

Use enums for anything with a fixed set of values. Always add `displayName` computed properties.

```swift
enum WeekType: String, Codable, CaseIterable {
    case all = "all", odd = "odd", even = "even"
    var displayName: String { /* switch self */ }
}
```

## Optionals — Never Force Unwrap

Prefer `guard let`, `if let`, `??`, or optional chaining. Force unwrap (`!`) is forbidden in production code.

## Sendable Conformance (Swift 6)

Types crossing actor boundaries must be `Sendable`. Value types are automatically Sendable if all properties are Sendable. Enums with associated values need explicit conformance.

```swift
struct ChatMessage: Sendable, Codable, Identifiable { /* ... */ }
enum AIServiceError: Sendable, LocalizedError { /* ... */ }
```

## Type Organization

| Type | Location | Example |
|------|----------|---------|
| Data models | `Models/` | `Course.swift`, `Semester.swift` |
| View models | `ViewModels/` | `ScheduleViewModel.swift` |
| Service protocols | `Services/` | `AIService.swift` |
| Shared enums | `Utilities/Constants.swift` or co-located | `WeekType` in `ScheduleItem.swift` |
| Extensions | `Utilities/Extensions/` | `Date+Extensions.swift` |

> See [quality-guidelines.md](./quality-guidelines.md) for Common Mistakes.
