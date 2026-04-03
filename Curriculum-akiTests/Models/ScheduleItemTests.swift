import Foundation
import Testing
@testable import Curriculum_aki

@Suite("ScheduleItem Model")
struct ScheduleItemTests {
    // MARK: - Init

    @Test("ScheduleItem init sets default values")
    func initSetsDefaults() {
        let item = ScheduleItem(weekday: 1, startHour: 8, endHour: 9)
        #expect(item.weekday == 1)
        #expect(item.startHour == 8)
        #expect(item.startMinute == 0)
        #expect(item.endHour == 9)
        #expect(item.endMinute == 0)
        #expect(item.weekType == .all)
        #expect(item.startWeek == 1)
        #expect(item.endWeek == 16)
    }

    @Test("ScheduleItem init with custom values")
    func initWithCustomValues() {
        let item = ScheduleItem(
            weekday: 3,
            startHour: 14,
            startMinute: 30,
            endHour: 16,
            endMinute: 0,
            weekType: .odd,
            startWeek: 1,
            endWeek: 15
        )
        #expect(item.weekday == 3)
        #expect(item.startHour == 14)
        #expect(item.startMinute == 30)
        #expect(item.endHour == 16)
        #expect(item.endMinute == 0)
        #expect(item.weekType == .odd)
        #expect(item.startWeek == 1)
        #expect(item.endWeek == 15)
    }

    // MARK: - Validation

    @Test("ScheduleItem isValid with valid data")
    func isValidWithValidData() {
        let item = ScheduleItem(weekday: 1, startHour: 8, endHour: 9)
        #expect(item.isValid)
    }

    @Test("ScheduleItem isValid rejects weekday 0")
    func isValidRejectsWeekdayZero() {
        let item = ScheduleItem(weekday: 0, startHour: 8, endHour: 9)
        #expect(!item.isValid)
    }

    @Test("ScheduleItem isValid rejects weekday 8")
    func isValidRejectsWeekdayEight() {
        let item = ScheduleItem(weekday: 8, startHour: 8, endHour: 9)
        #expect(!item.isValid)
    }

    @Test("ScheduleItem isValid accepts all valid weekdays 1-7")
    func isValidAcceptsAllWeekdays() {
        for day in 1...7 {
            let item = ScheduleItem(weekday: day, startHour: 8, endHour: 9)
            #expect(item.isValid, "Weekday \(day) should be valid")
        }
    }

    @Test("ScheduleItem isValid rejects start >= end time")
    func isValidRejectsStartAfterEnd() {
        let item = ScheduleItem(weekday: 1, startHour: 9, endHour: 8)
        #expect(!item.isValid)
    }

    @Test("ScheduleItem isValid rejects equal start and end time")
    func isValidRejectsEqualStartEnd() {
        let item = ScheduleItem(weekday: 1, startHour: 8, startMinute: 30, endHour: 8, endMinute: 30)
        #expect(!item.isValid)
    }

    @Test("ScheduleItem isValid accepts end time exactly one minute after start")
    func isValidAcceptsOneMinuteDifference() {
        let item = ScheduleItem(weekday: 1, startHour: 8, startMinute: 0, endHour: 8, endMinute: 1)
        #expect(item.isValid)
    }

    @Test("ScheduleItem isValid rejects invalid hour")
    func isValidRejectsInvalidHour() {
        let item = ScheduleItem(weekday: 1, startHour: 24, endHour: 25)
        #expect(!item.isValid)
    }

    @Test("ScheduleItem isValid rejects invalid minute")
    func isValidRejectsInvalidMinute() {
        let item = ScheduleItem(weekday: 1, startHour: 8, startMinute: 60, endHour: 9, endMinute: 0)
        #expect(!item.isValid)
    }

    @Test("ScheduleItem isValid rejects startWeek > endWeek")
    func isValidRejectsReversedWeekRange() {
        let item = ScheduleItem(weekday: 1, startHour: 8, endHour: 9, startWeek: 10, endWeek: 5)
        #expect(!item.isValid)
    }

    @Test("ScheduleItem isValid rejects zero startWeek")
    func isValidRejectsZeroStartWeek() {
        let item = ScheduleItem(weekday: 1, startHour: 8, endHour: 9, startWeek: 0, endWeek: 16)
        #expect(!item.isValid)
    }

    // MARK: - Time Calculations

    @Test("ScheduleItem start time in minutes calculation")
    func startTimeInMinutes() {
        let item = ScheduleItem(weekday: 1, startHour: 8, startMinute: 30, endHour: 10, endMinute: 0)
        let startMinutes = item.startHour * 60 + item.startMinute
        #expect(startMinutes == 510) // 8*60 + 30
    }

    @Test("ScheduleItem end time in minutes calculation")
    func endTimeInMinutes() {
        let item = ScheduleItem(weekday: 1, startHour: 8, startMinute: 0, endHour: 9, endMinute: 35)
        let endMinutes = item.endHour * 60 + item.endMinute
        #expect(endMinutes == 575) // 9*60 + 35
    }

    @Test("ScheduleItem duration calculation")
    func durationCalculation() {
        let item = ScheduleItem(weekday: 1, startHour: 8, startMinute: 0, endHour: 9, endMinute: 35)
        let duration = (item.endHour * 60 + item.endMinute) - (item.startHour * 60 + item.startMinute)
        #expect(duration == 95) // 95 minutes
    }
}
