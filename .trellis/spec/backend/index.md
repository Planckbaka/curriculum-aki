# Swift Data & Services Guidelines

> Best practices for data persistence, networking, and services in the iOS Curriculum App.

## Guidelines Index

Read these before writing data/service code:

| Guide | Description |
|-------|-------------|
| [Directory Structure](./directory-structure.md) | Services, Models, Networking organization |
| [Database Guidelines](./database-guidelines.md) | SwiftData patterns, @Model, #Predicate, migration |
| [Error Handling](./error-handling.md) | throws, typed throws, Result, API error mapping |
| [Quality Guidelines](./quality-guidelines.md) | Swift Testing, protocol-based mocking, concurrency |
| [Logging Guidelines](./logging-guidelines.md) | OSLog, Logger, structured logging |
| [AI Service Contracts](./ai-service-contracts.md) | Zhipu AI API signatures, SSE streaming, Keychain, retry logic |

## Architecture Principles

- **Protocol-oriented services** -- Every service has a protocol + concrete impl + mock (see [Directory Structure](./directory-structure.md))
- **Dependency injection via @Environment** -- Services injected with `.environment()`, never singletons (see [frontend/state-management.md](../frontend/state-management.md))
- **Actor isolation for thread safety** -- Mutable state protected by Swift actors
- **Reactive data flow** -- SwiftData `@Query` drives UI; ViewModels mediate between services and views
- **Sendable compliance** -- All types crossing concurrency boundaries conform to `Sendable`

## Tech Stack

| Component  | Technology |
|------------|------------|
| Persistence | SwiftData 2.0 (iOS 26+) |
| Networking | URLSession + async/await |
| Security   | Keychain Services |
| AI API     | Zhipu AI (OpenAI-compatible chat completions format) |
| App Intents | AppIntents framework (iOS 16+), CoreSpotlight, ControlCenter (iOS 18+) |
| Testing    | Swift Testing framework |

## Key Dependencies

| Dependency | Purpose | Notes |
|------------|---------|-------|
| SwiftData | On-device persistence | Replaces Core Data entirely |
| URLSession | HTTP networking | async/await APIs |
| OSLog / Logger | Structured logging | Console.app integration |
| UserNotifications | Local notification scheduling | In-app permission request |
| KeychainServices | Secure API key storage | `kSecClassGenericPassword` |
| WidgetKit | Home screen widget data | Shared via App Groups |
| AppIntents | Siri, Shortcuts, Spotlight integration | System-managed intent lifecycle |
| CoreSpotlight | On-device search indexing | `CSSearchableIndex` API |
| ControlCenter | Control Center widgets (iOS 18+) | `ControlWidget` protocol |
