import Foundation
import Testing
@testable import Curriculum_aki

@Suite("Date Extensions")
struct DateExtensionTests {
    @Test("mondayBasedWeekday converts Sunday to 7")
    func mondayBasedWeekdaySunday() throws {
        // Create a known Sunday
        var components = DateComponents()
        components.year = 2025
        components.month = 1
        components.day = 5 // Jan 5, 2025 is a Sunday
        let sunday = try #require(Calendar.current.date(from: components))
        #expect(sunday.mondayBasedWeekday == 7)
    }

    @Test("mondayBasedWeekday converts Monday to 1")
    func mondayBasedWeekdayMonday() throws {
        var components = DateComponents()
        components.year = 2025
        components.month = 1
        components.day = 6 // Jan 6, 2025 is a Monday
        let monday = try #require(Calendar.current.date(from: components))
        #expect(monday.mondayBasedWeekday == 1)
    }

    @Test("weekNumber returns 1 on start date")
    func weekNumberOnStartDate() {
        let start = Date()
        #expect(start.weekNumber(since: start) == 1)
    }

    @Test("weekNumber returns 2 after 7 days")
    func weekNumberAfterOneWeek() {
        let start = Date()
        let weekLater = start.addingTimeInterval(7 * 24 * 3600)
        #expect(weekLater.weekNumber(since: start) == 2)
    }

    @Test("weekNumber returns nil before start date")
    func weekNumberBeforeStart() {
        let start = Date()
        let before = start.addingTimeInterval(-24 * 3600)
        #expect(before.weekNumber(since: start) == nil)
    }

    @Test("minutesFromMidnight calculates correctly")
    func minutesFromMidnight() throws {
        var components = DateComponents()
        components.year = 2025
        components.month = 1
        components.day = 1
        components.hour = 8
        components.minute = 30
        let date = try #require(Calendar.current.date(from: components))
        #expect(date.minutesFromMidnight == 510) // 8*60 + 30
    }

    @Test("adding days returns correct date")
    func addingDays() {
        let base = Date()
        let next = base.adding(days: 1)
        let diff = Calendar.current.dateComponents([.day], from: base.startOfDay, to: next.startOfDay).day
        #expect(diff == 1)
    }
}
