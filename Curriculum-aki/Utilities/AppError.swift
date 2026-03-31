import Foundation

// MARK: - App-Level Error

/// Top-level error type that wraps domain-specific errors.
enum AppError: Sendable, LocalizedError {
    case database(any Error)
    case network(AIServiceError)
    case validation(String)
    case unknown(any Error)

    var errorDescription: String? {
        switch self {
        case .database: "数据操作失败"
        case .network(let aiError): aiError.errorDescription
        case .validation(let msg): msg
        case .unknown(let error): error.localizedDescription
        }
    }
}

// MARK: - AI Service Error

/// Errors specific to AI API communication.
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
        case .invalidURL: "API URL 格式错误"
        case .invalidAPIKey: "API Key 无效，请在设置中检查"
        case .networkError(let error): "网络错误: \(error.localizedDescription)"
        case .invalidResponse(let code): "服务器返回错误 (\(code))"
        case .decodingFailed: "响应解析失败"
        case .rateLimited: "请求过于频繁，请稍后重试"
        case .serverError: "服务器内部错误"
        case .overloaded: "服务繁忙，请稍后重试"
        case .streamInterrupted: "响应流中断"
        }
    }

    /// Whether the request can be retried automatically.
    var isRetryable: Bool {
        switch self {
        case .rateLimited, .serverError, .overloaded: true
        default: false
        }
    }
}
