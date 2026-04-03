import Foundation
import Testing
@testable import Curriculum_aki

@Suite("Mock AI Service")
struct MockAIServiceTests {
    @Test("MockAIService returns configured response for sendChat")
    func sendChatReturnsMockResponse() async throws {
        let service = MockAIService(mockResponse: "Test response")
        let messages = [ChatMessage(role: .user, content: "Hello")]
        let result = try await service.sendChat(messages: messages, model: "test-model")
        #expect(result == "Test response")
    }

    @Test("MockAIService throws configured error")
    func sendChatThrowsConfiguredError() async {
        let service = MockAIService(shouldThrow: .invalidAPIKey)
        let messages = [ChatMessage(role: .user, content: "Hello")]

        do {
            _ = try await service.sendChat(messages: messages, model: "test-model")
            #expect(Bool(false), "Should have thrown an error")
        } catch let error as AIServiceError {
            #expect(error == .invalidAPIKey)
        }
    }

    @Test("MockAIService streams configured response character by character")
    func streamChatYieldsMockResponse() async throws {
        let service = MockAIService(mockResponse: "Hi")
        let messages = [ChatMessage(role: .user, content: "Hello")]

        var collected: [String] = []
        for try await chunk in service.streamChat(messages: messages, model: "test-model") {
            collected.append(chunk)
        }
        #expect(collected == ["H", "i"])
    }

    @Test("MockAIService stream throws configured error")
    func streamChatThrowsConfiguredError() async {
        let service = MockAIService(shouldThrow: .serverError)
        let messages = [ChatMessage(role: .user, content: "Hello")]

        do {
            for try await _ in service.streamChat(messages: messages, model: "test-model") {
                // consume
            }
            #expect(Bool(false), "Should have thrown an error")
        } catch let error as AIServiceError {
            #expect(error == .serverError)
        }
    }

    @Test("MockAIService conforms to AIServiceProtocol")
    func conformsToProtocol() {
        // Compile-time check: MockAIService conforms to AIServiceProtocol
        let service: any AIServiceProtocol = MockAIService()
        #expect(service is MockAIService)
    }
}
