import Foundation
import Observation
import SwiftData

// MARK: - Schedule Analysis ViewModel

/// ViewModel for AI-powered schedule analysis.
/// Analyzes the current schedule for free slots, density, conflicts, and optimization suggestions.
@MainActor
@Observable
final class ScheduleAnalysisViewModel {

    // MARK: - State

    var responseText = ""
    var isStreaming = false
    var errorMessage: String?

    /// Currently selected analysis mode.
    var analysisMode: ScheduleAnalysisMode = .overview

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

    // MARK: - Analyze Schedule

    /// Run schedule analysis using AI streaming.
    func analyzeSchedule(courses: [Course], currentWeek: Int) async {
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
        let systemPrompt = buildSystemPrompt()
        let userPrompt = buildUserPrompt(courses: courses, currentWeek: currentWeek)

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

    // MARK: - Reset

    func resetState() {
        responseText = ""
        errorMessage = nil
        isStreaming = false
    }

    // MARK: - Save Conversation

    /// Persist the analysis conversation to SwiftData.
    func saveConversation() {
        guard let context = modelContext else { return }
        let response = responseText
        guard !response.isEmpty else { return }

        let conversation = AIConversation(
            title: "课表分析",
            conversationType: .scheduleAnalysis
        )
        context.insert(conversation)

        let userMsg = AIChatMessage(
            role: .user,
            content: "分析当前课表",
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

    // MARK: - Schedule Metrics (Local Analysis)

    /// A single free time slot in the schedule.
    struct FreeSlot: Sendable {
        let startHour: Int
        let startMinute: Int
        let endHour: Int
        let endMinute: Int
    }

    /// Free slots for a single weekday.
    struct DayFreeSlots: Sendable {
        let weekday: Int
        let slots: [FreeSlot]
    }

    /// A pair of conflicting courses.
    struct ConflictPair: Sendable {
        let item1: String
        let item2: String
        let weekday: Int
    }

    /// Busiest day information.
    struct BusiestDayInfo: Sendable {
        let weekday: Int
        let hours: Double
    }

    /// Compute local schedule metrics for display without AI.
    struct ScheduleMetrics: Sendable {
        let totalCourses: Int
        let totalScheduleItems: Int
        let weekdaysUsed: Int
        let averageDailyHours: Double
        let busiestDay: BusiestDayInfo?
        let freeSlotsByDay: [DayFreeSlots]
        let conflictPairs: [ConflictPair]
    }

    /// Calculate schedule metrics from courses and schedule items.
    static func calculateMetrics(courses: [Course], currentWeek: Int) -> ScheduleMetrics {
        let allItems = courses.flatMap { $0.scheduleItems }

        // Weekdays used
        let usedWeekdays = Set(allItems.map(\.weekday))

        // Hours per weekday
        var hoursByWeekday: [Int: Double] = [:]
        for item in allItems {
            guard item.startWeek <= currentWeek,
                  item.endWeek >= currentWeek,
                  ConflictDetector.weekTypeActive(item.weekType, forWeek: currentWeek) else {
                continue
            }
            let durationMinutes = (item.endHour * 60 + item.endMinute) - (item.startHour * 60 + item.startMinute)
            hoursByWeekday[item.weekday, default: 0] += Double(durationMinutes) / 60.0
        }

        // Busiest day
        let busiestEntry = hoursByWeekday.max { $0.value < $1.value }

        // Average daily hours (across used weekdays)
        let totalHours = hoursByWeekday.values.reduce(0, +)
        let avgDaily = usedWeekdays.isEmpty ? 0 : totalHours / Double(usedWeekdays.count)

        // Free slots per weekday (8:00-21:00 range)
        var freeSlotsResult: [DayFreeSlots] = []
        for weekday in 1...7 {
            let dayItems = allItems.filter { item in
                item.weekday == weekday &&
                item.startWeek <= currentWeek &&
                item.endWeek >= currentWeek &&
                ConflictDetector.weekTypeActive(item.weekType, forWeek: currentWeek)
            }.sorted {
                ($0.startHour * 60 + $0.startMinute) < ($1.startHour * 60 + $1.startMinute)
            }

            var slots: [FreeSlot] = []
            var cursor = 8 * 60 // 8:00 in minutes

            for item in dayItems {
                let itemStart = item.startHour * 60 + item.startMinute
                if cursor < itemStart {
                    slots.append(FreeSlot(
                        startHour: cursor / 60,
                        startMinute: cursor % 60,
                        endHour: itemStart / 60,
                        endMinute: itemStart % 60
                    ))
                }
                let itemEnd = item.endHour * 60 + item.endMinute
                cursor = max(cursor, itemEnd)
            }

            // Remaining slot after last class until 21:00
            if cursor < 21 * 60 {
                slots.append(FreeSlot(
                    startHour: cursor / 60,
                    startMinute: cursor % 60,
                    endHour: 21,
                    endMinute: 0
                ))
            }

            freeSlotsResult.append(DayFreeSlots(weekday: weekday, slots: slots))
        }

        // Conflict detection
        var conflictPairs: [ConflictPair] = []
        for i in allItems.indices {
            for j in (i + 1)..<allItems.count {
                let item1 = allItems[i]
                let item2 = allItems[j]
                if ConflictDetector.hasConflict(item1, item2, currentWeek: currentWeek) {
                    let name1 = item1.course?.name ?? "未知"
                    let name2 = item2.course?.name ?? "未知"
                    conflictPairs.append(ConflictPair(item1: name1, item2: name2, weekday: item1.weekday))
                }
            }
        }

        return ScheduleMetrics(
            totalCourses: courses.count,
            totalScheduleItems: allItems.count,
            weekdaysUsed: usedWeekdays.count,
            averageDailyHours: avgDaily,
            busiestDay: busiestEntry.map { BusiestDayInfo(weekday: $0.key, hours: $0.value) },
            freeSlotsByDay: freeSlotsResult,
            conflictPairs: conflictPairs
        )
    }

    // MARK: - System Prompt

    private func buildSystemPrompt() -> String {
        switch analysisMode {
        case .overview:
            return overviewSystemPrompt
        case .freeSlots:
            return freeSlotsSystemPrompt
        case .conflicts:
            return conflictsSystemPrompt
        case .optimize:
            return optimizeSystemPrompt
        }
    }

    private var overviewSystemPrompt: String {
        """
        你是一位专业的课表分析助手。用户会提供当前的完整课表信息，你需要生成一份全面的课表分析报告。

        要求：
        1. 用中文输出
        2. 包含课表总体评价（课程数量、时间分布合理性）
        3. 分析每日课程密度，指出哪天最忙、哪天最空闲
        4. 分析课程时间分布是否均衡
        5. 指出课表中的潜在问题（如连续上课时间过长、午休时间不足等）
        6. 给出总体建议（2-3条）
        7. 使用清晰的标题和列表格式
        8. 保持分析客观实用，语气友好
        """
    }

    private var freeSlotsSystemPrompt: String {
        """
        你是一位专业的课表分析助手。用户会提供当前的完整课表信息，你需要分析空闲时段并给出学习建议。

        要求：
        1. 用中文输出
        2. 列出每天的空闲时段（上午、下午、晚间的可用时间块）
        3. 标注哪些时段最适合自习（连续2小时以上的空闲段）
        4. 推荐合理的自习安排（根据空闲时段的分布）
        5. 建议每个空闲时段适合做什么（预习、复习、作业、休息等）
        6. 使用清晰的标题和列表格式
        7. 考虑学习效率规律（上午精力充沛适合重难点，下午适合练习等）
        """
    }

    private var conflictsSystemPrompt: String {
        """
        你是一位专业的课表分析助手。用户会提供当前的完整课表信息，你需要检查课程时间冲突并给出解决方案。

        要求：
        1. 用中文输出
        2. 检查所有课程的时间是否有冲突（同一天同一时间段有两门课）
        3. 如果发现冲突，列出具体的冲突课程和时间段
        4. 分析冲突的严重程度（完全重叠还是部分重叠）
        5. 给出解决冲突的建议（调课、更换班级等）
        6. 如果没有冲突，确认课表无冲突并给出提示
        7. 使用清晰的标题和列表格式
        """
    }

    private var optimizeSystemPrompt: String {
        """
        你是一位专业的课表优化助手。用户会提供当前的完整课表信息，你需要给出课表优化建议。

        要求：
        1. 用中文输出
        2. 分析当前课表的结构合理性
        3. 评估课程时间安排的学习效率（是否有充足的休息和自习时间）
        4. 建议如何优化课表（如果可以调整某些课程时间的话）
        5. 提供每周学习计划建议（结合课表和自习时间）
        6. 给出3-5条具体的优化建议
        7. 使用清晰的标题和列表格式
        8. 考虑学生的学习生活平衡
        """
    }

    // MARK: - User Prompt

    private func buildUserPrompt(courses: [Course], currentWeek: Int) -> String {
        let metrics = Self.calculateMetrics(courses: courses, currentWeek: currentWeek)

        var prompt = "当前课表数据（第\(currentWeek)周）：\n"

        if courses.isEmpty {
            prompt += "\n暂无课程数据。"
            return prompt
        }

        for course in courses {
            prompt += "\n【\(course.name)】"
            if !course.instructor.isEmpty {
                prompt += " 教师：\(course.instructor)"
            }
            if !course.location.isEmpty {
                prompt += " 地点：\(course.location)"
            }

            for item in course.scheduleItems {
                let weekday = Weekday(rawValue: item.weekday)?.displayName ?? "未知"
                let timeStr = String(
                    format: "%d:%02d-%d:%02d",
                    item.startHour, item.startMinute,
                    item.endHour, item.endMinute
                )
                let weekType = item.weekType.displayName
                prompt += "\n  - \(weekday) \(timeStr) (\(weekType), 第\(item.startWeek)-\(item.endWeek)周)"
            }
        }

        prompt += "\n\n课表统计："
        prompt += "\n- 总课程数：\(metrics.totalCourses)"
        prompt += "\n- 总排课条目：\(metrics.totalScheduleItems)"
        prompt += "\n- 上课天数：\(metrics.weekdaysUsed)天/周"
        prompt += "\n- 日均课时：\(String(format: "%.1f", metrics.averageDailyHours))小时"

        if let busiest = metrics.busiestDay {
            let dayName = Weekday(rawValue: busiest.weekday)?.displayName ?? "未知"
            prompt += "\n- 最忙的一天：\(dayName)（\(String(format: "%.1f", busiest.hours))小时）"
        }

        if !metrics.conflictPairs.isEmpty {
            prompt += "\n\n检测到冲突："
            for conflict in metrics.conflictPairs {
                let dayName = Weekday(rawValue: conflict.weekday)?.displayName ?? "未知"
                prompt += "\n- \(conflict.item1) 与 \(conflict.item2) 在\(dayName)有时间冲突"
            }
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

// MARK: - Schedule Analysis Mode

enum ScheduleAnalysisMode: String, CaseIterable, Sendable {
    case overview
    case freeSlots
    case conflicts
    case optimize

    var displayName: String {
        switch self {
        case .overview: "综合分析"
        case .freeSlots: "空闲时段"
        case .conflicts: "冲突检测"
        case .optimize: "优化建议"
        }
    }

    var icon: String {
        switch self {
        case .overview: "chart.bar"
        case .freeSlots: "calendar.badge.clock"
        case .conflicts: "exclamationmark.triangle"
        case .optimize: "wand.and.stars"
        }
    }

    var description: String {
        switch self {
        case .overview: "全面分析课表结构和时间分布"
        case .freeSlots: "找出空闲时段，推荐自习安排"
        case .conflicts: "检测课程时间冲突"
        case .optimize: "获取课表优化和学习计划建议"
        }
    }
}
