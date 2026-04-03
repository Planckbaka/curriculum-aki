import AppIntents
import Foundation

// MARK: - Schedule Item Entity

/// Represents a single schedule item (a class session) for Shortcuts output.
struct ScheduleItemEntity: AppEntity {
    static var typeDisplayRepresentation = TypeDisplayRepresentation(
        name: "课程安排"
    )

    static var defaultQuery = ScheduleItemEntityQuery()

    var id: String
    var courseName: String
    var instructor: String
    var location: String
    var startTime: String
    var endTime: String
    var weekday: String

    var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(
            title: "\(courseName)",
            subtitle: "\(startTime)-\(endTime) \(weekday)"
        )
    }
}

// MARK: - Schedule Item Entity Query

struct ScheduleItemEntityQuery: EntityQuery {
    func entities(for identifiers: [String]) async -> [ScheduleItemEntity] {
        // Schedule item entities are transient; return empty for direct ID lookup.
        []
    }

    @MainActor
    func suggestedEntities() async -> [ScheduleItemEntity] {
        let items = ScheduleQueryHelper.fetchTodayItems()
        return items.map { $0.toEntity() }
    }
}

// MARK: - GetTodaySchedule Intent

/// Returns today's course schedule list for use in Siri and Shortcuts.
struct GetTodaySchedule: AppIntent {
    static var title: LocalizedStringResource = "获取今日课程"
    static var description = IntentDescription("查询今天的所有课程安排")

    static var openAppWhenRun: Bool = false

    @MainActor
    func perform() async throws -> some IntentResult & ReturnsValue<[ScheduleItemEntity]> {
        let items = ScheduleQueryHelper.fetchTodayItems()
        let entities = items.map { $0.toEntity() }
        return .result(value: entities)
    }
}
