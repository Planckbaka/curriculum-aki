import Foundation
import Observation
import SwiftData
import OSLog

// MARK: - Course Summary ViewModel

/// ViewModel for generating AI-powered course summaries and exam review suggestions.
@MainActor
@Observable
final class CourseSummaryViewModel {

    // MARK: - State

    var responseText = ""
    var isStreaming = false
    var errorMessage: String?

    // MARK: - Dependencies

    private let keychain: KeychainService
    private var modelContext: ModelContext?
    private var streamTask: Task<Void, Never>?

    // MARK: - Init

    init(keychain: KeychainService) {
        self.keychain = keychain
    }

    // MARK: - Configure

    func configure(modelContext: ModelContext) {
        self.modelContext = modelContext
    }

    // MARK: - Generate Summary

    /// Generate a learning note summary for the given course.
    func generateSummary(for course: Course) async {
        // Cancel any previous streaming task
        stopStreaming()

        responseText = ""
        errorMessage = nil
        isStreaming = true

        guard let service = await buildAIService() else {
            errorMessage = "请先在设置中配置 AI API Key"
            isStreaming = false
            return
        }

        let model = await Self.selectedModel(keychain: keychain)
        let systemPrompt = Self.buildSummarySystemPrompt()
        let userPrompt = Self.buildUserPrompt(for: course)

        let messages = [
            ChatMessage(role: .system, content: systemPrompt),
            ChatMessage(role: .user, content: userPrompt),
        ]

        streamTask = Task { [weak self] in
            guard let self else { return }

            do {
                for try await chunk in service.streamChat(messages: messages, model: model) {
                    try Task.checkCancellation()
                    self.responseText += chunk
                }
            } catch is CancellationError {
                // Silently ignore cancellation
            } catch {
                self.errorMessage = Self.friendlyErrorMessage(error)
            }

            self.isStreaming = false
        }
    }

    // MARK: - Generate Exam Review

    /// Generate exam review suggestions for the given course.
    func generateExamReview(for course: Course) async {
        // Cancel any previous streaming task
        stopStreaming()

        responseText = ""
        errorMessage = nil
        isStreaming = true

        guard let service = await buildAIService() else {
            errorMessage = "请先在设置中配置 AI API Key"
            isStreaming = false
            return
        }

        let model = await Self.selectedModel(keychain: keychain)
        let systemPrompt = Self.buildExamReviewSystemPrompt()
        let userPrompt = Self.buildUserPrompt(for: course)

        let messages = [
            ChatMessage(role: .system, content: systemPrompt),
            ChatMessage(role: .user, content: userPrompt),
        ]

        streamTask = Task { [weak self] in
            guard let self else { return }

            do {
                for try await chunk in service.streamChat(messages: messages, model: model) {
                    try Task.checkCancellation()
                    self.responseText += chunk
                }
            } catch is CancellationError {
                // Silently ignore cancellation
            } catch {
                self.errorMessage = Self.friendlyErrorMessage(error)
            }

            self.isStreaming = false
        }
    }

    // MARK: - Stop Streaming

    func stopStreaming() {
        streamTask?.cancel()
        streamTask = nil
    }

    // MARK: - Save Conversation

    /// Persist the summary conversation to SwiftData.
    func saveConversation(courseName: String) {
        guard let context = modelContext else { return }
        let response = responseText
        guard !response.isEmpty else { return }

        let conversation = AIConversation(
            title: "\(courseName) - 摘要",
            conversationType: .courseSummary
        )
        context.insert(conversation)

        let userMsg = AIChatMessage(
            role: .user,
            content: "生成「\(courseName)」的学习摘要",
            conversation: conversation
        )
        context.insert(userMsg)

        let assistantMsg = AIChatMessage(
            role: .assistant,
            content: response,
            conversation: conversation
        )
        context.insert(assistantMsg)

        conversation.updatedAt = Date()
        try? context.save()
    }

    // MARK: - Reset

    func resetState() {
        responseText = ""
        errorMessage = nil
        isStreaming = false
    }

    // MARK: - System Prompts

    private static func buildSummarySystemPrompt() -> String {
        """
        你是一位专业的学习助手。用户会提供一门课程的基本信息，你需要生成一份简洁实用的学习笔记摘要。

        要求：
        1. 用中文输出
        2. 包含课程概述（2-3句话）
        3. 列出主要知识点（3-5个要点）
        4. 提供学习方法建议（2-3条）
        5. 使用清晰的标题和列表格式
        6. 内容应基于课程名称和类型进行合理推断
        7. 不要编造过于具体的内容，保持通用但有价值的建议
        """
    }

    private static func buildExamReviewSystemPrompt() -> String {
        """
        你是一位专业的考试复习辅导助手。用户会提供一门课程的基本信息，你需要生成一份实用的考试复习建议。

        要求：
        1. 用中文输出
        2. 包含复习重点分析（3-5个核心主题）
        3. 提供复习时间规划建议
        4. 推荐复习方法和技巧
        5. 列出可能的考试题型和应对策略
        6. 使用清晰的标题和列表格式
        7. 内容应基于课程名称和类型进行合理推断
        8. 给出鼓励性的结束语
        """
    }

    private static func buildUserPrompt(for course: Course) -> String {
        var prompt = "课程名称：\(course.name)"

        if !course.instructor.isEmpty {
            prompt += "\n授课教师：\(course.instructor)"
        }

        if !course.location.isEmpty {
            prompt += "\n上课地点：\(course.location)"
        }

        if !course.scheduleItems.isEmpty {
            let scheduleDescriptions = course.scheduleItems.map { item in
                let weekday = Weekday(rawValue: item.weekday)?.displayName ?? ""
                let timeStr = String(
                    format: "%d:%02d-%d:%02d",
                    item.startHour, item.startMinute,
                    item.endHour, item.endMinute
                )
                let weekType = item.weekType.displayName
                return "\(weekday) \(timeStr) (\(weekType), 第\(item.startWeek)-\(item.endWeek)周)"
            }
            prompt += "\n上课时间：\n" + scheduleDescriptions.joined(separator: "\n")
        }

        return prompt
    }

    // MARK: - Helpers

    private func buildAIService() async -> ZhipuAIService? {
        let apiKey = await keychain.string(for: .apiKey) ?? ""
        let baseURL = await keychain.string(for: .baseURL)
            ?? "https://open.bigmodel.cn/api/paas/v4"

        guard !apiKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return nil
        }

        return ZhipuAIService(baseURL: baseURL, apiKey: apiKey)
    }

    private static func selectedModel(keychain: KeychainService) async -> String {
        await keychain.string(for: .selectedModel) ?? AIModel.defaultModel.rawValue
    }

    private static func friendlyErrorMessage(_ error: Error) -> String {
        if let aiError = error as? AIServiceError {
            return aiError.errorDescription ?? "AI 服务错误"
        }
        if let appError = error as? AppError {
            return appError.errorDescription ?? "操作失败"
        }
        return "请求失败：\(error.localizedDescription)"
    }
}
