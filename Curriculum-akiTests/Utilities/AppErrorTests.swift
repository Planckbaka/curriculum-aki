import Foundation
import Testing
@testable import Curriculum_aki

@Suite("App Error")
struct AppErrorTests {
    @Test("AppError.database has localized description")
    func databaseErrorDescription() {
        let error = AppError.database(NSError(domain: "test", code: 1))
        #expect(error.errorDescription == "数据操作失败")
    }

    @Test("AppError.network wraps AIServiceError description")
    func networkErrorDescription() {
        let error = AppError.network(.invalidAPIKey)
        #expect(error.errorDescription == "API Key 无效，请在设置中检查")
    }

    @Test("AppError.validation preserves message")
    func validationErrorDescription() {
        let error = AppError.validation("Name is required")
        #expect(error.errorDescription == "Name is required")
    }

    @Test("AppError.unknown wraps underlying error description")
    func unknownErrorDescription() {
        let error = AppError.unknown(NSError(domain: "test", code: 42, userInfo: [
            NSLocalizedDescriptionKey: "Something went wrong",
        ]))
        #expect(error.errorDescription == "Something went wrong")
    }
}

@Suite("AI Service Error")
struct AIServiceErrorTests {
    @Test("AIServiceError.invalidURL has description")
    func invalidURLDescription() {
        #expect(AIServiceError.invalidURL.errorDescription == "API URL 格式错误")
    }

    @Test("AIServiceError.invalidAPIKey has description")
    func invalidAPIKeyDescription() {
        #expect(AIServiceError.invalidAPIKey.errorDescription == "API Key 无效，请在设置中检查")
    }

    @Test("AIServiceError.networkError has description with underlying error")
    func networkErrorDescription() {
        let underlying = NSError(domain: "test", code: 1, userInfo: [
            NSLocalizedDescriptionKey: "Timeout",
        ])
        let error = AIServiceError.networkError(underlying: underlying)
        #expect(error.errorDescription == "网络错误: Timeout")
    }

    @Test("AIServiceError.invalidResponse includes status code")
    func invalidResponseDescription() {
        let error = AIServiceError.invalidResponse(statusCode: 503)
        #expect(error.errorDescription == "服务器返回错误 (503)")
    }

    @Test("AIServiceError.decodingFailed has description")
    func decodingFailedDescription() {
        #expect(AIServiceError.decodingFailed.errorDescription == "响应解析失败")
    }

    @Test("AIServiceError.rateLimited has description")
    func rateLimitedDescription() {
        #expect(AIServiceError.rateLimited(retryAfter: nil).errorDescription == "请求过于频繁，请稍后重试")
    }

    @Test("AIServiceError.serverError has description")
    func serverErrorDescription() {
        #expect(AIServiceError.serverError.errorDescription == "服务器内部错误")
    }

    @Test("AIServiceError.overloaded has description")
    func overloadedDescription() {
        #expect(AIServiceError.overloaded.errorDescription == "服务繁忙，请稍后重试")
    }

    @Test("AIServiceError.streamInterrupted has description")
    func streamInterruptedDescription() {
        #expect(AIServiceError.streamInterrupted.errorDescription == "响应流中断")
    }

    // MARK: - Retryable

    @Test("Retryable errors are identified correctly")
    func retryableErrors() {
        #expect(AIServiceError.rateLimited(retryAfter: nil).isRetryable)
        #expect(AIServiceError.serverError.isRetryable)
        #expect(AIServiceError.overloaded.isRetryable)
    }

    @Test("Non-retryable errors are identified correctly")
    func nonRetryableErrors() {
        #expect(!AIServiceError.invalidURL.isRetryable)
        #expect(!AIServiceError.invalidAPIKey.isRetryable)
        #expect(!AIServiceError.decodingFailed.isRetryable)
        #expect(!AIServiceError.invalidResponse(statusCode: 400).isRetryable)
    }

    // MARK: - Sendable

    @Test("AIServiceError conforms to Sendable")
    func sendableConformance() {
        // Compile-time check
        let error: any Sendable = AIServiceError.serverError
        #expect(error is AIServiceError)
    }
}
