import Foundation
import Observation
import SwiftData

@MainActor
@Observable
final class AttendanceViewModel {
    // MARK: - State
    private(set) var attendances: [Attendance] = []
    private(set) var isLoading = false
    private(set) var errorMessage: String?

    // MARK: - Filtering
    var selectedCourse: Course?
    var filterStartDate: Date?
    var filterEndDate: Date?

    private let modelContext: ModelContext

    init(modelContext: ModelContext) {
        self.modelContext = modelContext
    }

    // MARK: - Load

    func loadAttendances() {
        guard !isLoading else { return }
        isLoading = true
        defer { isLoading = false }

        do {
            let descriptor = FetchDescriptor<Attendance>(
                sortBy: [SortDescriptor(\.date, order: .reverse)]
            )
            var results = try modelContext.fetch(descriptor)

            // Filter by course in-memory since #Predicate cannot compare
            // optional relationship IDs reliably in SwiftData
            if let course = selectedCourse {
                let courseId = course.id
                results = results.filter { $0.course?.id == courseId }
            }

            attendances = results
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func loadAttendances(for course: Course) {
        isLoading = true
        defer { isLoading = false }

        do {
            let descriptor = FetchDescriptor<Attendance>(
                sortBy: [SortDescriptor(\.date, order: .reverse)]
            )
            let results = try modelContext.fetch(descriptor)
            let courseId = course.id
            attendances = results.filter { $0.course?.id == courseId }
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    /// Load attendance records filtered by date range and optional course.
    func loadAttendances(from startDate: Date?, to endDate: Date?, course: Course?) {
        isLoading = true
        defer { isLoading = false }

        do {
            let descriptor = FetchDescriptor<Attendance>(
                sortBy: [SortDescriptor(\.date, order: .reverse)]
            )

            var results = try modelContext.fetch(descriptor)

            // Filter by course and date range in-memory since #Predicate
            // cannot compare optional relationship IDs reliably
            if let course {
                let courseId = course.id
                results = results.filter { $0.course?.id == courseId }
            }
            if let startDate {
                results = results.filter { $0.date >= startDate }
            }
            if let endDate {
                results = results.filter { $0.date <= endDate }
            }

            attendances = results
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    // MARK: - Record

    func recordAttendance(
        date: Date,
        status: AttendanceStatus,
        scheduleItem: ScheduleItem?,
        course: Course?
    ) {
        // Check if an attendance record already exists for this date + course
        let existing = findAttendance(date: date, course: course)
        if let existing {
            existing.status = status
        } else {
            let attendance = Attendance(
                date: date,
                status: status,
                scheduleItem: scheduleItem,
                course: course
            )
            modelContext.insert(attendance)
        }

        do {
            try modelContext.save()
            errorMessage = nil
            loadAttendances()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func deleteAttendance(_ attendance: Attendance) {
        modelContext.delete(attendance)
        do {
            try modelContext.save()
            errorMessage = nil
            loadAttendances()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    // MARK: - Query

    /// Get the attendance status for a specific course on a given date.
    func attendanceStatus(for course: Course?, on date: Date) -> AttendanceStatus? {
        guard let course else { return nil }
        let startOfDay = date.startOfDay
        let endOfDay = startOfDay.adding(days: 1)

        return attendances.first { record in
            record.course?.id == course.id &&
            record.date >= startOfDay &&
            record.date < endOfDay
        }?.status
    }

    /// Get attendance for a specific course.
    func attendances(for course: Course) -> [Attendance] {
        attendances.filter { $0.course?.id == course.id }
    }

    // MARK: - Statistics

    /// Statistics for a single course's attendance.
    struct CourseAttendanceRate: Sendable {
        let rate: Double
        let presentCount: Int
        let absentCount: Int
        let lateCount: Int
        let total: Int

        static let zero = CourseAttendanceRate(rate: 0, presentCount: 0, absentCount: 0, lateCount: 0, total: 0)
    }

    /// Calculate attendance rate for a specific course.
    func attendanceRate(for course: Course) -> CourseAttendanceRate {
        let courseAttendances = attendances(for: course)
        let total = courseAttendances.count
        guard total > 0 else { return .zero }

        let presentCount = courseAttendances.filter { $0.status == .present }.count
        let absentCount = courseAttendances.filter { $0.status == .absent }.count
        let lateCount = courseAttendances.filter { $0.status == .late }.count
        let rate = Double(presentCount + lateCount) / Double(total)

        return CourseAttendanceRate(rate: rate, presentCount: presentCount, absentCount: absentCount, lateCount: lateCount, total: total)
    }

    /// Calculate overall attendance rate across all courses.
    func overallAttendanceRate() -> (rate: Double, totalRecords: Int) {
        let total = attendances.count
        guard total > 0 else { return (0, 0) }

        let presentOrLate = attendances.filter {
            $0.status == .present || $0.status == .late
        }.count

        return (Double(presentOrLate) / Double(total), total)
    }

    // MARK: - Grouped

    /// A course paired with its attendance records.
    typealias CourseAttendanceGroup = (course: Course, records: [Attendance])

    /// Group attendances by course for the history view.
    func groupedByCourse() -> [CourseAttendanceGroup] {
        let grouped = Dictionary(grouping: attendances) { $0.course }
        return grouped
            .compactMap { key, value in
                guard let course = key else { return nil }
                return (course: course, records: value.sorted { $0.date > $1.date })
            }
            .sorted { $0.course.name < $1.course.name }
    }

    // MARK: - Private

    private func findAttendance(date: Date, course: Course?) -> Attendance? {
        guard let course else { return nil }
        let startOfDay = date.startOfDay
        let endOfDay = startOfDay.adding(days: 1)

        return attendances.first { record in
            record.course?.id == course.id &&
            record.date >= startOfDay &&
            record.date < endOfDay
        }
    }
}
