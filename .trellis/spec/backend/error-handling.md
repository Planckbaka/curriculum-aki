# Error Handling (Swift)

> How errors are defined, propagated, and displayed in the iOS Curriculum App.

---

## Error Type Hierarchy

```swift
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

## HTTP Status to Error Mapping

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

Map HTTP status codes to domain errors in the service layer. Check `httpResponse.statusCode` after each request, throw `mapHTTPError()` for non-2xx responses, and wrap `URLError` cases (timedOut, notConnectedToInternet, networkConnectionLost) as `.networkError(underlying:)`.

---

## Retry Strategy (Exponential Backoff)

`requestWithRetry(maxAttempts:baseDelay:operation:)` retries transient errors where `isRetryable` is `true`, using exponential backoff (`baseDelay * 2^attempt`). Respects `retryAfter` header on 429 responses. Default: 3 attempts, 1s base delay. See [hook-guidelines.md](../frontend/hook-guidelines.md) for full implementation.

---

## Network Timeout Configuration

```swift
let config = URLSessionConfiguration.default
config.timeoutIntervalForRequest = 30   // 30s request timeout
config.timeoutIntervalForResource = 120 // 120s for large responses / streaming
```

---

## UI Error Display

Use `ErrorBannerView` (see `Views/Shared/ErrorBannerView.swift`) bound to `viewModel.errorMessage`. ViewModels map caught errors to user-friendly messages via `AppError.errorDescription`. Always log errors before propagating (see [logging-guidelines.md](./logging-guidelines.md)).

---

See [frontend/quality-guidelines.md](../frontend/quality-guidelines.md) for complete forbidden patterns and common mistakes.
