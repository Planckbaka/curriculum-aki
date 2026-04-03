import Foundation
@testable import Curriculum_aki

/// Mock AI service for unit testing.
///
/// Returns configurable responses without making real network calls.
struct MockAIService: AIServiceProtocol {
    var mockResponse: String = "Mock AI response"
    var shouldThrow: AIServiceError?

    func sendChat(messages: [ChatMessage], model: String) async throws -> String {
        if let error = shouldThrow { throw error }
        return mockResponse
    }

    func streamChat(messages: [ChatMessage], model: String) -> AsyncThrowingStream<String, any Error> {
        AsyncThrowingStream { continuation in
            if let error = shouldThrow {
                continuation.finish(throwing: error)
                return
            }
            // Yield the mock response character by character to simulate streaming
            for char in mockResponse {
                continuation.yield(String(char))
            }
            continuation.finish()
        }
    }
}
