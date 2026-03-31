# AI Service Layer Contracts

> Executable contracts for the Zhipu AI integration layer.

---

## 1. Scope / Trigger

- **Trigger:** Any code that calls Zhipu AI API, stores API keys, or implements SSE streaming.
- **Applies to:** `Services/`, `ViewModels/AIConfigViewModel.swift`, `Views/Settings/AIConfigView.swift`

---

## 2. Signatures

### AIServiceProtocol

```swift
protocol AIServiceProtocol: Sendable {
    func sendChat(messages: [ChatMessage], model: String) async throws -> String
    func streamChat(messages: [ChatMessage], model: String) -> AsyncThrowingStream<String, any Error>
}
```

### ChatMessage

```swift
struct ChatMessage: Sendable, Codable, Identifiable {
    let id: UUID
    let role: ChatRole
    var content: String
}

enum ChatRole: String, Sendable, Codable, CaseIterable {
    case system, user, assistant
}
```

### KeychainService (actor)

```swift
actor KeychainService: Sendable {
    enum Key: String, Sendable {
        case apiKey, baseURL, selectedModel
    }
    func string(for key: Key) -> String?
    func set(_ value: String, for key: Key)
    func delete(for key: Key)
}
```

### AIModel

```swift
enum AIModel: String, Sendable, Codable, CaseIterable {
    case glm4, glm4Flash, glm4Plus, glm5, glm51
    static let defaultModel: AIModel = .glm4Flash
}
```

---

## 3. Contracts

### HTTP Request

| Field | Value |
|-------|-------|
| URL | `{baseURL}/chat/completions` |
| Method | POST |
| Auth Header | `Authorization: Bearer {apiKey}` |
| Content-Type | `application/json` |

### Request Body

```json
{
    "model": "glm-4-flash",
    "messages": [{"role": "user", "content": "..."}],
    "stream": false
}
```

### Non-Streaming Response

```json
{
    "choices": [{
        "message": {"role": "assistant", "content": "..."}
    }]
}
```

Extract: `choices[0].message.content`

### SSE Stream Response

```
data: {"choices":[{"delta":{"content":"He"}}]}
data: {"choices":[{"delta":{"content":"llo"}}]}
data: [DONE]
```

Extract per line: `choices[0].delta.content`

### Keychain Storage Keys

| Key | Constant | Storage |
|-----|----------|---------|
| API Key | `com.curriculum-aki.api-key` | `kSecClassGenericPassword` |
| Base URL | `com.curriculum-aki.base-url` | `kSecClassGenericPassword` |
| Model | `com.curriculum-aki.selected-model` | `kSecClassGenericPassword` |

### Timeout Configuration

| Parameter | Value |
|-----------|-------|
| Request timeout | 30s |
| Resource timeout | 120s (for SSE) |

---

## 4. Validation & Error Matrix

| Condition | HTTP Status | Error |
|-----------|-------------|-------|
| Invalid API key | 401 | `AIServiceError.invalidAPIKey` |
| Rate limited | 429 | `AIServiceError.rateLimited(retryAfter: nil)` |
| Server error | 500 | `AIServiceError.serverError` |
| Service overloaded | 529 | `AIServiceError.overloaded` |
| Other non-2xx | any | `AIServiceError.invalidResponse(statusCode:)` |
| Bad URL format | — | `AIServiceError.invalidURL` |
| JSON parse failure | — | `AIServiceError.decodingFailed` |
| Network failure | — | `AIServiceError.networkError(underlying:)` |

### Retry Strategy

| Parameter | Value |
|-----------|-------|
| Max attempts | 3 |
| Base delay | 1.0s |
| Backoff | Exponential (`baseDelay * 2^attempt`) |
| Retryable errors | `.rateLimited`, `.serverError`, `.overloaded` |

---

## 5. Good/Base/Bad Cases

### Good Case — Non-Streaming
1. User sends "Summarize my schedule"
2. `sendChat()` builds request with valid API key
3. Returns 200 with content string
4. ViewModel displays content

### Good Case — Streaming
1. User sends "Help me plan courses"
2. `streamChat()` returns `AsyncThrowingStream`
3. SSE lines parsed via `SSEParser`, deltas yielded
4. ViewModel accumulates `responseText` incrementally
5. `[DONE]` received → `continuation.finish()`

### Base Case — Empty API Key
1. ViewModel checks `hasAPIKey` → false
2. Save/test button disabled
3. User prompted to enter API key

### Bad Case — 429 Rate Limited
1. Request hits rate limit
2. `validateResponse()` throws `.rateLimited`
3. `withRetry()` catches, waits `1s * 2^0 = 1s`, retries
4. If still fails after 3 attempts, throws to ViewModel
5. ViewModel shows error banner

### Bad Case — Network Timeout
1. Request exceeds 30s timeout
2. URLSession throws `URLError.timedOut`
3. Wrapped as `.networkError(underlying:)`
4. Not retryable → immediately shown to user

---

## 6. Tests Required

| Test | Assertion |
|------|-----------|
| `SSEParser.parseLine` valid data | Returns extracted content |
| `SSEParser.parseLine` `[DONE]` | Returns nil |
| `SSEParser.parseLine` non-data line | Returns nil |
| `SSEParser.parseLine` malformed JSON | Throws `decodingFailed` |
| `ZhipuAIService.sendChat` success | Returns decoded content string |
| `ZhipuAIService.sendChat` 401 | Throws `invalidAPIKey` |
| `ZhipuAIService.sendChat` 500 | Throws `serverError`, retries |
| `ZhipuAIService.withRetry` max attempts | Exhausts retries, throws last error |
| `KeychainService` round-trip | Set then get returns same value |
| `KeychainService` missing key | Returns nil |
| `KeychainService` delete | Key no longer returns value |
| `AIConfigViewModel` save validation | Empty key sets errorMessage |
| `AIConfigViewModel` load defaults | Default baseURL pre-filled |

---

## 7. Wrong vs Correct

### Wrong: Using `yield` in AsyncThrowingStream

```swift
func streamChat(...) -> AsyncThrowingStream<String, Error> {
    AsyncThrowingStream {
        // ...
        yield content  // ❌ Compile error: "Consecutive statements on a line"
    }
}
```

### Correct: Continuation-based approach

```swift
func streamChat(...) -> AsyncThrowingStream<String, Error> {
    AsyncThrowingStream { continuation in
        let task = Task {
            do {
                // ...
                continuation.yield(content)  // ✅
                continuation.finish()
            } catch {
                continuation.finish(throwing: error)
            }
        }
        continuation.onTermination = { _ in task.cancel() }
    }
}
```

### Wrong: Logger.ai in actor

```swift
actor KeychainService {
    Logger.ai.error("...")  // ❌ MainActor-isolated
}
```

### Correct: Local Logger instance

```swift
actor KeychainService {
    private let logger = Logger(subsystem: "linmeiq.Curriculum-aki", category: "Keychain")
    logger.error("...")  // ✅ Same actor
}
```
