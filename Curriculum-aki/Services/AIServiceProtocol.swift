import Foundation

// MARK: - Chat Message

/// A single message in the AI chat conversation.
struct ChatMessage: Sendable, Codable, Identifiable {
    let id: UUID
    let role: ChatRole
    var content: String

    init(id: UUID = UUID(), role: ChatRole, content: String) {
        self.id = id
        self.role = role
        self.content = content
    }

    /// Coding keys matching OpenAI-compatible API format.
    enum CodingKeys: String, CodingKey {
        case id, role, content
    }
}

// MARK: - Chat Role

/// Role of a participant in the chat conversation.
enum ChatRole: String, Sendable, Codable, CaseIterable {
    case system
    case user
    case assistant

    var displayName: String {
        switch self {
        case .system: "System"
        case .user: "User"
        case .assistant: "Assistant"
        }
    }
}

// MARK: - AI Service Protocol

/// Protocol defining the AI service contract.
///
/// Conforming types must be `Sendable` to work across actor boundaries.
/// Network I/O runs on the cooperative thread pool (not @MainActor).
protocol AIServiceProtocol: Sendable {
    /// Send a non-streaming chat request and return the full response.
    func sendChat(messages: [ChatMessage], model: String) async throws -> String

    /// Send a streaming chat request, yielding content deltas.
    func streamChat(messages: [ChatMessage], model: String) -> AsyncThrowingStream<String, any Error>
}
