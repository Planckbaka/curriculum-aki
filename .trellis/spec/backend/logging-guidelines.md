# Logging Guidelines

> How logging works in the iOS Curriculum App using OSLog / Logger.

---

## Logger Setup

```swift
import OSLog

extension Logger {
    static let app = Logger(subsystem: "linmeiq.Curriculum-aki", category: "App")
    static let ai = Logger(subsystem: "linmeiq.Curriculum-aki", category: "AIService")
    static let data = Logger(subsystem: "linmeiq.Curriculum-aki", category: "Data")
    static let notification = Logger(subsystem: "linmeiq.Curriculum-aki", category: "Notification")
    static let export = Logger(subsystem: "linmeiq.Curriculum-aki", category: "Export")
    static let widget = Logger(subsystem: "linmeiq.Curriculum-aki", category: "Widget")
    static let intents = Logger(subsystem: "linmeiq.Curriculum-aki", category: "Intents")
    static let spotlight = Logger(subsystem: "linmeiq.Curriculum-aki", category: "Spotlight")
}
```

---

## Log Levels

- **`debug`** -- Development details, temporary diagnostics. Not persisted.
- **`info`** -- Notable business events worth tracking. Persisted.
- **`warning`** -- Unexpected but recoverable situations. Persisted.
- **`error`** -- Operation failures that need attention. Persisted.
- **`fault`** -- Critical bugs / invariant violations. Persisted.

---

## Usage Pattern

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

---

## What to Log

- **API request lifecycle** -- method, path, status code, byte count, duration.
- **SwiftData operations** -- insert, save, delete of key entities (by ID, not full object).
- **User-initiated actions** -- "Added course", "Generated schedule", "Exported iCal".
- **Error conditions** -- all caught errors with `error.localizedDescription`.
- **Performance metrics** -- AI response times, data export duration.
- **State changes** -- semester switched, settings updated.

---

## Actor-Isolated Logging

`Logger` extension properties (e.g., `Logger.ai`) may be inferred as `@MainActor` in Swift 6 strict concurrency. **Actors cannot access them.**

```swift
// BAD — cross-actor reference from actor
actor KeychainService {
    Logger.ai.error("...")  // ❌ MainActor isolated
}

// GOOD — create local instance inside actor
actor KeychainService {
    private let logger = Logger(subsystem: "linmeiq.Curriculum-aki", category: "Keychain")
    logger.error("...")     // ✅ Same actor
}
```

**Rule:** Any `actor` that needs logging must create its own `Logger` instance with inline string literals for `subsystem`, not via `AppConstants.subsystem`.

---

## What NOT to Log

- **API keys and tokens** -- Security risk; logs are persisted on device.
- **Personal / sensitive data** -- Log metadata only (e.g., "Received user prompt (142 characters)").
- **Full response bodies in production** -- Log metadata only (e.g., "Response: 2048 bytes, status 200").

---

## Structured Logging Patterns

Use string interpolation with consistent key=value format:

```swift
Logger.ai.info("API call: method=\(method), path=\(path), duration_ms=\(durationMs)")
Logger.data.info("Course saved: name=\(course.name), id=\(course.id.uuidString)")
```

Avoid logging full objects -- log identifying fields instead.

---

## Debug vs Production

OSLog handles level filtering automatically: `debug` is only visible in development, production shows `info` and above. No `#if DEBUG` guards needed on log calls.

For on-device debugging, use Console.app with filter `subsystem:linmeiq.Curriculum-aki`.

---

See [frontend/quality-guidelines.md](../frontend/quality-guidelines.md) for complete forbidden patterns.
