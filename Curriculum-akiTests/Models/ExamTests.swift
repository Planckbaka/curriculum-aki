import Foundation
import Testing
@testable import Curriculum_aki

@Suite("Exam Model")
struct ExamTests {
    @Test("Exam init sets default values")
    func initSetsDefaults() {
        let exam = Exam(
            name: "Final Exam",
            examDate: Date(),
            startHour: 9,
            endHour: 11
        )
        #expect(exam.name == "Final Exam")
        #expect(exam.location == "")
        #expect(exam.seatNumber == "")
        #expect(exam.notes == "")
        #expect(exam.course == nil)
    }

    @Test("Exam isValid with valid data")
    func isValidWithValidData() {
        let exam = Exam(
            name: "Final Exam",
            examDate: Date(),
            startHour: 9,
            endHour: 11
        )
        #expect(exam.isValid)
    }

    @Test("Exam isValid rejects empty name")
    func isValidRejectsEmptyName() {
        let exam = Exam(
            name: "  ",
            examDate: Date(),
            startHour: 9,
            endHour: 11
        )
        #expect(!exam.isValid)
    }

    @Test("Exam isValid rejects start >= end time")
    func isValidRejectsStartAfterEnd() {
        let exam = Exam(
            name: "Final",
            examDate: Date(),
            startHour: 11,
            endHour: 9
        )
        #expect(!exam.isValid)
    }

    @Test("Exam isValid rejects invalid hour")
    func isValidRejectsInvalidHour() {
        let exam = Exam(
            name: "Final",
            examDate: Date(),
            startHour: 25,
            endHour: 27
        )
        #expect(!exam.isValid)
    }

    @Test("Exam countdownText for future exam")
    func countdownTextFuture() throws {
        let futureDate = try #require(Calendar.current.date(byAdding: .day, value: 3, to: Date()))
        let exam = Exam(
            name: "Final",
            examDate: futureDate,
            startHour: 9,
            endHour: 11
        )
        #expect(exam.countdownText == "3 天后")
    }

    @Test("Exam countdownText for tomorrow")
    func countdownTextTomorrow() throws {
        let tomorrow = try #require(Calendar.current.date(byAdding: .day, value: 1, to: Date()))
        let exam = Exam(
            name: "Final",
            examDate: tomorrow,
            startHour: 9,
            endHour: 11
        )
        #expect(exam.countdownText == "明天")
    }

    @Test("Exam timeRangeText formats correctly")
    func timeRangeText() {
        let exam = Exam(
            name: "Final",
            examDate: Date(),
            startHour: 9,
            startMinute: 30,
            endHour: 11,
            endMinute: 0
        )
        #expect(exam.timeRangeText == "9:30-11:00")
    }

    @Test("Exam isPast for past date")
    func isPastForPastDate() throws {
        let pastDate = try #require(Calendar.current.date(byAdding: .day, value: -5, to: Date()))
        let exam = Exam(
            name: "Final",
            examDate: pastDate,
            startHour: 9,
            endHour: 11
        )
        #expect(exam.isPast)
    }
}
