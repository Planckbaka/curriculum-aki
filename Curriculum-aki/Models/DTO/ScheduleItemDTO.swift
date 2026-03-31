import Foundation

/// Data transfer object for `ScheduleItem`, decoupled from SwiftData.
/// All week values are 1-based. Weekday uses ISO 8601 (1 = Monday).
struct ScheduleItemDTO: Codable, Sendable, Equatable {
    var weekday: Int
    var startHour: Int
    var startMinute: Int
    var endHour: Int
    var endMinute: Int
    var weekType: String // "all" | "odd" | "even"
    var startWeek: Int
    var endWeek: Int
}

// MARK: - Model <-> DTO Mapping

extension ScheduleItemDTO {
    /// Create a DTO from a SwiftData `ScheduleItem` model.
    init(from model: ScheduleItem) {
        self.weekday = model.weekday
        self.startHour = model.startHour
        self.startMinute = model.startMinute
        self.endHour = model.endHour
        self.endMinute = model.endMinute
        self.weekType = model.weekType.rawValue
        self.startWeek = model.startWeek
        self.endWeek = model.endWeek
    }

    /// Convert DTO back to a SwiftData `ScheduleItem` model.
    /// The `course` relationship must be set by the caller after creation.
    func toModel() -> ScheduleItem {
        ScheduleItem(
            weekday: weekday,
            startHour: startHour,
            startMinute: startMinute,
            endHour: endHour,
            endMinute: endMinute,
            weekType: WeekType(rawValue: weekType) ?? .all,
            startWeek: startWeek,
            endWeek: endWeek
        )
    }
}
