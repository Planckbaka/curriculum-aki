import AppIntents
import Foundation

// MARK: - GetNextClass Intent

/// Returns the next upcoming class for use in Siri and Shortcuts.
struct GetNextClass: AppIntent {
    static var title: LocalizedStringResource = "获取下一节课"
    static var description = IntentDescription("查询下一节即将开始的课程")

    static var openAppWhenRun: Bool = false

    @MainActor
    func perform() async throws -> some IntentResult & ReturnsValue<ScheduleItemEntity?> {
        let item = ScheduleQueryHelper.findNextClass()
        let entity = item?.toEntity()
        return .result(value: entity)
    }
}
