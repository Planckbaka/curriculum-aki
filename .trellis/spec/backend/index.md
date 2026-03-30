# Swift Data & Services Guidelines

> Best practices for data persistence, networking, and services in the iOS Curriculum App.

## Pre-Development Checklist

Before writing any data/service code, read:

- [ ] [Directory Structure](./directory-structure.md) -- Services, Models, Utilities organization
- [ ] [Database Guidelines](./database-guidelines.md) -- SwiftData @Model, @Query, migrations
- [ ] [Error Handling](./error-handling.md) -- Swift error handling, API errors, typed throws
- [ ] [Quality Guidelines](./quality-guidelines.md) -- Testing with Swift Testing, concurrency safety
- [ ] [Logging Guidelines](./logging-guidelines.md) -- OSLog, debug logging, production logging

## Guidelines Index

| Guide                                                        | Description                                                   |
|--------------------------------------------------------------|---------------------------------------------------------------|
| [Directory Structure](./directory-structure.md)              | Services, Models, Networking organization                     |
| [Database Guidelines](./database-guidelines.md)              | SwiftData patterns, @Model, #Predicate, migration             |
| [Error Handling](./error-handling.md)                        | throws, typed throws, Result, API error mapping               |
| [Quality Guidelines](./quality-guidelines.md)                | Swift Testing, protocol-based mocking, concurrency            |
| [Logging Guidelines](./logging-guidelines.md)                | OSLog, Logger, structured logging                             |

## Tech Stack

| Component  | Technology                                              |
|------------|---------------------------------------------------------|
| Persistence | SwiftData 2.0 (iOS 26+)                               |
| Networking | URLSession + async/await                                |
| Security   | Keychain Services                                       |
| AI API     | Zhipu AI (OpenAI-compatible chat completions format)    |
| Testing    | Swift Testing framework                                 |

---

## Architecture Principles

### 1. Protocol-oriented services

Every service is defined as a protocol with a concrete implementation and a mock for testing.

```swift
protocol AIServiceProtocol: Sendable {
    func sendChat(_ messages: [ChatMessage]) async throws -> String
    func streamChat(_ messages: [ChatMessage]) -> AsyncThrowingStream<String, Error>
}

struct AIService: AIServiceProtocol { ... }
struct MockAIService: AIServiceProtocol { ... }
```

### 2. Dependency injection via @Environment

Services are injected into SwiftUI views using `.environment()`, never accessed via singletons.

```swift
// In Curriculum_akiApp.swift
ContentView()
    .environment(aiService)
    .environment(notificationService)

// In a view
@Environment(AIServiceProtocol.self) private var aiService
```

### 3. Actor isolation for thread safety

Services that manage mutable state (API client, cache) use Swift actors.

```swift
actor DataCache {
    private var cache: [String: Data] = [:]
    func get(_ key: String) -> Data? { cache[key] }
    func set(_ key: String, data: Data) { cache[key] = data }
}
```

### 4. Reactive data flow

SwiftData `@Query` drives UI updates. Services never mutate `@State` directly. ViewModels mediate between services and views.

### 5. Sendable compliance

All types crossing concurrency boundaries conform to `Sendable`:

```swift
struct ChatMessage: Sendable, Identifiable {
    let id: UUID
    let role: String
    let content: String
}
```

---

## Key Dependencies

| Dependency        | Purpose                       | Notes                          |
|-------------------|-------------------------------|--------------------------------|
| SwiftData         | On-device persistence         | Replaces Core Data entirely    |
| URLSession        | HTTP networking               | async/await APIs               |
| OSLog / Logger    | Structured logging            | Console.app integration        |
| UserNotifications | Local notification scheduling | In-app permission request      |
| KeychainServices  | Secure API key storage        | `kSecClassGenericPassword`     |
| WidgetKit         | Home screen widget data       | Shared via App Groups          |
