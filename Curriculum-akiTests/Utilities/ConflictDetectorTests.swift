import Foundation
import Testing
@testable import Curriculum_aki

@Suite("Conflict Detector")
struct ConflictDetectorTests {

    // MARK: - Time Overlap

    @Test("Overlapping time ranges should conflict")
    func overlappingTimeRanges() {
        let result = ConflictDetector.timeOverlaps(
            start1: 480, end1: 575,  // 8:00-9:35
            start2: 540, end2: 635   // 9:00-10:35
        )
        #expect(result)
    }

    @Test("Identical time ranges should conflict")
    func identicalTimeRanges() {
        let result = ConflictDetector.timeOverlaps(
            start1: 480, end1: 575,
            start2: 480, end2: 575
        )
        #expect(result)
    }

    @Test("Adjacent time ranges should not conflict")
    func adjacentTimeRanges() {
        let result = ConflictDetector.timeOverlaps(
            start1: 480, end1: 575,  // 8:00-9:35
            start2: 575, end2: 635   // 9:35-10:35
        )
        #expect(!result)
    }

    @Test("Completely separate time ranges should not conflict")
    func separateTimeRanges() {
        let result = ConflictDetector.timeOverlaps(
            start1: 480, end1: 575,  // 8:00-9:35
            start2: 720, end2: 810   // 12:00-13:30
        )
        #expect(!result)
    }

    @Test("Contained time range should conflict")
    func containedTimeRange() {
        let result = ConflictDetector.timeOverlaps(
            start1: 480, end1: 720,  // 8:00-12:00
            start2: 540, end2: 600   // 9:00-10:00
        )
        #expect(result)
    }

    // MARK: - Full Conflict Detection (same weekday, same week)

    @Test("Same time slot on same weekday should conflict")
    func sameTimeSlotSameWeekday() {
        let item1 = ScheduleItem(
            weekday: 1, startHour: 8, endHour: 9,
            weekType: .all, startWeek: 1, endWeek: 16
        )
        let item2 = ScheduleItem(
            weekday: 1, startHour: 8, endHour: 9,
            weekType: .all, startWeek: 1, endWeek: 16
        )
        #expect(ConflictDetector.hasConflict(item1, item2, currentWeek: 1))
    }

    @Test("Different weekdays should not conflict even with same time")
    func differentWeekdaysNoConflict() {
        let item1 = ScheduleItem(
            weekday: 1, startHour: 8, endHour: 9,
            weekType: .all, startWeek: 1, endWeek: 16
        )
        let item2 = ScheduleItem(
            weekday: 2, startHour: 8, endHour: 9,
            weekType: .all, startWeek: 1, endWeek: 16
        )
        #expect(!ConflictDetector.hasConflict(item1, item2, currentWeek: 1))
    }

    @Test("Partial overlap on same weekday should conflict")
    func partialOverlapSameWeekday() {
        let item1 = ScheduleItem(
            weekday: 1, startHour: 8, endHour: 10,
            weekType: .all, startWeek: 1, endWeek: 16
        )
        let item2 = ScheduleItem(
            weekday: 1, startHour: 9, endHour: 11,
            weekType: .all, startWeek: 1, endWeek: 16
        )
        #expect(ConflictDetector.hasConflict(item1, item2, currentWeek: 1))
    }

    // MARK: - Week Range Overlap

    @Test("Non-overlapping week ranges should not conflict")
    func nonOverlappingWeekRanges() {
        let item1 = ScheduleItem(
            weekday: 1, startHour: 8, endHour: 9,
            weekType: .all, startWeek: 1, endWeek: 8
        )
        let item2 = ScheduleItem(
            weekday: 1, startHour: 8, endHour: 9,
            weekType: .all, startWeek: 9, endWeek: 16
        )
        #expect(!ConflictDetector.hasConflict(item1, item2, currentWeek: 1))
    }

    @Test("Current week outside one item's range should not conflict")
    func currentWeekOutsideRange() {
        let item1 = ScheduleItem(
            weekday: 1, startHour: 8, endHour: 9,
            weekType: .all, startWeek: 1, endWeek: 8
        )
        let item2 = ScheduleItem(
            weekday: 1, startHour: 8, endHour: 9,
            weekType: .all, startWeek: 1, endWeek: 16
        )
        // Week 10 is outside item1's range
        #expect(!ConflictDetector.hasConflict(item1, item2, currentWeek: 10))
    }

    // MARK: - Odd/Even Week Types

    @Test("Odd and even week types on same time should not conflict on odd week")
    func oddEvenNoConflictOddWeek() {
        let item1 = ScheduleItem(
            weekday: 1, startHour: 8, endHour: 9,
            weekType: .odd, startWeek: 1, endWeek: 16
        )
        let item2 = ScheduleItem(
            weekday: 1, startHour: 8, endHour: 9,
            weekType: .even, startWeek: 1, endWeek: 16
        )
        // Week 1 is odd, so item1 is active but item2 is not
        #expect(!ConflictDetector.hasConflict(item1, item2, currentWeek: 1))
    }

    @Test("Odd and even week types on same time should not conflict on even week")
    func oddEvenNoConflictEvenWeek() {
        let item1 = ScheduleItem(
            weekday: 1, startHour: 8, endHour: 9,
            weekType: .odd, startWeek: 1, endWeek: 16
        )
        let item2 = ScheduleItem(
            weekday: 1, startHour: 8, endHour: 9,
            weekType: .even, startWeek: 1, endWeek: 16
        )
        // Week 2 is even, so item2 is active but item1 is not
        #expect(!ConflictDetector.hasConflict(item1, item2, currentWeek: 2))
    }

    @Test("Two odd-week items on same time should conflict on odd week")
    func twoOddItemsConflictOnOddWeek() {
        let item1 = ScheduleItem(
            weekday: 1, startHour: 8, endHour: 9,
            weekType: .odd, startWeek: 1, endWeek: 16
        )
        let item2 = ScheduleItem(
            weekday: 1, startHour: 8, endHour: 9,
            weekType: .odd, startWeek: 1, endWeek: 16
        )
        #expect(ConflictDetector.hasConflict(item1, item2, currentWeek: 3))
    }

    @Test("Two odd-week items should not conflict on even week")
    func twoOddItemsNoConflictOnEvenWeek() {
        let item1 = ScheduleItem(
            weekday: 1, startHour: 8, endHour: 9,
            weekType: .odd, startWeek: 1, endWeek: 16
        )
        let item2 = ScheduleItem(
            weekday: 1, startHour: 8, endHour: 9,
            weekType: .odd, startWeek: 1, endWeek: 16
        )
        // Neither is active on even weeks
        #expect(!ConflictDetector.hasConflict(item1, item2, currentWeek: 4))
    }

    @Test("All-week type conflicts with odd-week type on odd week")
    func allAndOddConflictOnOddWeek() {
        let item1 = ScheduleItem(
            weekday: 1, startHour: 8, endHour: 9,
            weekType: .all, startWeek: 1, endWeek: 16
        )
        let item2 = ScheduleItem(
            weekday: 1, startHour: 8, endHour: 9,
            weekType: .odd, startWeek: 1, endWeek: 16
        )
        #expect(ConflictDetector.hasConflict(item1, item2, currentWeek: 1))
    }

    @Test("All-week type does not conflict with odd-week type on even week")
    func allAndOddNoConflictOnEvenWeek() {
        let item1 = ScheduleItem(
            weekday: 1, startHour: 8, endHour: 9,
            weekType: .all, startWeek: 1, endWeek: 16
        )
        let item2 = ScheduleItem(
            weekday: 1, startHour: 8, endHour: 9,
            weekType: .odd, startWeek: 1, endWeek: 16
        )
        #expect(!ConflictDetector.hasConflict(item1, item2, currentWeek: 2))
    }

    // MARK: - Week Type Active

    @Test("WeekType all is active for all weeks")
    func weekTypeAllActive() {
        for week in 1...16 {
            #expect(ConflictDetector.weekTypeActive(.all, forWeek: week))
        }
    }

    @Test("WeekType odd is active only on odd weeks")
    func weekTypeOddActive() {
        #expect(ConflictDetector.weekTypeActive(.odd, forWeek: 1))
        #expect(!ConflictDetector.weekTypeActive(.odd, forWeek: 2))
        #expect(ConflictDetector.weekTypeActive(.odd, forWeek: 3))
        #expect(!ConflictDetector.weekTypeActive(.odd, forWeek: 4))
    }

    @Test("WeekType even is active only on even weeks")
    func weekTypeEvenActive() {
        #expect(!ConflictDetector.weekTypeActive(.even, forWeek: 1))
        #expect(ConflictDetector.weekTypeActive(.even, forWeek: 2))
        #expect(!ConflictDetector.weekTypeActive(.even, forWeek: 3))
        #expect(ConflictDetector.weekTypeActive(.even, forWeek: 4))
    }

    // MARK: - Find Conflicts

    @Test("findConflicts returns only conflicting items")
    func findConflictsFilters() {
        let candidate = ScheduleItem(
            weekday: 1, startHour: 8, endHour: 9,
            weekType: .all, startWeek: 1, endWeek: 16
        )
        let conflict = ScheduleItem(
            weekday: 1, startHour: 8, endHour: 9,
            weekType: .all, startWeek: 1, endWeek: 16
        )
        let noConflictDiffDay = ScheduleItem(
            weekday: 2, startHour: 8, endHour: 9,
            weekType: .all, startWeek: 1, endWeek: 16
        )
        let noConflictDiffTime = ScheduleItem(
            weekday: 1, startHour: 10, endHour: 11,
            weekType: .all, startWeek: 1, endWeek: 16
        )

        let results = ConflictDetector.findConflicts(
            candidate: candidate,
            existing: [candidate, conflict, noConflictDiffDay, noConflictDiffTime],
            currentWeek: 1
        )
        #expect(results.count == 1)
        #expect(results.first?.id == conflict.id)
    }

    @Test("findConflicts excludes self")
    func findConflictsExcludesSelf() {
        let item = ScheduleItem(
            weekday: 1, startHour: 8, endHour: 9,
            weekType: .all, startWeek: 1, endWeek: 16
        )
        let results = ConflictDetector.findConflicts(
            candidate: item,
            existing: [item],
            currentWeek: 1
        )
        #expect(results.isEmpty)
    }
}
