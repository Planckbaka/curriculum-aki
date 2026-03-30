# Error Handling (Swift)

> How errors are defined, propagated, and displayed in the iOS Curriculum App.

---

## Error Type Hierarchy

```swift
// Base app error
enum AppError: Sendable, LocalizedError {
    case database(Error)
    case network(AIServiceError)
    case validation(String)
    case unknown(Error)

    var errorDescription: String? {
        switch self {
        case .database: "Data operation failed"
        case .network(let aiError): aiError.errorDescription
        case .validation(let msg): msg
        case .unknown(let error): error.localizedDescription
        }
    }
}

// AI service specific errors
enum AIServiceError: Sendable, LocalizedError {
    case invalidURL
    case invalidAPIKey
    case networkError(underlying: any Error)
    case invalidResponse(statusCode: Int)
    case decodingFailed
    case rateLimited(retryAfter: TimeInterval?)
    case serverError
    case overloaded
    case streamInterrupted

    var errorDescription: String? {
        switch self {
        case .invalidURL: "API URL format error"
        case .invalidAPIKey: "API Key is invalid, please check Settings"
        case .networkError(let error): "Network error: \(error.localizedDescription)"
        case .invalidResponse(let code): "Server returned error (\(code))"
        case .decodingFailed: "Response parsing failed"
        case .rateLimited: "Too many requests, please retry later"
        case .serverError: "Internal server error"
        case .overloaded: "Service is busy, please retry later"
        case .streamInterrupted: "Response stream interrupted"
        }
    }

    var isRetryable: Bool {
        switch self {
        case .rateLimited, .serverError, .overloaded: true
        default: false
        }
    }
}
```

---

## Error Propagation Patterns

### Async throws (primary pattern)

```swift
func fetchCourses() async throws -> [Course] {
    let data = try await networkService.fetch(url: coursesURL)
    return try JSONDecoder().decode([Course].self, from: data)
}
```

### Result type (for stored/deferred handling)

```swift
typealias ChatResult = Result<String, AIServiceError>
```

---

## HTTP Status to Error Mapping

Map HTTP status codes to domain errors in the service layer:

```swift
func mapHTTPError(statusCode: Int) -> AIServiceError {
    switch statusCode {
    case 401: .invalidAPIKey
    case 429: .rateLimited(retryAfter: nil)
    case 500: .serverError
    case 529: .overloaded
    default: .invalidResponse(statusCode: statusCode)
    }
}
```

Full request with error mapping:

```swift
func performRequest(_ request: URLRequest) async throws -> Data {
    do {
        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw AIServiceError.invalidResponse(statusCode: 0)
        }

        guard (200...299).contains(httpResponse.statusCode) else {
            throw mapHTTPError(statusCode: httpResponse.statusCode)
        }

        return data
    } catch let error as AIServiceError {
        throw error
    } catch let urlError as URLError {
        throw mapURLError(urlError)
    } catch {
        throw AIServiceError.networkError(underlying: error)
    }
}

private func mapURLError(_ error: URLError) -> AIServiceError {
    switch error.code {
    case .timedOut:                    return .networkError(underlying: error)
    case .notConnectedToInternet:      return .networkError(underlying: error)
    case .networkConnectionLost:       return .networkError(underlying: error)
    default:                           return .networkError(underlying: error)
    }
}
```

---

## Retry Strategy (Exponential Backoff)

Retry transient errors with exponential backoff. Only retry errors where `isRetryable` is `true`:

```swift
func requestWithRetry<T>(
    maxAttempts: Int = 3,
    baseDelay: TimeInterval = 1.0,
    operation: () async throws -> T
) async throws -> T {
    var lastError: Error?

    for attempt in 0..<maxAttempts {
        do {
            return try await operation()
        } catch let error as AIServiceError {
            lastError = error

            guard error.isRetryable else { throw error }

            let delay: TimeInterval
            if case .rateLimited(let retryAfter) = error, let retryAfter {
                delay = retryAfter
            } else {
                delay = baseDelay * pow(2.0, Double(attempt))
            }

            Logger.ai.info("Retrying in \(delay)s (attempt \(attempt + 1)/\(maxAttempts))")
            try await Task.sleep(for: .seconds(delay))
        }
    }

    throw lastError!
}
```

---

## Network Error Handling

Handle common network scenarios explicitly:

```swift
func checkConnectivity() throws {
    // Use NWPathMonitor or reachability check
    // Throw before making the request if offline
}

// Timeout configuration on URLSession
let config = URLSessionConfiguration.default
config.timeoutIntervalForRequest = 30   // 30s request timeout
config.timeoutIntervalForResource = 120 // 120s for large responses / streaming
let session = URLSession(configuration: config)
```

---

## UI Error Display

Present errors via ViewModel state and SwiftUI alerts:

```swift
// In ViewModel:
@Observable
@MainActor
class AIScheduleViewModel {
    var error: AppError?
    var isShowingError: Bool { error != nil }

    func handle(_ error: Error) {
        if let aiError = error as? AIServiceError {
            self.error = .network(aiError)
        } else {
            self.error = .unknown(error)
        }
        Logger.ai.error("ViewModel error: \(error.localizedDescription)")
    }
}

// In View:
.alert("Error", isPresented: $viewModel.isShowingError) {
    Button("OK") { viewModel.error = nil }
} message: {
    Text(viewModel.error?.errorDescription ?? "Unknown error")
}
```

---

## Logging Errors

Always log errors at the appropriate level before propagating:

```swift
do {
    try await aiService.sendChat(messages)
} catch {
    Logger.ai.error("Chat request failed: \(error.localizedDescription)")
    throw error  // re-throw after logging
}
```

---

## FORBIDDEN Patterns

- **Empty `catch { }` blocks** -- Errors must be logged or propagated, never silently ignored.
- **`fatalError()` in production code** -- Crash in production is unacceptable.
- **`try!` on network or persistence operations** -- Must handle errors with `do/catch`.
- **`preconditionFailure()` in service code** -- Use proper error types.
- **Showing raw `error.localizedDescription` to users** -- Map through `LocalizedError.errorDescription`.
- **Retrying without backoff on rate-limited endpoints** -- Causes API abuse and continued rejection.
- **Catching `Error` and silently discarding** -- At minimum, log the error.

---

## Common Mistakes

- **Catching and silently ignoring** -- Always surface to user or log.
- **Generic `catch { }`** -- Catch specific types, use `catch let error as SpecificType`.
- **Not retrying transient errors** -- Check `isRetryable`, use exponential backoff.
- **Force try (`try!`)** -- Always use `try` with `do/catch` or `try?` with logging.
