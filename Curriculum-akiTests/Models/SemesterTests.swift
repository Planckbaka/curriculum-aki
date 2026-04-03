import Foundation
import Testing
@testable import Curriculum_aki

@Suite("Semester Model")
struct SemesterTests {
    @Test("Semester init sets default values")
    func initSetsDefaults() {
        let now = Date()
        let semester = Semester(
            name: "Fall 2025",
            startDate: now,
            endDate: now.addingTimeInterval(16 * 7 * 24 * 3600)
        )
        #expect(semester.name == "Fall 2025")
        #expect(semester.totalWeeks == 16)
        #expect(semester.isCurrent == false)
        #expect(semester.courses.isEmpty)
    }

    @Test("Semester init with custom values")
    func initWithCustomValues() {
        let semester = Semester(
            name: "Spring 2026",
            startDate: Date(),
            endDate: Date(),
            totalWeeks: 18,
            isCurrent: true
        )
        #expect(semester.totalWeeks == 18)
        #expect(semester.isCurrent == true)
    }

    // MARK: - Validation

    @Test("Semester isValid with valid dates")
    func isValidWithValidDates() {
        let semester = Semester(
            name: "Fall 2025",
            startDate: Date(),
            endDate: Date().addingTimeInterval(16 * 7 * 24 * 3600),
            totalWeeks: 16
        )
        #expect(semester.isValid)
    }

    @Test("Semester isValid rejects endDate before startDate")
    func isValidRejectsReversedDates() {
        let semester = Semester(
            name: "Bad Semester",
            startDate: Date().addingTimeInterval(16 * 7 * 24 * 3600),
            endDate: Date(),
            totalWeeks: 16
        )
        #expect(!semester.isValid)
    }

    @Test("Semester isValid rejects zero totalWeeks")
    func isValidRejectsZeroWeeks() {
        let semester = Semester(
            name: "Bad Semester",
            startDate: Date(),
            endDate: Date().addingTimeInterval(16 * 7 * 24 * 3600),
            totalWeeks: 0
        )
        #expect(!semester.isValid)
    }

    @Test("Semester isValid rejects negative totalWeeks")
    func isValidRejectsNegativeWeeks() {
        let semester = Semester(
            name: "Bad Semester",
            startDate: Date(),
            endDate: Date().addingTimeInterval(16 * 7 * 24 * 3600),
            totalWeeks: -1
        )
        #expect(!semester.isValid)
    }

    // MARK: - Week Calculation

    @Test("Semester start date can be used to calculate week number")
    func weekNumberCalculation() {
        let now = Date()
        let semesterStart = now.addingTimeInterval(-7 * 24 * 3600) // 1 week ago
        let weekNumber = now.weekNumber(since: semesterStart)
        #expect(weekNumber == 2) // Day 7 = week 2
    }

    @Test("Semester week 1 calculation on start date")
    func weekOneOnStartDate() {
        let semesterStart = Date()
        let weekNumber = semesterStart.weekNumber(since: semesterStart)
        #expect(weekNumber == 1)
    }

    @Test("Semester date before start returns nil")
    func dateBeforeStartReturnsNil() {
        let semesterStart = Date()
        let before = semesterStart.addingTimeInterval(-24 * 3600)
        let weekNumber = before.weekNumber(since: semesterStart)
        #expect(weekNumber == nil)
    }
}
