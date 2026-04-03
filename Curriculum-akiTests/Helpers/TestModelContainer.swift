import Foundation
import SwiftData
@testable import Curriculum_aki

/// In-memory ModelContainer for unit tests (data is not persisted).
@MainActor
struct TestModelContainer {
    let container: ModelContainer

    init() throws {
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
        self.container = try ModelContainer(for: schema, configurations: [config])
    }

    var context: ModelContext {
        container.mainContext
    }
}

// MARK: - Test Data Factories

extension TestModelContainer {
    /// Create a Course with sensible defaults for testing.
    @discardableResult
    func createCourse(
        name: String = "Test Course",
        instructor: String = "Test Instructor",
        location: String = "Room 101",
        colorHex: String = "#4A90D9"
    ) -> Course {
        let course = Course(
            name: name,
            instructor: instructor,
            location: location,
            colorHex: colorHex
        )
        context.insert(course)
        return course
    }

    /// Create a ScheduleItem with sensible defaults for testing.
    @discardableResult
    func createScheduleItem(
        weekday: Int = 1,
        startHour: Int = 8,
        startMinute: Int = 0,
        endHour: Int = 9,
        endMinute: Int = 35,
        weekType: WeekType = .all,
        startWeek: Int = 1,
        endWeek: Int = 16,
        course: Course? = nil
    ) -> ScheduleItem {
        let item = ScheduleItem(
            weekday: weekday,
            startHour: startHour,
            startMinute: startMinute,
            endHour: endHour,
            endMinute: endMinute,
            weekType: weekType,
            startWeek: startWeek,
            endWeek: endWeek
        )
        item.course = course
        context.insert(item)
        return item
    }

    /// Create a Semester with sensible defaults for testing.
    @discardableResult
    func createSemester(
        name: String = "Test Semester",
        startDate: Date = Date(),
        endDate: Date = Date().addingTimeInterval(16 * 7 * 24 * 3600),
        totalWeeks: Int = 16,
        isCurrent: Bool = true
    ) -> Semester {
        let semester = Semester(
            name: name,
            startDate: startDate,
            endDate: endDate,
            totalWeeks: totalWeeks,
            isCurrent: isCurrent
        )
        context.insert(semester)
        return semester
    }

    /// Create an Attendance record with sensible defaults for testing.
    @discardableResult
    func createAttendance(
        date: Date = Date(),
        status: AttendanceStatus = .present,
        scheduleItem: ScheduleItem? = nil,
        course: Course? = nil
    ) -> Attendance {
        let attendance = Attendance(
            date: date,
            status: status,
            scheduleItem: scheduleItem,
            course: course
        )
        context.insert(attendance)
        return attendance
    }
}
