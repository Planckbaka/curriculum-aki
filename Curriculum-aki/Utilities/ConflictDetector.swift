import Foundation

/// Detects time conflicts between schedule items.
struct ConflictDetector {
    /// Check if two schedule items conflict on the given week.
    static func hasConflict(
        _ item1: ScheduleItem,
        _ item2: ScheduleItem,
        currentWeek: Int
    ) -> Bool {
        guard item1.weekday == item2.weekday else { return false }
        guard weeksOverlap(item1, item2, currentWeek: currentWeek) else { return false }
        return timeOverlaps(
            start1: item1.startHour * 60 + item1.startMinute,
            end1: item1.endHour * 60 + item1.endMinute,
            start2: item2.startHour * 60 + item2.startMinute,
            end2: item2.endHour * 60 + item2.endMinute
        )
    }

    /// Check if a new schedule item conflicts with any existing items.
    /// Returns the list of conflicting items (excluding the candidate itself).
    static func findConflicts(
        candidate: ScheduleItem,
        existing: [ScheduleItem],
        currentWeek: Int
    ) -> [ScheduleItem] {
        existing.filter { existingItem in
            guard existingItem.id != candidate.id else { return false }
            return hasConflict(candidate, existingItem, currentWeek: currentWeek)
        }
    }

    /// Check if two items' week ranges overlap for the given week.
    static func weeksOverlap(
        _ item1: ScheduleItem,
        _ item2: ScheduleItem,
        currentWeek: Int
    ) -> Bool {
        let rangeOverlap = item1.startWeek <= item2.endWeek &&
            item2.startWeek <= item1.endWeek
        guard rangeOverlap else { return false }

        let weekInItem1 = currentWeek >= item1.startWeek && currentWeek <= item1.endWeek
        let weekInItem2 = currentWeek >= item2.startWeek && currentWeek <= item2.endWeek
        guard weekInItem1 && weekInItem2 else { return false }

        return weekTypeActive(item1.weekType, forWeek: currentWeek) &&
            weekTypeActive(item2.weekType, forWeek: currentWeek)
    }

    /// Check if the week type is active for the given week number.
    static func weekTypeActive(_ weekType: WeekType, forWeek week: Int) -> Bool {
        switch weekType {
        case .all:
            return true
        case .odd:
            return week % 2 == 1
        case .even:
            return week % 2 == 0
        }
    }

    /// Check if two time ranges overlap (times in minutes from midnight).
    static func timeOverlaps(
        start1: Int, end1: Int,
        start2: Int, end2: Int
    ) -> Bool {
        start1 < end2 && start2 < end1
    }
}
