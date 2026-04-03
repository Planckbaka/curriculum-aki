import Foundation
import SwiftData

/// Persistent storage for AI conversation messages.
@Model
final class AIConversation {
    var id: UUID
    var title: String
    var createdAt: Date
    var updatedAt: Date
    var conversationType: AIConversationType

    @Relationship(deleteRule: .cascade, inverse: \AIChatMessage.conversation)
    var messages: [AIChatMessage]

    init(
        title: String = "",
        conversationType: AIConversationType = .courseGenerator
    ) {
        self.id = UUID()
        self.title = title
        self.createdAt = Date()
        self.updatedAt = Date()
        self.conversationType = conversationType
        self.messages = []
    }
}

// MARK: - AI Conversation Type

enum AIConversationType: String, Codable, Sendable, CaseIterable {
    case courseGenerator
    case courseSummary
    case scheduleAnalysis

    var displayName: String {
        switch self {
        case .courseGenerator: "AI 排课助手"
        case .courseSummary: "课程摘要"
        case .scheduleAnalysis: "课表分析"
        }
    }
}

// MARK: - AI Chat Message

@Model
final class AIChatMessage {
    var id: UUID
    var role: ChatRole
    var content: String
    var createdAt: Date

    var conversation: AIConversation?

    init(
        role: ChatRole,
        content: String,
        conversation: AIConversation? = nil
    ) {
        self.id = UUID()
        self.role = role
        self.content = content
        self.createdAt = Date()
        self.conversation = conversation
    }
}
