import Foundation
import SwiftData

// MARK: - Lightweight Schedule Data

/// A lightweight representation of a schedule item for App Intents.
/// This avoids depending on SharedScheduleItem in the Intents layer.
struct IntentScheduleItem: Sendable {
    let id: UUID
    let courseName: String
    let instructor: String
    let location: String
    let weekday: Int
    let startHour: Int
    let startMinute: Int
    let endHour: Int
    let endMinute: Int

    var startTimeFormatted: String {
        String(format: "%02d:%02d", startHour, startMinute)
    }

    var endTimeFormatted: String {
        String(format: "%02d:%02d", endHour, endMinute)
    }

    var startMinutesFromMidnight: Int {
        startHour * 60 + startMinute
    }

    var weekdayName: String {
        Weekday(rawValue: weekday)?.displayName ?? ""
    }

    func toEntity() -> ScheduleItemEntity {
        ScheduleItemEntity(
            id: id.uuidString,
            courseName: courseName,
            instructor: instructor,
            location: location,
            startTime: startTimeFormatted,
            endTime: endTimeFormatted,
            weekday: weekdayName
        )
    }
}

// MARK: - Schedule Query Helper

/// Provides schedule query logic shared across App Intents.
///
/// This helper queries SwiftData directly, applying the same week-type
/// and time filtering logic used in ScheduleDataService.
enum ScheduleQueryHelper {
    // MARK: - Fetch Today's Items

    @MainActor
    static func fetchTodayItems() -> [IntentScheduleItem] {
        let context = ModelContextProvider.shared.context
        let today = Date()
        let weekday = today.mondayBasedWeekday
        let currentWeek = currentWeekNumber(context: context)

        let descriptor = FetchDescriptor<ScheduleItem>(
            predicate: #Predicate { $0.weekday == weekday }
        )

        guard let allItems = try? context.fetch(descriptor) else {
            return []
        }

        return allItems.filter { item in
            item.startWeek <= currentWeek &&
            item.endWeek >= currentWeek &&
            ConflictDetector.weekTypeActive(item.weekType, forWeek: currentWeek)
        }.sorted { item1, item2 in
            (item1.startHour * 60 + item1.startMinute) <
                (item2.startHour * 60 + item2.startMinute)
        }.map { item in
            IntentScheduleItem(
                id: item.id,
                courseName: item.course?.name ?? "未知课程",
                instructor: item.course?.instructor ?? "",
                location: item.course?.location ?? "",
                weekday: item.weekday,
                startHour: item.startHour,
                startMinute: item.startMinute,
                endHour: item.endHour,
                endMinute: item.endMinute
            )
        }
    }

    // MARK: - Find Next Class

    @MainActor
    static func findNextClass() -> IntentScheduleItem? {
        let items = fetchTodayItems()
        let now = Date()
        let nowMinutes = now.hour * 60 + now.minute

        for item in items {
            if nowMinutes < item.startMinutesFromMidnight {
                return item
            }
        }

        return nil
    }

    // MARK: - Fetch Week Items

    @MainActor
    static func fetchWeekItems() -> [IntentScheduleItem] {
        let context = ModelContextProvider.shared.context
        let currentWeek = currentWeekNumber(context: context)

        let descriptor = FetchDescriptor<ScheduleItem>(
            sortBy: [SortDescriptor(\.weekday), SortDescriptor(\.startHour)]
        )

        guard let allItems = try? context.fetch(descriptor) else {
            return []
        }

        return allItems.filter { item in
            item.startWeek <= currentWeek &&
            item.endWeek >= currentWeek &&
            ConflictDetector.weekTypeActive(item.weekType, forWeek: currentWeek)
        }.sorted { item1, item2 in
            if item1.weekday != item2.weekday {
                return item1.weekday < item2.weekday
            }
            return (item1.startHour * 60 + item1.startMinute) <
                (item2.startHour * 60 + item2.startMinute)
        }.map { item in
            IntentScheduleItem(
                id: item.id,
                courseName: item.course?.name ?? "未知课程",
                instructor: item.course?.instructor ?? "",
                location: item.course?.location ?? "",
                weekday: item.weekday,
                startHour: item.startHour,
                startMinute: item.startMinute,
                endHour: item.endHour,
                endMinute: item.endMinute
            )
        }
    }

    // MARK: - Private

    @MainActor
    private static func currentWeekNumber(context: ModelContext) -> Int {
        let descriptor = FetchDescriptor<Semester>(
            predicate: #Predicate { $0.isCurrent == true }
        )
        guard let semester = try? context.fetch(descriptor).first else {
            return 1
        }
        let raw = Date().weekNumber(since: semester.startDate) ?? 1
        return max(1, min(raw, semester.totalWeeks))
    }
}
