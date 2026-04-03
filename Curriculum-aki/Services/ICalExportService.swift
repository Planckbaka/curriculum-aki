import Foundation
import OSLog

// MARK: - iCal Export Protocol

/// Protocol for exporting curriculum data to iCal (.ics) format.
protocol ICalExportServiceProtocol: Sendable {
    /// Export a semester's course schedule as an iCal (.ics) file.
    /// - Parameter semester: The semester to export.
    /// - Returns: URL of the temporary .ics file.
    func exportToICal(semester: Semester) throws -> URL
}

// MARK: - iCal Export Service

/// Generates iCal (.ics) files from curriculum schedule data.
///
/// Each schedule item is exported as a VEVENT with appropriate RRULE:
/// - Every week: `FREQ=WEEKLY;COUNT=N`
/// - Odd weeks only: `FREQ=WEEKLY;INTERVAL=2;COUNT=N`
/// - Even weeks only: `FREQ=WEEKLY;INTERVAL=2;COUNT=N;WKST=MO`
///
/// The DTSTART of each event is calculated from the semester start date
/// plus the weekday offset and the class start time.
final class ICalExportService: ICalExportServiceProtocol, Sendable {

    private let logger = Logger.export

    // MARK: - Public API

    func exportToICal(semester: Semester) throws -> URL {
        logger.info("iCal export starting for semester: \(semester.name)")

        let courses = semester.courses
        guard !courses.isEmpty else {
            throw ICalExportError.noData
        }

        let calendar = Calendar.current
        let semesterStart = semester.startDate

        var vevents: [String] = []

        for course in courses {
            for item in course.scheduleItems {
                guard let vevent = buildVEVENT(
                    course: course,
                    item: item,
                    semesterStart: semesterStart,
                    semesterTotalWeeks: semester.totalWeeks,
                    calendar: calendar
                ) else {
                    continue
                }
                vevents.append(vevent)
            }
        }

        guard !vevents.isEmpty else {
            throw ICalExportError.noData
        }

        // Build the complete iCal file
        let icsContent = buildICalFile(
            semesterName: semester.name,
            vevents: vevents
        )

        // Write to temporary file
        let fileName = sanitizedFileName(from: semester.name)
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("\(fileName).ics")

        try icsContent.write(to: url, atomically: true, encoding: .utf8)

        logger.info("iCal export complete: \(url.lastPathComponent), \(vevents.count) events")
        return url
    }

    // MARK: - VEVENT Generation

    /// Build a single VEVENT string for a schedule item.
    private func buildVEVENT(
        course: Course,
        item: ScheduleItem,
        semesterStart: Date,
        semesterTotalWeeks: Int,
        calendar: Calendar
    ) -> String? {
        // Calculate the date of the first occurrence in the semester's startWeek.
        // weekday: 1=Monday, 2=Tuesday, ..., 7=Sunday
        // semesterStart might not be a Monday, so we compute the offset
        let startWeekday = semesterStart.mondayBasedWeekday
        var dayOffset = item.weekday - startWeekday
        if dayOffset < 0 {
            dayOffset += 7
        }

        // Day of the week in week 1 of the semester
        guard let weekOneOccurrence = calendar.date(
            byAdding: .day,
            value: dayOffset,
            to: semesterStart
        ) else {
            return nil
        }

        // Advance to the item's startWeek
        let weeksToAdvance = item.startWeek - 1
        guard let startWeekOccurrence = calendar.date(
            byAdding: .weekOfYear,
            value: weeksToAdvance,
            to: weekOneOccurrence
        ) else {
            return nil
        }

        // For odd/even week types, ensure the first occurrence lands on the correct parity
        let adjustedFirstOccurrence: Date
        switch item.weekType {
        case .all:
            adjustedFirstOccurrence = startWeekOccurrence
        case .odd:
            // Find the first odd week >= startWeek
            let firstWeek = item.startWeek
            if firstWeek % 2 == 1 {
                adjustedFirstOccurrence = startWeekOccurrence
            } else {
                guard let nextWeek = calendar.date(
                    byAdding: .weekOfYear,
                    value: 1,
                    to: startWeekOccurrence
                ) else {
                    return nil
                }
                adjustedFirstOccurrence = nextWeek
            }
        case .even:
            // Find the first even week >= startWeek
            let firstWeek = item.startWeek
            if firstWeek % 2 == 0 {
                adjustedFirstOccurrence = startWeekOccurrence
            } else {
                guard let nextWeek = calendar.date(
                    byAdding: .weekOfYear,
                    value: 1,
                    to: startWeekOccurrence
                ) else {
                    return nil
                }
                adjustedFirstOccurrence = nextWeek
            }
        }

        // Build start and end datetime
        var startComponents = calendar.dateComponents(
            [.year, .month, .day],
            from: adjustedFirstOccurrence
        )
        startComponents.hour = item.startHour
        startComponents.minute = item.startMinute
        startComponents.second = 0

        var endComponents = calendar.dateComponents(
            [.year, .month, .day],
            from: adjustedFirstOccurrence
        )
        endComponents.hour = item.endHour
        endComponents.minute = item.endMinute
        endComponents.second = 0

        guard let startDate = calendar.date(from: startComponents),
              let endDate = calendar.date(from: endComponents) else {
            return nil
        }

        // Calculate RRULE count
        let activeWeeks = activeWeekCount(
            startWeek: item.startWeek,
            endWeek: item.endWeek,
            weekType: item.weekType,
            semesterTotalWeeks: semesterTotalWeeks
        )

        guard activeWeeks > 0 else { return nil }

        // Format timestamps
        let dtStart = formatICalDateTime(startDate)
        let dtEnd = formatICalDateTime(endDate)

        // Generate UID
        let uid = "\(item.id.uuidString)@curriculum-aki"

        // Build summary
        let summary = escapeICalText(course.name)

        // Build description
        var descriptionParts: [String] = []
        if !course.instructor.isEmpty {
            descriptionParts.append("教师: \(course.instructor)")
        }
        if !course.location.isEmpty {
            descriptionParts.append("教室: \(course.location)")
        }
        let weekInfo: String
        switch item.weekType {
        case .all:
            weekInfo = "第\(item.startWeek)-\(item.endWeek)周"
        case .odd:
            weekInfo = "第\(item.startWeek)-\(item.endWeek)周(单周)"
        case .even:
            weekInfo = "第\(item.startWeek)-\(item.endWeek)周(双周)"
        }
        descriptionParts.append(weekInfo)
        let description = escapeICalText(descriptionParts.joined(separator: ", "))

        // Build location
        let location = escapeICalText(course.location)

        // Build RRULE
        let rrule = buildRRULE(weekType: item.weekType, count: activeWeeks)

        // Assemble VEVENT
        var lines: [String] = []
        lines.append("BEGIN:VEVENT")
        lines.append("UID:\(uid)")
        lines.append("DTSTART;TZID=Asia/Shanghai:\(dtStart)")
        lines.append("DTEND;TZID=Asia/Shanghai:\(dtEnd)")
        lines.append("SUMMARY:\(summary)")
        if !course.location.isEmpty {
            lines.append("LOCATION:\(location)")
        }
        lines.append("DESCRIPTION:\(description)")
        lines.append(rrule)
        lines.append("END:VEVENT")

        return lines.joined(separator: "\r\n")
    }

    // MARK: - RRULE Generation

    /// Build an RRULE string based on week type and count.
    private func buildRRULE(weekType: WeekType, count: Int) -> String {
        switch weekType {
        case .all:
            return "RRULE:FREQ=WEEKLY;COUNT=\(count)"
        case .odd:
            return "RRULE:FREQ=WEEKLY;INTERVAL=2;COUNT=\(count)"
        case .even:
            return "RRULE:FREQ=WEEKLY;INTERVAL=2;COUNT=\(count);WKST=MO"
        }
    }

    /// Calculate the number of active weeks for a schedule item.
    private func activeWeekCount(
        startWeek: Int,
        endWeek: Int,
        weekType: WeekType,
        semesterTotalWeeks: Int
    ) -> Int {
        let effectiveEnd = min(endWeek, semesterTotalWeeks)
        guard startWeek <= effectiveEnd else { return 0 }

        let totalWeeksInRange = effectiveEnd - startWeek + 1

        switch weekType {
        case .all:
            return totalWeeksInRange
        case .odd:
            // Count odd weeks in the range
            let firstOdd = startWeek % 2 == 1 ? startWeek : startWeek + 1
            guard firstOdd <= effectiveEnd else { return 0 }
            return (effectiveEnd - firstOdd) / 2 + 1
        case .even:
            // Count even weeks in the range
            let firstEven = startWeek % 2 == 0 ? startWeek : startWeek + 1
            guard firstEven <= effectiveEnd else { return 0 }
            return (effectiveEnd - firstEven) / 2 + 1
        }
    }

    // MARK: - iCal File Assembly

    /// Build the complete .ics file content.
    private func buildICalFile(semesterName: String, vevents: [String]) -> String {
        var lines: [String] = []
        lines.append("BEGIN:VCALENDAR")
        lines.append("VERSION:2.0")
        lines.append("PRODID:-//Curriculum Aki//Curriculum Schedule//CN")
        lines.append("CALSCALE:GREGORIAN")
        lines.append("METHOD:PUBLISH")
        lines.append("X-WR-CALNAME:\(escapeICalText(semesterName))")
        lines.append("X-WR-TIMEZONE:Asia/Shanghai")
        lines.append("X-WR-CALDESC:\(escapeICalText("\(semesterName) 课程表"))")

        for vevent in vevents {
            lines.append(vevent)
        }

        lines.append("END:VCALENDAR")

        return lines.joined(separator: "\r\n")
    }

    // MARK: - Formatting Helpers

    /// Format a Date as iCal datetime string (yyyyMMddTHHmmss).
    private func formatICalDateTime(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyyMMdd'T'HHmmss"
        formatter.locale = Locale(identifier: "en_US_POSIX")
        return formatter.string(from: date)
    }

    /// Escape special characters in iCal text values.
    private func escapeICalText(_ text: String) -> String {
        text
            .replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: "\"", with: "\\\"")
            .replacingOccurrences(of: ",", with: "\\,")
            .replacingOccurrences(of: ";", with: "\\;")
            .replacingOccurrences(of: "\n", with: "\\n")
    }

    // MARK: - File Name Sanitization

    /// Sanitize semester name for use as a file name.
    private func sanitizedFileName(from name: String) -> String {
        let invalid = CharacterSet(charactersIn: "/:\\*?\"<>|")
        let parts = name.components(separatedBy: invalid)
        let safe = parts.joined(separator: "_")
        let trimmed = safe.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? "curriculum_schedule" : "curriculum_\(trimmed)"
    }
}

// MARK: - iCal Export Errors

/// Errors that can occur during iCal export.
enum ICalExportError: LocalizedError, Sendable {
    case noData
    case fileWriteFailed(String)

    var errorDescription: String? {
        switch self {
        case .noData:
            "没有课程数据可导出"
        case .fileWriteFailed(let detail):
            "文件写入失败：\(detail)"
        }
    }
}
