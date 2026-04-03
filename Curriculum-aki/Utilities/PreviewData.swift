import SwiftData
import Foundation

/// Preview data factory for SwiftUI previews and development.
enum PreviewData {
    /// In-memory ModelContainer for previews (data is not persisted).
    @MainActor
    static let container: ModelContainer = {
        let schema = Schema([
            Course.self,
            ScheduleItem.self,
            Semester.self,
            AIConversation.self,
            AIChatMessage.self,
            Exam.self,
            Attendance.self,
        ])
        let config = ModelConfiguration(isStoredInMemoryOnly: true)
        // swiftlint:disable:next force_try
        // Preview-only: acceptable fallback; failure here means a schema bug
        let container = try! ModelContainer(for: schema, configurations: [config])
        let context = container.mainContext
        insertSampleData(into: context)
        return container
    }()

    // MARK: - Sample Data

    /// Inserts sample data into the given ModelContext.
    static func insertSampleData(into context: ModelContext) {
        var calendar = Calendar.current
        calendar.timeZone = TimeZone(identifier: "UTC") ?? .current

        let semesterStart = calendar.date(from: DateComponents(year: 2025, month: 9, day: 1)) ?? Date()
        let semesterEnd = calendar.date(from: DateComponents(year: 2026, month: 1, day: 16)) ?? Date()

        let semester = Semester(
            name: "2025-2026 秋季学期",
            startDate: semesterStart,
            endDate: semesterEnd,
            totalWeeks: 16,
            isCurrent: true
        )
        context.insert(semester)

        let mathCourse = Course(name: "高等数学", instructor: "张教授", location: "教学楼A-301", colorHex: "#4A90D9")
        let englishCourse = Course(name: "大学英语", instructor: "李老师", location: "外语楼-205", colorHex: "#E74C3C")
        let physicsCourse = Course(name: "大学物理", instructor: "王教授", location: "理科楼-102", colorHex: "#2ECC71")

        context.insert(mathCourse)
        context.insert(englishCourse)
        context.insert(physicsCourse)

        mathCourse.semester = semester
        englishCourse.semester = semester
        physicsCourse.semester = semester

        // Monday 8:00-9:35 -- 高等数学
        let mathItem = ScheduleItem(
            weekday: 1,
            startHour: 8, startMinute: 0,
            endHour: 9, endMinute: 35,
            weekType: .all,
            startWeek: 1, endWeek: 16
        )
        mathItem.course = mathCourse
        context.insert(mathItem)

        // Tuesday 10:00-11:35 -- 大学英语
        let englishItem = ScheduleItem(
            weekday: 2,
            startHour: 10, startMinute: 0,
            endHour: 11, endMinute: 35,
            weekType: .all,
            startWeek: 1, endWeek: 16
        )
        englishItem.course = englishCourse
        context.insert(englishItem)

        // Wednesday 14:00-15:35 -- 大学物理
        let physicsItem = ScheduleItem(
            weekday: 3,
            startHour: 14, startMinute: 0,
            endHour: 15, endMinute: 35,
            weekType: .all,
            startWeek: 1, endWeek: 16
        )
        physicsItem.course = physicsCourse
        context.insert(physicsItem)

        // Wednesday 16:00-17:35 -- 高等数学 (odd weeks)
        let mathOddItem = ScheduleItem(
            weekday: 3,
            startHour: 16, startMinute: 0,
            endHour: 17, endMinute: 35,
            weekType: .odd,
            startWeek: 1, endWeek: 15
        )
        mathOddItem.course = mathCourse
        context.insert(mathOddItem)

        try? context.save()
    }
}
