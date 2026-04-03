import AppIntents
import Foundation

// MARK: - GetWeekSchedule Intent

/// Returns this week's course schedule for use in Siri and Shortcuts.
struct GetWeekSchedule: AppIntent {
    static var title: LocalizedStringResource = "获取本周课程"
    static var description = IntentDescription("查询本周所有课程安排")

    static var openAppWhenRun: Bool = false

    @MainActor
    func perform() async throws -> some IntentResult & ReturnsValue<[ScheduleItemEntity]> {
        let items = ScheduleQueryHelper.fetchWeekItems()
        let entities = items.map { $0.toEntity() }
        return .result(value: entities)
    }
}
