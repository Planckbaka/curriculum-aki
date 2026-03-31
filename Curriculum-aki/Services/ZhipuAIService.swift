import Foundation
import OSLog

// MARK: - Zhipu AI Service

/// Concrete AI service implementation for the Zhipu AI API.
///
/// Uses URLSession with async/await for HTTP communication,
/// SSE streaming via `URLSession.shared.bytes(for:)`, and
/// exponential backoff retry for transient errors.
struct ZhipuAIService: AIServiceProtocol {

    let baseURL: String
    let apiKey: String

    private let parser = SSEParser()
    private let session: URLSession

    // MARK: - Init

    init(baseURL: String, apiKey: String) {
        self.baseURL = baseURL
        self.apiKey = apiKey

        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 30
        config.timeoutIntervalForResource = 120
        self.session = URLSession(configuration: config)
    }

    // MARK: - Send Chat (Non-Streaming)

    func sendChat(messages: [ChatMessage], model: String) async throws -> String {
        let url = try buildURL()
        let request = try buildRequest(url: url, messages: messages, model: model, stream: false)

        return try await withRetry { [self] in
            let (data, response) = try await session.data(for: request)

            let statusCode = try validateResponse(response)
            Logger.ai.info("Chat response received: status=\(statusCode), bytes=\(data.count)")

            return try decodeContent(from: data)
        }
    }

    // MARK: - Stream Chat (SSE)

    func streamChat(messages: [ChatMessage], model: String) -> AsyncThrowingStream<String, any Error> {
        AsyncThrowingStream { continuation in
            let task = Task { [self] in
                do {
                    let url = try buildURL()
                    let request = try buildRequest(url: url, messages: messages, model: model, stream: true)

                    Logger.ai.info("Starting SSE stream: model=\(model)")

                    let (bytes, response) = try await session.bytes(for: request)
                    let _ = try validateResponse(response)

                    for try await line in bytes.lines {
                        try Task.checkCancellation()

                        if let content = try parser.parseLine(line) {
                            continuation.yield(content)
                        }
                    }

                    continuation.finish()
                } catch {
                    continuation.finish(throwing: error)
                }
            }

            continuation.onTermination = { _ in
                task.cancel()
            }
        }
    }

    // MARK: - Request Building

    private func buildURL() throws -> URL {
        let urlString = "\(baseURL)/chat/completions"
        guard let url = URL(string: urlString) else {
            throw AIServiceError.invalidURL
        }
        return url
    }

    private func buildRequest(url: URL, messages: [ChatMessage], model: String, stream: Bool) throws -> URLRequest {
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")

        let body: [String: Any] = [
            "model": model,
            "messages": messages.map { ["role": $0.role.rawValue, "content": $0.content] },
            "stream": stream,
        ]

        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        return request
    }

    // MARK: - Response Validation

    private func validateResponse(_ response: URLResponse) throws -> Int {
        guard let http = response as? HTTPURLResponse else {
            throw AIServiceError.invalidResponse(statusCode: 0)
        }

        switch http.statusCode {
        case 200...299: return http.statusCode
        case 401: throw AIServiceError.invalidAPIKey
        case 429: throw AIServiceError.rateLimited(retryAfter: nil)
        case 500: throw AIServiceError.serverError
        case 529: throw AIServiceError.overloaded
        default: throw AIServiceError.invalidResponse(statusCode: http.statusCode)
        }
    }

    // MARK: - Response Decoding

    private func decodeContent(from data: Data) throws -> String {
        guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              let choices = json["choices"] as? [[String: Any]],
              let firstChoice = choices.first,
              let message = firstChoice["message"] as? [String: Any],
              let content = message["content"] as? String else {
            throw AIServiceError.decodingFailed
        }
        return content
    }

    // MARK: - Retry with Exponential Backoff

    /// Executes an async throwing operation with exponential backoff retry.
    ///
    /// - Parameters:
    ///   - maxAttempts: Maximum number of attempts (default: 3).
    ///   - baseDelay: Base delay in seconds (default: 1.0).
    ///   - operation: The async throwing closure to retry.
    /// - Returns: The result of the operation.
    private func withRetry<T: Sendable>(
        maxAttempts: Int = 3,
        baseDelay: TimeInterval = 1.0,
        operation: @Sendable () async throws -> T
    ) async throws -> T {
        var lastError: AIServiceError?

        for attempt in 0..<maxAttempts {
            do {
                return try await operation()
            } catch let error as AIServiceError {
                lastError = error

                if !error.isRetryable || attempt == maxAttempts - 1 {
                    throw error
                }

                let delay = baseDelay * pow(2.0, Double(attempt))
                Logger.ai.warning("Retryable error on attempt \(attempt + 1)/\(maxAttempts), retrying in \(delay)s: \(error.errorDescription ?? "")")

                try await Task.sleep(for: .seconds(delay))
            }
        }

        throw lastError ?? AIServiceError.serverError
    }
}
