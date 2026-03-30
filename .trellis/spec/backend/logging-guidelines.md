# Logging Guidelines

> How logging works in the iOS Curriculum App using OSLog / Logger.

---

## Logger Setup

Use Apple's `Logger` (OSLog) -- the standard logging framework for iOS:

```swift
import OSLog

extension Logger {
    static let app = Logger(subsystem: "linmeiq.Curriculum-aki", category: "App")
    static let ai = Logger(subsystem: "linmeiq.Curriculum-aki", category: "AIService")
    static let data = Logger(subsystem: "linmeiq.Curriculum-aki", category: "Data")
    static let notification = Logger(subsystem: "linmeiq.Curriculum-aki", category: "Notification")
}
```

---

## Log Levels

- **`debug`** -- Development details, temporary diagnostics. Not persisted. Example: "Parsing schedule item: \(item)"
- **`info`** -- Notable business events worth tracking. Persisted. Example: "Course added: \(course.name)"
- **`warning`** -- Unexpected but recoverable situations. Persisted. Example: "No semester found, using default"
- **`error`** -- Operation failures that need attention. Persisted. Example: "API request failed: \(error)"
- **`fault`** -- Critical bugs / invariant violations. Persisted. Example: "Data corruption detected in Course"

---

## Usage Patterns

### Service layer

```swift
struct AIService {
    func sendChat(_ messages: [ChatMessage]) async throws -> String {
        Logger.ai.info("Sending chat with \(messages.count) messages")
        do {
            let result = try await performRequest()
            Logger.ai.debug("Chat response received: \(result.prefix(100))")
            return result
        } catch {
            Logger.ai.error("Chat request failed: \(error.localizedDescription)")
            throw error
        }
    }
}
```

### ViewModel layer

```swift
@Observable
class ScheduleViewModel {
    func addCourse(_ course: Course) {
        Logger.data.info("Adding course: \(course.name)")
        context.insert(course)
        do {
            try context.save()
        } catch {
            Logger.data.error("Failed to save course: \(error)")
        }
    }
}
```

### AI response performance logging

```swift
func streamSchedule(for course: Course, prompt: String) -> AsyncThrowingStream<String, Error> {
    AsyncThrowingStream { continuation in
        Task {
            let startTime = CFAbsoluteTimeGetCurrent()
            var tokenCount = 0

            // ... stream tokens, increment tokenCount for each ...

            let elapsed = CFAbsoluteTimeGetCurrent() - startTime
            Logger.ai.info("AI stream completed: \(tokenCount) tokens in \(String(format: "%.2f", elapsed))s")
        }
    }
}
```

---

## What to Log

- **API request lifecycle** -- method, path, status code, byte count, duration.
- **SwiftData operations** -- insert, save, delete of key entities (by ID, not full object).
- **User-initiated actions** -- "Added course", "Generated schedule", "Exported iCal".
- **Error conditions** -- all caught errors with `error.localizedDescription`.
- **Performance metrics** -- AI response times, data export duration.
- **State changes** -- semester switched, settings updated.

---

## What NOT to Log

### API Keys and Tokens

```swift
// BAD -- logs API key
Logger.ai.info("Request with key: \(apiKey)")

// GOOD -- logs sanitized info
Logger.ai.info("Authenticated request to Zhipu AI")
```

### Personal / Sensitive Data

```swift
// BAD -- logs user prompt content
Logger.ai.debug("User input: \(userPrompt)")

// GOOD -- logs metadata only
Logger.ai.debug("Received user prompt (\(userPrompt.count) characters)")
```

### Full Response Bodies in Production

```swift
// BAD in production (fine in debug builds)
Logger.ai.debug("Full response: \(String(data: data, encoding: .utf8) ?? "")")

// GOOD
Logger.ai.info("Response: \(data.count) bytes, status \(statusCode)")
```

---

## Structured Logging Patterns

### Use string interpolation (not concatenation)

```swift
// PREFERRED
Logger.ai.info("API call: method=\(method), path=\(path), duration_ms=\(durationMs)")

// AVOID
Logger.ai.info("API call: " + method + ", path=" + path)
```

### Use consistent key=value format

```swift
Logger.data.info("Course saved: name=\(course.name), id=\(course.id.uuidString), items=\(course.scheduleItems.count)")
```

### Avoid logging full objects

```swift
// BAD
Logger.data.debug("Course object: \(course)")

// GOOD
Logger.data.debug("Course: name=\(course.name), id=\(course.id)")
```

---

## Debug vs Production

OSLog automatically handles level filtering:

- `Logger.debug()` messages are only visible in development (Console.app / Xcode).
- Production builds only show `info` and above.
- No need for `#if DEBUG` guards on log calls.
- `fault` and `error` levels are always persisted on device for later diagnosis.

---

## Console.app Usage for Debugging

1. Open Console.app on Mac.
2. Select your connected iOS device in the sidebar.
3. In the search bar, type: `subsystem:linmeiq.Curriculum-aki`
4. Filter by category: `category:AIService`
5. For debug-level logs, ensure "Include Debug Messages" is checked in the Action menu.
6. Start a new logging session before reproducing the issue, then stop and save.

---

## FORBIDDEN Patterns

- **`print()` in production code** -- Use `Logger` for structured, filterable output.
- **Logging API keys or tokens** -- Security risk; logs are persisted on device.
- **Logging full user prompt text** -- Privacy concern.
- **Logging full HTTP response bodies** -- Performance and privacy; log metadata only.
- **`NSLog()`** -- Use `Logger` (os_log) for better performance and filtering.
- **Creating a new `Logger` instance per call** -- Define static loggers per category.
- **`#if DEBUG` guards around log calls** -- OSLog handles level filtering automatically.
