import Foundation
import OSLog

// MARK: - XLSX Export Protocol

/// Protocol for exporting curriculum data to XLSX format.
protocol XLSXExportServiceProtocol: Sendable {
    /// Export a semester's course schedule as an XLSX file.
    /// - Parameter semester: The semester to export.
    /// - Returns: URL of the temporary XLSX file.
    func exportToXLSX(semester: Semester) throws -> URL
}

// MARK: - Time Slot Configuration

/// Maps time period indices to actual clock times for the schedule grid.
enum TimeSlotConfiguration {
    /// Each tuple: (label, startHour, startMinute, endHour, endMinute).
    static let timeSlots: [(label: String, startHour: Int, startMinute: Int, endHour: Int, endMinute: Int)] = [
        ("01~02", 8, 0, 9, 40),
        ("03~04", 10, 0, 11, 40),
        ("05~06", 13, 0, 14, 40),
        ("07~08", 15, 0, 16, 40),
        ("09~10", 18, 0, 19, 40),
        ("11~12", 19, 50, 21, 30),
    ]

    /// Weekday headers for the grid columns.
    static let weekdayHeaders = [
        "星期一", "星期二", "星期三", "星期四", "星期五", "星期六", "星期日",
    ]
}

// MARK: - XLSX Export Service

/// Generates XLSX files from curriculum data without third-party dependencies.
/// Produces a course schedule grid similar to the university's exported format.
final class XLSXExportService: XLSXExportServiceProtocol, Sendable {

    // MARK: - XML Templates

    private static let contentTypesXML = """
    <?xml version="1.0" encoding="UTF-8" standalone="yes"?>
    <Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">\
    <Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>\
    <Default Extension="xml" ContentType="application/xml"/>\
    <Override PartName="/xl/workbook.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml"/>\
    <Override PartName="/xl/worksheets/sheet1.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>\
    <Override PartName="/xl/sharedStrings.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sharedStrings+xml"/>\
    <Override PartName="/xl/styles.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.styles+xml"/>\
    </Types>
    """

    private static let relsXML = """
    <?xml version="1.0" encoding="UTF-8" standalone="yes"?>
    <Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">\
    <Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="xl/workbook.xml"/>\
    </Relationships>
    """

    private static let workbookXML = """
    <?xml version="1.0" encoding="UTF-8" standalone="yes"?>
    <workbook xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main" xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships">\
    <sheets>\
    <sheet name="课程表" sheetId="1" r:id="rId1"/>\
    </sheets>\
    </workbook>
    """

    private static let workbookRelsXML = """
    <?xml version="1.0" encoding="UTF-8" standalone="yes"?>
    <Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">\
    <Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet" Target="worksheets/sheet1.xml"/>\
    <Relationship Id="rId2" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/sharedStrings" Target="sharedStrings.xml"/>\
    <Relationship Id="rId3" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/styles" Target="styles.xml"/>\
    </Relationships>
    """

    // MARK: - Public API

    func exportToXLSX(semester: Semester) throws -> URL {
        Logger.export.info("XLSX export starting for semester: \(semester.name)")

        let courses = semester.courses
        guard !courses.isEmpty else {
            throw XLSXExportError.noData
        }

        // Collect all schedule items grouped by (weekday, timeSlot).
        let grid = buildScheduleGrid(from: courses)

        // Build shared strings table and cell data.
        var sharedStrings: [String] = []
        var sharedStringIndices: [String: Int] = [:]

        func sharedStringIndex(_ s: String) -> Int {
            if let existing = sharedStringIndices[s] {
                return existing
            }
            let index = sharedStrings.count
            sharedStrings.append(s)
            sharedStringIndices[s] = index
            return index
        }

        // Build worksheet rows.
        var rows = ""

        // Row 1: Title.
        let titleIndex = sharedStringIndex("\(semester.name) 课程表")
        rows += " <row r=\"1\"><c r=\"A1\" t=\"s\"><v>\(titleIndex)</v></c></row>\n"

        // Row 2: Semester info.
        let totalCourses = courses.count
        let totalItems = courses.reduce(0) { $0 + $1.scheduleItems.count }
        let infoIndex = sharedStringIndex("共 \(totalCourses) 门课程，\(totalItems) 个排课时段")
        rows += " <row r=\"2\"><c r=\"A2\" t=\"s\"><v>\(infoIndex)</v></c></row>\n"

        // Row 3: Headers.
        var headerCells = ""
        let emptyLabelIndex = sharedStringIndex("")
        headerCells += cellXML(column: 1, row: 3, sharedStringIndex: emptyLabelIndex)
        for (col, header) in TimeSlotConfiguration.weekdayHeaders.enumerated() {
            let idx = sharedStringIndex(header)
            headerCells += cellXML(column: col + 2, row: 3, sharedStringIndex: idx)
        }
        rows += " <row r=\"3\">\(headerCells)</row>\n"

        // Rows 4+: Time slot data.
        var currentRow = 4
        for slot in TimeSlotConfiguration.timeSlots {
            // Period label column.
            let periodLabel = "\(slot.label)\n\(String(format: "%02d:%02d-%02d:%02d", slot.startHour, slot.startMinute, slot.endHour, slot.endMinute))"
            let periodIndex = sharedStringIndex(periodLabel)
            var slotCells = cellXML(column: 1, row: currentRow, sharedStringIndex: periodIndex)

            // Weekday columns (B through H = columns 2 through 8).
            for weekday in 1...7 {
                let key = SlotKey(weekday: weekday, startHour: slot.startHour, startMinute: slot.startMinute)
                if let cellContent = grid[key] {
                    let contentIndex = sharedStringIndex(cellContent)
                    slotCells += cellXML(column: weekday + 1, row: currentRow, sharedStringIndex: contentIndex)
                }
            }

            rows += " <row r=\"\(currentRow)\">\(slotCells)</row>\n"
            currentRow += 1
        }

        // Build sheet XML.
        let sheetXML = """
        <?xml version="1.0" encoding="UTF-8" standalone="yes"?>
        <worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">\
        <sheetData>\
        \(rows)</sheetData>\
        </worksheet>
        """

        // Build shared strings XML.
        let sharedStringsXML = buildSharedStringsXML(strings: sharedStrings)

        // Build styles XML (minimal: default style only).
        let stylesXML = """
        <?xml version="1.0" encoding="UTF-8" standalone="yes"?>
        <styleSheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">\
        <fonts count="1"><font><sz val="11"/><name val="Calibri"/></font></fonts>\
        <fills count="2"><fill><patternFill patternType="none"/></fill><fill><patternFill patternType="gray125"/></fill></fills>\
        <borders count="1"><border><left/><right/><top/><bottom/><diagonal/></border></borders>\
        <cellStyleXfs count="1"><xf numFmtId="0" fontId="0" fillId="0" borderId="0"/></cellStyleXfs>\
        <cellXfs count="1"><xf numFmtId="0" fontId="0" fillId="0" borderId="0" xfId="0"/></cellXfs>\
        </styleSheet>
        """

        // Assemble ZIP.
        let files: [String: Data] = [
            "[Content_Types].xml": Data(Self.contentTypesXML.utf8),
            "_rels/.rels": Data(Self.relsXML.utf8),
            "xl/workbook.xml": Data(Self.workbookXML.utf8),
            "xl/_rels/workbook.xml.rels": Data(Self.workbookRelsXML.utf8),
            "xl/worksheets/sheet1.xml": Data(sheetXML.utf8),
            "xl/sharedStrings.xml": Data(sharedStringsXML.utf8),
            "xl/styles.xml": Data(stylesXML.utf8),
        ]

        let fileName = sanitizedFileName(from: semester.name)
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("\(fileName).xlsx")

        try MinimalZIPWriter.createZIP(files: files, to: url)

        Logger.export.info("XLSX export complete: \(url.lastPathComponent)")
        return url
    }

    // MARK: - Grid Building

    /// Key for looking up schedule items by weekday and start time.
    private struct SlotKey: Hashable {
        let weekday: Int
        let startHour: Int
        let startMinute: Int
    }

    /// Build a grid mapping (weekday, timeSlot) to formatted cell content.
    private func buildScheduleGrid(from courses: [Course]) -> [SlotKey: String] {
        var grid: [SlotKey: [String]] = [:]

        for course in courses {
            for item in course.scheduleItems {
                let key = SlotKey(weekday: item.weekday, startHour: item.startHour, startMinute: item.startMinute)
                let content = formatCellContent(course: course, item: item)
                grid[key, default: []].append(content)
            }
        }

        // Join multiple courses in the same cell with a separator.
        return grid.mapValues { $0.joined(separator: "\n---\n") }
    }

    /// Format a single course schedule item into cell content.
    private func formatCellContent(course: Course, item: ScheduleItem) -> String {
        var lines: [String] = []
        lines.append(course.name)

        if !course.instructor.isEmpty {
            lines.append(course.instructor)
        }

        let weekDesc: String
        switch item.weekType {
        case .all:
            weekDesc = "\(item.startWeek)-\(item.endWeek)周"
        case .odd:
            weekDesc = "\(item.startWeek)-\(item.endWeek)周(单周)"
        case .even:
            weekDesc = "\(item.startWeek)-\(item.endWeek)周(双周)"
        }
        lines.append(weekDesc)

        if !course.location.isEmpty {
            lines.append(course.location)
        }

        return lines.joined(separator: "\n")
    }

    // MARK: - XML Helpers

    /// Generate a cell XML element using shared string reference.
    private func cellXML(column: Int, row: Int, sharedStringIndex: Int) -> String {
        let colLetter = columnLetter(from: column)
        return "<c r=\"\(colLetter)\(row)\" t=\"s\"><v>\(sharedStringIndex)</v></c>"
    }

    /// Convert a 1-based column index to an Excel column letter (A, B, ..., Z, AA, ...).
    private func columnLetter(from index: Int) -> String {
        var result = ""
        var n = index
        while n > 0 {
            n -= 1
            result = String(UnicodeScalar(UInt8(65 + (n % 26)))) + result
            n /= 26
        }
        return result
    }

    /// Build the shared strings XML from an array of unique strings.
    private func buildSharedStringsXML(strings: [String]) -> String {
        var items = ""
        for string in strings {
            // Escape XML special characters.
            let escaped = string
                .replacingOccurrences(of: "&", with: "&amp;")
                .replacingOccurrences(of: "<", with: "&lt;")
                .replacingOccurrences(of: ">", with: "&gt;")
                .replacingOccurrences(of: "\"", with: "&quot;")
                .replacingOccurrences(of: "'", with: "&apos;")
            items += "<si><t xml:space=\"preserve\">\(escaped)</t></si>"
        }

        return """
        <?xml version="1.0" encoding="UTF-8" standalone="yes"?>
        <sst xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main" count="\(strings.count)" uniqueCount="\(strings.count)">\
        \(items)</sst>
        """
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

// MARK: - XLSX Export Errors

/// Errors that can occur during XLSX export.
enum XLSXExportError: LocalizedError, Sendable {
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
