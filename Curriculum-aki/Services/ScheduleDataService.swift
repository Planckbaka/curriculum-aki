import Foundation
import SwiftData
import OSLog

/// Service responsible for preparing and writing today's schedule data
/// to the shared App Group container for widget and Live Activity consumption.
///
/// Call `refreshSharedData()` whenever courses change or on app foreground.
struct ScheduleDataService {
    private static let logger = Logger(subsystem: "linmeiq.Curriculum-aki", category: "ScheduleData")

    /// Refresh the shared schedule data in App Group storage.
    /// - Parameters:
    ///   - context: The SwiftData ModelContext to query from.
    ///   - semesterStart: The current semester's start date (for week calculation).
    ///   - totalWeeks: The total weeks in the current semester.
    static func refreshSharedData(
        context: ModelContext,
        semesterStart: Date,
        totalWeeks: Int
    ) {
        let today = Date()
        let weekday = today.mondayBasedWeekday
        let currentWeek = today.weekNumber(since: semesterStart) ?? 1

        // Clamp week number to valid range
        let clampedWeek = max(1, min(currentWeek, totalWeeks))

        // Fetch schedule items for today
        let items = fetchTodayItems(
            context: context,
            weekday: weekday,
            currentWeek: clampedWeek
        )

        // Convert to shared items
        let sharedItems = items.map { item in
            SharedScheduleItem(
                id: item.id,
                courseName: item.course?.name ?? "未知课程",
                instructor: item.course?.instructor ?? "",
                location: item.course?.location ?? "",
                colorHex: item.course?.colorHex ?? AppConstants.defaultColorHex,
                weekday: item.weekday,
                startHour: item.startHour,
                startMinute: item.startMinute,
                endHour: item.endHour,
                endMinute: item.endMinute,
                weekType: item.weekType.rawValue,
                startWeek: item.startWeek,
                endWeek: item.endWeek
            )
        }

        // Fetch current semester name
        let semesterName = fetchCurrentSemesterName(context: context)

        // Write to shared storage
        let data = TodayScheduleData(items: sharedItems, semesterName: semesterName)
        writeToSharedStorage(data: data, currentWeek: clampedWeek, semesterStart: semesterStart, totalWeeks: totalWeeks)

        Self.logger.info("Refreshed shared data: \(sharedItems.count) items for weekday \(weekday), week \(clampedWeek)")
    }

    // MARK: - Private

    private static func fetchTodayItems(
        context: ModelContext,
        weekday: Int,
        currentWeek: Int
    ) -> [ScheduleItem] {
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
        }
    }

    private static func fetchCurrentSemesterName(context: ModelContext) -> String {
        let descriptor = FetchDescriptor<Semester>(
            predicate: #Predicate { $0.isCurrent == true }
        )
        return (try? context.fetch(descriptor))?.first?.name ?? ""
    }

    private static func writeToSharedStorage(
        data: TodayScheduleData,
        currentWeek: Int,
        semesterStart: Date,
        totalWeeks: Int
    ) {
        let defaults = AppGroupConstants.sharedDefaults

        do {
            let encoded = try data.encode()
            defaults.set(encoded, forKey: AppGroupConstants.Keys.todayCourses)
        } catch {
            Self.logger.error("Failed to encode today's schedule data: \(error.localizedDescription)")
        }

        defaults.set(semesterStart.timeIntervalSince1970, forKey: AppGroupConstants.Keys.semesterStartDate)
        defaults.set(totalWeeks, forKey: AppGroupConstants.Keys.semesterTotalWeeks)
        defaults.set(currentWeek, forKey: AppGroupConstants.Keys.currentWeekNumber)
    }
}
