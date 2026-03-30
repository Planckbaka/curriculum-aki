import Foundation
import SwiftData

/// Week type for schedule items.
/// - "all" = every week
/// - "odd" = odd-numbered weeks only
/// - "even" = even-numbered weeks only
enum WeekType: String, Codable, CaseIterable, Sendable {
    case all = "all"
    case odd = "odd"
    case even = "even"

    var displayName: String {
        switch self {
        case .all: "每周"
        case .odd: "单周"
        case .even: "双周"
        }
    }
}

/// Weekday enum.
/// IMPORTANT: This uses 1 = Monday (ISO 8601 convention),
/// NOT Apple's Calendar convention where 1 = Sunday.
enum Weekday: Int, Codable, CaseIterable, Sendable, Identifiable {
    case monday = 1
    case tuesday = 2
    case wednesday = 3
    case thursday = 4
    case friday = 5
    case saturday = 6
    case sunday = 7

    var id: Int { rawValue }

    var displayName: String {
        switch self {
        case .monday: "周一"
        case .tuesday: "周二"
        case .wednesday: "周三"
        case .thursday: "周四"
        case .friday: "周五"
        case .saturday: "周六"
        case .sunday: "周日"
        }
    }
}

@Model
final class ScheduleItem {
    var id: UUID
    /// Day of week: 1=Monday, 2=Tuesday, ..., 7=Sunday (ISO 8601, NOT Calendar's 1=Sunday)
    var weekday: Int
    var startHour: Int
    var startMinute: Int
    var endHour: Int
    var endMinute: Int
    var weekType: WeekType
    var startWeek: Int
    var endWeek: Int

    var course: Course?

    init(
        weekday: Int,
        startHour: Int,
        startMinute: Int = 0,
        endHour: Int,
        endMinute: Int = 0,
        weekType: WeekType = .all,
        startWeek: Int = 1,
        endWeek: Int = 16
    ) {
        self.id = UUID()
        self.weekday = weekday
        self.startHour = startHour
        self.startMinute = startMinute
        self.endHour = endHour
        self.endMinute = endMinute
        self.weekType = weekType
        self.startWeek = startWeek
        self.endWeek = endWeek
    }
}

// MARK: - Validation

extension ScheduleItem {
    var isValid: Bool {
        guard (1...7).contains(weekday) else { return false }
        guard startHour >= 0 && startHour <= 23 else { return false }
        guard endHour >= 0 && endHour <= 23 else { return false }
        guard startMinute >= 0 && startMinute <= 59 else { return false }
        guard endMinute >= 0 && endMinute <= 59 else { return false }
        let startTotal = startHour * 60 + startMinute
        let endTotal = endHour * 60 + endMinute
        guard startTotal < endTotal else { return false }
        guard startWeek > 0 && endWeek > 0 else { return false }
        guard startWeek <= endWeek else { return false }
        return true
    }
}
