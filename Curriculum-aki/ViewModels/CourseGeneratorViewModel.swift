import Foundation
import Observation
import SwiftData
import OSLog

// MARK: - Course Generator ViewModel

/// ViewModel for the AI course generator feature.
/// Manages natural language input, AI streaming, JSON parsing, and form pre-fill.
@MainActor
@Observable
final class CourseGeneratorViewModel {

    // MARK: - State

    var inputText = ""
    var responseText = ""
    var isStreaming = false
    var errorMessage: String?

    /// Parsed course result from AI response.
    private(set) var parsedCourse: ParsedCourseData?

    /// Whether the parsed result is valid and ready for confirmation.
    var hasParsedResult: Bool {
        parsedCourse != nil
    }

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

    // MARK: - Send Message

    /// Send natural language input to AI for course parsing.
    func sendMessage() async {
        let text = inputText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }

        // Cancel any previous streaming task
        stopStreaming()

        // Reset state
        responseText = ""
        errorMessage = nil
        parsedCourse = nil
        isStreaming = true

        // Build AI service
        guard let service = await buildAIService() else {
            errorMessage = "请先在设置中配置 AI API Key"
            isStreaming = false
            return
        }

        let systemPrompt = Self.buildSystemPrompt()
        let model = await Self.selectedModel(keychain: keychain)

        let messages = [
            ChatMessage(role: .system, content: systemPrompt),
            ChatMessage(role: .user, content: text),
        ]

        streamTask = Task { [weak self] in
            guard let self else { return }

            do {
                for try await chunk in service.streamChat(messages: messages, model: model) {
                    try Task.checkCancellation()
                    self.responseText += chunk
                }

                let finalResponse = self.responseText
                self.parsedCourse = Self.parseCourseJSON(from: finalResponse)

                if self.parsedCourse == nil {
                    Logger.ai.warning("Failed to parse course JSON from AI response")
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

    /// Cancel the current streaming request.
    func stopStreaming() {
        streamTask?.cancel()
        streamTask = nil
    }

    // MARK: - Save Parsed Course

    /// Save the parsed course data into SwiftData.
    func saveParsedCourse(semester: Semester?) throws {
        guard let parsed = parsedCourse else {
            throw AppError.validation("没有可保存的课程数据")
        }
        guard let context = modelContext else {
            throw AppError.validation("数据库未初始化")
        }

        let course = Course(
            name: parsed.name,
            instructor: parsed.instructor,
            location: parsed.location,
            colorHex: AppConstants.defaultColorHex
        )
        course.semester = semester
        context.insert(course)

        let item = ScheduleItem(
            weekday: parsed.weekday,
            startHour: parsed.startHour,
            startMinute: parsed.startMinute,
            endHour: parsed.endHour,
            endMinute: parsed.endMinute,
            weekType: parsed.weekType,
            startWeek: parsed.startWeek,
            endWeek: parsed.endWeek
        )
        item.course = course
        context.insert(item)

        try context.save()
    }

    // MARK: - Save Conversation

    /// Persist the conversation to SwiftData.
    func saveConversation() {
        guard let context = modelContext else { return }
        let input = inputText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !input.isEmpty else { return }

        let conversation = AIConversation(
            title: String(input.prefix(30)),
            conversationType: .courseGenerator
        )
        context.insert(conversation)

        let userMsg = AIChatMessage(role: .user, content: input, conversation: conversation)
        context.insert(userMsg)

        let response = responseText
        if !response.isEmpty {
            let assistantMsg = AIChatMessage(role: .assistant, content: response, conversation: conversation)
            context.insert(assistantMsg)
        }

        conversation.updatedAt = Date()
        try? context.save()
    }

    // MARK: - Reset

    /// Reset all state for a new conversation.
    func resetConversation() {
        inputText = ""
        responseText = ""
        errorMessage = nil
        parsedCourse = nil
        isStreaming = false
    }

    // MARK: - System Prompt

    /// Build the system prompt that instructs AI to parse natural language into course JSON.
    private static func buildSystemPrompt() -> String {
        """
        你是一个课程表解析助手。用户会用自然语言描述课程信息，你需要将其解析为结构化的 JSON 数据。

        输出格式要求：只输出一个 JSON 对象，不要输出任何其他文字说明。

        JSON schema:
        {
            "name": "string (课程名称)",
            "instructor": "string (教师姓名，如未提及则为空字符串)",
            "location": "string (上课地点，如未提及则为空字符串)",
            "weekday": 1-7,
            "startHour": 8-21,
            "startMinute": 0 或 30,
            "endHour": 8-21,
            "endMinute": 0 或 30,
            "weekType": "all" 或 "odd" 或 "even",
            "startWeek": 1-20 (起始周次，默认为1),
            "endWeek": 1-20 (结束周次，默认为16)
        }

        星期映射规则：
        - 周一=1, 周二=2, 周三=3, 周四=4, 周五=5, 周六=6, 周日=7
        - 星期一=1, 星期二=2, ..., 星期日=7
        - Monday=1, Tuesday=2, ..., Sunday=7

        常见时间表达映射：
        - "第一二节" 或 "第1-2节" → 8:00-9:40
        - "第三四节" 或 "第3-4节" → 10:00-11:40
        - "第五六节" 或 "第5-6节" → 14:00-15:40
        - "第七八节" 或 "第7-8节" → 16:00-17:40
        - "晚上" 或 "第九十节" → 19:00-20:40
        - "上午8点" → startHour=8, startMinute=0
        - "下午3点" 或 "下午15点" → startHour=15, startMinute=0
        - "下午3:30" → startHour=15, startMinute=30
        - "上午" 默认 → startHour=8
        - "下午" 默认 → startHour=14

        周次规则：
        - "每周" 或 未提及 → weekType="all", startWeek=1, endWeek=16
        - "单周" → weekType="odd"
        - "双周" → weekType="even"
        - "第1-16周" → startWeek=1, endWeek=16
        - "第3-14周" → startWeek=3, endWeek=14

        示例输入："周二下午3点有高数，在教一301，王老师"
        示例输出：
        {"name":"高等数学","instructor":"王老师","location":"教一301","weekday":2,"startHour":15,"startMinute":0,"endHour":16,"endMinute":40,"weekType":"all","startWeek":1,"endWeek":16}

        请严格按照 JSON 格式输出，不要包含任何其他文字。
        """
    }

    // MARK: - JSON Parsing

    /// Parse AI response text into structured course data with error tolerance.
    private static func parseCourseJSON(from text: String) -> ParsedCourseData? {
        // Try to extract JSON from the response (AI may wrap it in markdown code blocks)
        let jsonString = extractJSON(from: text)
        guard let data = jsonString.data(using: .utf8) else {
            return nil
        }

        guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            return nil
        }

        let name = json["name"] as? String ?? ""
        let instructor = json["instructor"] as? String ?? ""
        let location = json["location"] as? String ?? ""

        guard let weekday = json["weekday"] as? Int,
              let startHour = json["startHour"] as? Int,
              let endHour = json["endHour"] as? Int else {
            return nil
        }

        let startMinute = json["startMinute"] as? Int ?? 0
        let endMinute = json["endMinute"] as? Int ?? 0

        let weekTypeString = json["weekType"] as? String ?? "all"
        let weekType: WeekType
        switch weekTypeString {
        case "odd": weekType = .odd
        case "even": weekType = .even
        default: weekType = .all
        }

        let startWeek = json["startWeek"] as? Int ?? 1
        let endWeek = json["endWeek"] as? Int ?? 16

        guard !name.isEmpty,
              (1...7).contains(weekday),
              startHour >= 0, startHour <= 23,
              endHour >= 0, endHour <= 23,
              startHour < endHour else {
            return nil
        }

        return ParsedCourseData(
            name: name,
            instructor: instructor,
            location: location,
            weekday: weekday,
            startHour: startHour,
            startMinute: startMinute,
            endHour: endHour,
            endMinute: endMinute,
            weekType: weekType,
            startWeek: startWeek,
            endWeek: endWeek
        )
    }

    /// Extract JSON string from text that may contain markdown code blocks.
    private static func extractJSON(from text: String) -> String {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)

        // Try to find JSON in markdown code block: ```json ... ```
        if let range = trimmed.range(of: "```json") {
            let afterBlock = trimmed[range.upperBound...]
            if let endRange = afterBlock.range(of: "```") {
                return String(afterBlock[..<endRange.lowerBound])
                    .trimmingCharacters(in: .whitespacesAndNewlines)
            }
        }

        // Try to find JSON in generic code block: ``` ... ```
        if let range = trimmed.range(of: "```") {
            let afterBlock = trimmed[range.upperBound...]
            if let endRange = afterBlock.range(of: "```") {
                return String(afterBlock[..<endRange.lowerBound])
                    .trimmingCharacters(in: .whitespacesAndNewlines)
            }
        }

        // Try to find JSON object directly: { ... }
        if let startIndex = trimmed.firstIndex(of: "{"),
           let endIndex = trimmed.lastIndex(of: "}") {
            return String(trimmed[startIndex...endIndex])
        }

        return trimmed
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
        let savedModel = await keychain.string(for: .selectedModel) ?? AIModel.defaultModel.rawValue
        return savedModel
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

// MARK: - Parsed Course Data

/// Structured course data parsed from AI response.
struct ParsedCourseData: Sendable {
    let name: String
    let instructor: String
    let location: String
    let weekday: Int
    let startHour: Int
    let startMinute: Int
    let endHour: Int
    let endMinute: Int
    let weekType: WeekType
    let startWeek: Int
    let endWeek: Int

    /// Human-readable weekday name.
    var weekdayName: String {
        Weekday(rawValue: weekday)?.displayName ?? "未知"
    }

    /// Formatted time range string.
    var timeRange: String {
        String(format: "%d:%02d - %d:%02d", startHour, startMinute, endHour, endMinute)
    }

    /// Formatted week range string.
    var weekRange: String {
        weekType == .all
            ? "第\(startWeek)-\(endWeek)周"
            : "\(weekType.displayName) 第\(startWeek)-\(endWeek)周"
    }
}
