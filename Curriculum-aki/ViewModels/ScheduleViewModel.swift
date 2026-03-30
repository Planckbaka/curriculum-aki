import Foundation
import Observation
import SwiftData

@MainActor
@Observable
final class ScheduleViewModel {
    // MARK: - State
    var selectedWeek = 1
    var selectedDate = Date()
    var displayMode: ScheduleDisplayMode = .week

    // MARK: - Computed

    /// Filter schedule items for the given weekday and current selected week.
    func scheduleItems(
        for weekday: Int,
        from allItems: [ScheduleItem]
    ) -> [ScheduleItem] {
        allItems.filter { item in
            item.weekday == weekday &&
            item.startWeek <= selectedWeek &&
            item.endWeek >= selectedWeek &&
            ConflictDetector.weekTypeActive(item.weekType, forWeek: selectedWeek)
        }
    }

    /// Filter schedule items for a specific date.
    func scheduleItems(
        for date: Date,
        from allItems: [ScheduleItem]
    ) -> [ScheduleItem] {
        let weekday = date.mondayBasedWeekday
        let items = scheduleItems(for: weekday, from: allItems)
        return items.sorted { item1, item2 in
            (item1.startHour * 60 + item1.startMinute) <
                (item2.startHour * 60 + item2.startMinute)
        }
    }

    /// Calculate current week number from semester start date.
    func currentWeekNumber(from semesterStart: Date?) -> Int {
        guard let start = semesterStart else { return 1 }
        return Date().weekNumber(since: start) ?? 1
    }
}

// MARK: - Display Mode

enum ScheduleDisplayMode: String, CaseIterable, Sendable {
    case week
    case day

    var displayName: String {
        switch self {
        case .week: "周视图"
        case .day: "日视图"
        }
    }

    var systemImage: String {
        switch self {
        case .week: "calendar"
        case .day: "list.bullet"
        }
    }
}
