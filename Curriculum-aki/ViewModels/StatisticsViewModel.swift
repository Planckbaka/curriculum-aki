import Foundation
import Observation
import SwiftData

@MainActor
@Observable
final class StatisticsViewModel {
    // MARK: - State
    private(set) var weeklyCourseCount = 0
    private(set) var weeklyHours: Double = 0
    private(set) var freeSlots: [FreeSlot] = []
    private(set) var semesterProgress: Double = 0
    private(set) var currentWeekLabel = ""
    private(set) var overallAttendanceRate: Double = 0
    private(set) var totalAttendanceRecords: Int = 0
    private(set) var courseAttendanceStats: [CourseAttendanceStats] = []

    // MARK: - Methods

    func computeStatistics(
        semester: Semester?,
        scheduleItems: [ScheduleItem],
        currentWeek: Int
    ) {
        guard let semester else {
            weeklyCourseCount = 0
            weeklyHours = 0
            freeSlots = []
            semesterProgress = 0
            currentWeekLabel = ""
            overallAttendanceRate = 0
            totalAttendanceRecords = 0
            courseAttendanceStats = []
            return
        }

        currentWeekLabel = "第 \(currentWeek) 周"

        // Filter items active for the current week
        let activeItems = scheduleItems.filter { item in
            item.startWeek <= currentWeek &&
            item.endWeek >= currentWeek &&
            ConflictDetector.weekTypeActive(item.weekType, forWeek: currentWeek)
        }

        // Unique courses this week
        let courseIDs = Set(activeItems.map { $0.course?.id })
        weeklyCourseCount = courseIDs.count

        // Total hours this week
        var totalMinutes = 0
        for item in activeItems {
            let startTotal = item.startHour * 60 + item.startMinute
            let endTotal = item.endHour * 60 + item.endMinute
            totalMinutes += max(0, endTotal - startTotal)
        }
        weeklyHours = Double(totalMinutes) / 60.0

        // Free slots analysis (8:00 - 21:00 per weekday)
        freeSlots = computeFreeSlots(activeItems: activeItems)

        // Semester progress
        let totalWeeks = max(1, semester.totalWeeks)
        semesterProgress = min(1.0, Double(currentWeek) / Double(totalWeeks))
    }

    /// Compute attendance statistics from attendance records.
    func computeAttendanceStats(attendances: [Attendance]) {
        totalAttendanceRecords = attendances.count
        guard !attendances.isEmpty else {
            overallAttendanceRate = 0
            courseAttendanceStats = []
            return
        }

        let presentOrLate = attendances.filter {
            $0.status == .present || $0.status == .late
        }.count
        overallAttendanceRate = Double(presentOrLate) / Double(attendances.count)

        // Group by course
        let grouped = Dictionary(grouping: attendances) { $0.course }
        courseAttendanceStats = grouped.compactMap { course, records in
            guard let course else { return nil }
            let total = records.count
            let presentCount = records.filter { $0.status == .present }.count
            let absentCount = records.filter { $0.status == .absent }.count
            let lateCount = records.filter { $0.status == .late }.count
            let rate = Double(presentCount + lateCount) / Double(total)
            return CourseAttendanceStats(
                courseName: course.name,
                colorHex: course.colorHex,
                rate: rate,
                presentCount: presentCount,
                absentCount: absentCount,
                lateCount: lateCount,
                total: total
            )
        }
        .sorted { $0.rate < $1.rate }
    }

    // MARK: - Attendance Stats Model

    struct CourseAttendanceStats: Identifiable, Sendable {
        let id = UUID()
        let courseName: String
        let colorHex: String
        let rate: Double
        let presentCount: Int
        let absentCount: Int
        let lateCount: Int
        let total: Int
    }

    // MARK: - Free Slot Computation

    /// A free time slot on a specific weekday.
    struct FreeSlot: Identifiable, Sendable {
        let id = UUID()
        let weekday: Int
        let startHour: Int
        let startMinute: Int
        let endHour: Int
        let endMinute: Int

        var weekdayName: String {
            Weekday(rawValue: weekday)?.displayName ?? ""
        }

        var timeRangeText: String {
            String(format: "%d:%02d-%d:%02d", startHour, startMinute, endHour, endMinute)
        }
    }

    private func computeFreeSlots(activeItems: [ScheduleItem]) -> [FreeSlot] {
        // Define time slots (class periods: 8:00-21:00)
        let dayStart = AppConstants.earliestHour * 60 // 8:00
        let dayEnd = AppConstants.latestHour * 60 // 21:00

        var result: [FreeSlot] = []

        for weekday in 1...7 {
            let itemsForDay = activeItems
                .filter { $0.weekday == weekday }
                .map { ($0.startHour * 60 + $0.startMinute, $0.endHour * 60 + $0.endMinute) }
                .sorted { $0.0 < $1.0 }

            var currentTime = dayStart

            for (start, end) in itemsForDay {
                if currentTime < start {
                    let slotDuration = start - currentTime
                    // Only report free slots >= 45 minutes (one class period)
                    if slotDuration >= 45 {
                        result.append(FreeSlot(
                            weekday: weekday,
                            startHour: currentTime / 60,
                            startMinute: currentTime % 60,
                            endHour: start / 60,
                            endMinute: start % 60
                        ))
                    }
                }
                currentTime = max(currentTime, end)
            }

            // Remaining time after last class
            if currentTime < dayEnd {
                let slotDuration = dayEnd - currentTime
                if slotDuration >= 45 {
                    result.append(FreeSlot(
                        weekday: weekday,
                        startHour: currentTime / 60,
                        startMinute: currentTime % 60,
                        endHour: dayEnd / 60,
                        endMinute: 0
                    ))
                }
            }
        }

        return result
    }
}
