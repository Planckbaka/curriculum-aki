import Compression
import Foundation
import OSLog

// MARK: - XLSX Parser Service Protocol

/// Protocol for parsing XLSX course schedule files into `CurriculumBackup`.
protocol XLSXParserServiceProtocol: Sendable {
    /// Parse an XLSX file at the given URL into a `CurriculumBackup`.
    /// - Parameter url: File URL of the .xlsx file.
    /// - Returns: A parsed `CurriculumBackup` ready for import.
    func parseXLSX(url: URL) throws -> CurriculumBackup
}

// MARK: - XLSX Parser Errors

/// Errors specific to XLSX file parsing.
enum XLSXParserError: LocalizedError, Sendable {
    case fileNotFound
    case fileAccessDenied
    case invalidXLSXStructure(String)
    case xmlParsingFailed(String)
    case noCourseDataFound
    case extractionFailed(String)

    var errorDescription: String? {
        switch self {
        case .fileNotFound:
            "文件不存在"
        case .fileAccessDenied:
            "无法访问文件，请检查文件权限"
        case .invalidXLSXStructure(let detail):
            "文件格式不正确：\(detail)"
        case .xmlParsingFailed(let detail):
            "文件内容解析失败：\(detail)"
        case .noCourseDataFound:
            "未在文件中找到课程数据"
        case .extractionFailed(let detail):
            "文件解压失败：\(detail)"
        }
    }
}

// MARK: - ZIP Extraction Protocol

/// Abstraction for ZIP extraction, allowing different implementations.
protocol ZIPExtractorProtocol: Sendable {
    /// Extract the contents of a ZIP file to a temporary directory.
    /// - Parameters:
    ///   - zipURL: URL of the ZIP/XLSX file.
    ///   - destination: Directory to extract into.
    func extract(zipURL: URL, to destination: URL) throws
}

// MARK: - Minimal ZIP Extractor

/// A minimal ZIP extractor that reads the ZIP file format directly.
/// Avoids dependency on `Process` (macOS-only) and third-party libraries.
/// Uses Apple's Compression framework for DEFLATE decompression.
final class MinimalZIPExtractor: ZIPExtractorProtocol, Sendable {

    func extract(zipURL: URL, to destination: URL) throws {
        let data = try Data(contentsOf: zipURL)
        try FileManager.default.createDirectory(at: destination, withIntermediateDirectories: true)

        var offset = 0
        let totalLength = data.count

        while offset < totalLength - 30 {
            // Local file header signature = 0x04034b50
            let signature = data.readUInt32LE(at: offset)
            guard signature == 0x04034B50 else { break }

            let compressionMethod = data.readUInt16LE(at: offset + 8)
            let compressedSize = Int(data.readUInt32LE(at: offset + 18))
            let uncompressedSize = Int(data.readUInt32LE(at: offset + 22))
            let fileNameLength = Int(data.readUInt16LE(at: offset + 26))
            let extraFieldLength = Int(data.readUInt16LE(at: offset + 28))

            let fileNameStart = offset + 30
            let fileNameData = data[fileNameStart..<fileNameStart + fileNameLength]
            let fileName = String(data: fileNameData, encoding: .utf8) ?? ""

            let dataStart = fileNameStart + fileNameLength + extraFieldLength

            // Skip directories
            guard !fileName.hasSuffix("/") else {
                offset = dataStart + compressedSize
                continue
            }

            let fileURL = destination.appendingPathComponent(fileName)
            // Create parent directories
            let parentDir = fileURL.deletingLastPathComponent()
            try FileManager.default.createDirectory(at: parentDir, withIntermediateDirectories: true)

            let fileData: Data
            if compressionMethod == 0 {
                // STORE - no compression
                fileData = Data(data[dataStart..<dataStart + compressedSize])
            } else if compressionMethod == 8 {
                // DEFLATE - use Apple Compression framework
                let rawData = data[dataStart..<dataStart + compressedSize]
                guard let decompressed = Self.decompressDeflate(Data(rawData), expectedSize: uncompressedSize) else {
                    // If decompression fails, skip this entry
                    offset = dataStart + compressedSize
                    continue
                }
                fileData = decompressed
            } else {
                // Unknown compression, skip
                offset = dataStart + compressedSize
                continue
            }

            try fileData.write(to: fileURL)
            offset = dataStart + compressedSize
        }
    }

    /// Decompress DEFLATE data using Apple's Compression framework.
    private static func decompressDeflate(_ data: Data, expectedSize: Int) -> Data? {
        guard !data.isEmpty else { return Data() }

        let bufferSize = max(expectedSize, data.count * 4)
        guard bufferSize > 0 else { return nil }
        var output = Data(count: bufferSize)

        let result = data.withUnsafeBytes { sourceBuffer in
            output.withUnsafeMutableBytes { destBuffer in
                guard let destAddr = destBuffer.baseAddress,
                      let srcAddr = sourceBuffer.baseAddress else {
                    return 0
                }
                return compression_decode_buffer(
                    destAddr.assumingMemoryBound(to: UInt8.self),
                    destBuffer.count,
                    srcAddr.assumingMemoryBound(to: UInt8.self),
                    sourceBuffer.count,
                    nil,
                    COMPRESSION_ZLIB
                )
            }
        }

        guard result > 0 else { return nil }
        output.count = result
        return output
    }
}

// MARK: - Data Extension for ZIP reading (Little-Endian)

private extension Data {
    func readUInt16LE(at offset: Int) -> UInt16 {
        guard offset + 2 <= count else { return 0 }
        return UInt16(self[offset]) | UInt16(self[offset + 1]) << 8
    }

    func readUInt32LE(at offset: Int) -> UInt32 {
        guard offset + 4 <= count else { return 0 }
        return UInt32(self[offset]) |
            UInt32(self[offset + 1]) << 8 |
            UInt32(self[offset + 2]) << 16 |
            UInt32(self[offset + 3]) << 24
    }
}

// MARK: - Shared Strings XML Parser

/// SAX-based parser for XLSX shared strings XML.
/// Collects all <t> text elements within <si> elements.
final class SharedStringsXMLParser: NSObject, XMLParserDelegate, @unchecked Sendable {
    private var strings: [String] = []
    private var currentText = ""
    private var isInSI = false
    private var isInT = false
    private var parseError: Error?

    /// Parse the shared strings XML file and return the ordered array.
    func parse(url: URL) throws -> [String] {
        let data = try Data(contentsOf: url)
        return try parse(data: data)
    }

    /// Parse shared strings from XML data.
    func parse(data: Data) throws -> [String] {
        let parser = XMLParser(data: data)
        parser.delegate = self
        _ = parser.parse()
        if let error = parseError {
            throw error
        }
        return strings
    }

    // MARK: - XMLParserDelegate

    func parser(
        _ parser: XMLParser,
        didStartElement elementName: String,
        namespaceURI: String?,
        qualifiedName qName: String?,
        attributes attributeDict: [String: String] = [:]
    ) {
        if elementName == "si" {
            isInSI = true
            currentText = ""
        } else if elementName == "t" && isInSI {
            isInT = true
        }
    }

    func parser(_ parser: XMLParser, foundCharacters string: String) {
        if isInT {
            currentText += string
        }
    }

    func parser(
        _ parser: XMLParser,
        didEndElement elementName: String,
        namespaceURI: String?,
        qualifiedName qName: String?
    ) {
        if elementName == "t" {
            isInT = false
        } else if elementName == "si" {
            isInSI = false
            strings.append(currentText)
        }
    }

    func parser(_ parser: XMLParser, parseErrorOccurred parseError: Error) {
        self.parseError = parseError
    }
}

// MARK: - Worksheet XML Parser

/// SAX-based parser for XLSX worksheet XML.
/// Extracts cell references (e.g. "A3", "B5") and their values.
final class WorksheetXMLParser: NSObject, XMLParserDelegate, @unchecked Sendable {
    /// Parsed cell data.
    struct Cell: Sendable {
        let column: Int  // 1-based (A=1, B=2, ...)
        let row: Int     // 1-based
        let stringValue: String
    }

    private var cells: [Cell] = []
    private var currentRef = ""
    private var currentType = ""
    private var currentValue = ""
    private var isInV = false
    private var isInIs = false
    private var isInT = false
    private var inlineText = ""
    private var parseError: Error?

    /// Parse the worksheet XML file.
    func parse(url: URL) throws -> [Cell] {
        let data = try Data(contentsOf: url)
        return try parse(data: data)
    }

    /// Parse worksheet from XML data.
    func parse(data: Data) throws -> [Cell] {
        let parser = XMLParser(data: data)
        parser.delegate = self
        _ = parser.parse()
        if let error = parseError {
            throw error
        }
        return cells
    }

    // MARK: - XMLParserDelegate

    func parser(
        _ parser: XMLParser,
        didStartElement elementName: String,
        namespaceURI: String?,
        qualifiedName qName: String?,
        attributes attributeDict: [String: String] = [:]
    ) {
        switch elementName {
        case "c":
            currentRef = attributeDict["r"] ?? ""
            currentType = attributeDict["t"] ?? ""
            currentValue = ""
        case "v":
            isInV = true
            currentValue = ""
        case "is":
            isInIs = true
            inlineText = ""
        case "t" where isInIs:
            isInT = true
        default:
            break
        }
    }

    func parser(_ parser: XMLParser, foundCharacters string: String) {
        if isInV {
            currentValue += string
        } else if isInT && isInIs {
            inlineText += string
        }
    }

    func parser(
        _ parser: XMLParser,
        didEndElement elementName: String,
        namespaceURI: String?,
        qualifiedName qName: String?
    ) {
        switch elementName {
        case "v":
            isInV = false
        case "t" where isInIs:
            isInT = false
        case "is":
            isInIs = false
        case "c":
            let (col, row) = parseCellReference(currentRef)
            guard col > 0, row > 0 else { break }

            if currentType == "s" {
                // Shared string reference: value is an index
                if let index = Int(currentValue) {
                    cells.append(Cell(column: col, row: row, stringValue: "___SS___\(index)"))
                }
            } else if !inlineText.isEmpty {
                // Inline string
                cells.append(Cell(column: col, row: row, stringValue: inlineText))
            } else if !currentValue.isEmpty {
                // Direct value
                cells.append(Cell(column: col, row: row, stringValue: currentValue))
            }
        default:
            break
        }
    }

    func parser(_ parser: XMLParser, parseErrorOccurred parseError: Error) {
        self.parseError = parseError
    }

    // MARK: - Helpers

    /// Parse a cell reference like "B3" into (column=2, row=3).
    private func parseCellReference(_ ref: String) -> (column: Int, row: Int) {
        var column = 0
        var rowStr = ""

        for char in ref {
            if char.isLetter {
                let asciiA = Character("A").asciiValue ?? 65
                column = column * 26 + (Int(char.asciiValue ?? 0) - Int(asciiA) + 1)
            } else {
                rowStr.append(char)
            }
        }

        return (column, Int(rowStr) ?? 0)
    }
}

// MARK: - XLSX Parser Service

/// Parses university course schedule XLSX files into `CurriculumBackup`.
///
/// The XLSX file is a ZIP archive containing XML files. This parser:
/// 1. Extracts `xl/sharedStrings.xml` for shared string table
/// 2. Extracts `xl/worksheets/sheet1.xml` for the grid data
/// 3. Parses cell references (e.g. "A3", "B5") into row/column positions
/// 4. Maps the grid layout to course schedule data
final class XLSXParserService: XLSXParserServiceProtocol, Sendable {

    private let zipExtractor: any ZIPExtractorProtocol

    /// Course color palette for assigning colors to imported courses.
    private static let courseColors = [
        "#4A90D9", "#E67E22", "#27AE60", "#8E44AD",
        "#E74C3C", "#1ABC9C", "#F39C12", "#3498DB",
    ]

    init(zipExtractor: any ZIPExtractorProtocol = MinimalZIPExtractor()) {
        self.zipExtractor = zipExtractor
    }

    // MARK: - Public API

    func parseXLSX(url: URL) throws -> CurriculumBackup {
        Logger.export.info("Parsing XLSX: \(url.lastPathComponent)")

        // Validate file exists
        guard FileManager.default.fileExists(atPath: url.path) else {
            throw XLSXParserError.fileNotFound
        }

        let ext = url.pathExtension.lowercased()
        guard ext == "xlsx" else {
            throw XLSXParserError.invalidXLSXStructure("仅支持 .xlsx 格式文件，当前文件为 .\(ext)")
        }

        // Step 1: Extract ZIP contents to temp directory
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("xlsx_parse_\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        do {
            try zipExtractor.extract(zipURL: url, to: tempDir)
        } catch let error as XLSXParserError {
            throw error
        } catch {
            throw XLSXParserError.extractionFailed(error.localizedDescription)
        }

        // Step 2: Parse shared strings
        let sharedStringsParser = SharedStringsXMLParser()
        let sharedStringsURL = tempDir.appendingPathComponent("xl/sharedStrings.xml")
        let sharedStrings: [String]
        if FileManager.default.fileExists(atPath: sharedStringsURL.path) {
            do {
                sharedStrings = try sharedStringsParser.parse(url: sharedStringsURL)
            } catch {
                throw XLSXParserError.xmlParsingFailed("sharedStrings.xml 解析失败: \(error.localizedDescription)")
            }
        } else {
            sharedStrings = []
        }

        Logger.export.debug("Parsed \(sharedStrings.count) shared strings")

        // Step 3: Parse worksheet
        let worksheetParser = WorksheetXMLParser()
        let sheetURL = tempDir.appendingPathComponent("xl/worksheets/sheet1.xml")
        let rawCells: [WorksheetXMLParser.Cell]
        do {
            rawCells = try worksheetParser.parse(url: sheetURL)
        } catch {
            throw XLSXParserError.xmlParsingFailed("sheet1.xml 解析失败: \(error.localizedDescription)")
        }

        Logger.export.debug("Parsed \(rawCells.count) cells from worksheet")

        // Step 4: Build course data from grid
        let result = try buildCurriculumBackup(cells: rawCells, sharedStrings: sharedStrings)

        Logger.export.info("XLSX parse success: \(result.semester.courses.count) courses")
        return result
    }

    // MARK: - Build CurriculumBackup

    /// Cell representation used during grid building.
    private struct GridCell: Sendable {
        let column: Int
        let row: Int
        let stringValue: String
    }

    /// Resolve shared string references in cells, then build the backup.
    private func buildCurriculumBackup(
        cells: [WorksheetXMLParser.Cell],
        sharedStrings: [String]
    ) throws -> CurriculumBackup {
        // Resolve shared string references
        let resolvedCells = cells.map { cell -> GridCell in
            if cell.stringValue.hasPrefix("___SS___") {
                let indexStr = String(cell.stringValue.dropFirst(8))
                if let index = Int(indexStr), index < sharedStrings.count {
                    return GridCell(
                        column: cell.column,
                        row: cell.row,
                        stringValue: sharedStrings[index]
                    )
                }
            }
            return GridCell(column: cell.column, row: cell.row, stringValue: cell.stringValue)
        }

        // Build a 2D grid: [row: [column: text]]
        var grid: [Int: [Int: String]] = [:]
        for cell in resolvedCells {
            grid[cell.row, default: [:]][cell.column] = cell.stringValue
        }

        // Row 1 (or Row 2): Title line
        // Row 2 (or Row 3): Semester info line
        let semesterInfo = extractSemesterInfo(from: grid)

        // Detect the header row containing weekday names.
        let headerRow = detectHeaderRow(in: grid)
        Logger.export.debug("Detected header row at: \(headerRow)")

        // Parse course data from the grid
        let courses = parseCoursesFromGrid(grid: grid, headerRow: headerRow)

        guard !courses.isEmpty else {
            throw XLSXParserError.noCourseDataFound
        }

        // Build the CurriculumBackup
        let semester = SemesterDTO(
            name: semesterInfo.name,
            startDate: semesterInfo.startDate,
            endDate: semesterInfo.endDate,
            totalWeeks: semesterInfo.totalWeeks,
            isCurrent: false,
            courses: courses
        )

        return CurriculumBackup(
            version: CurriculumBackup.currentVersion,
            exportedAt: Date(),
            semester: semester
        )
    }

    // MARK: - Semester Info Extraction

    private struct SemesterInfo {
        let name: String
        let startDate: Date
        let endDate: Date
        let totalWeeks: Int
    }

    /// Extract semester name and date range from early rows in the grid.
    private func extractSemesterInfo(from grid: [Int: [Int: String]]) -> SemesterInfo {
        // Look for semester info in rows 1-3
        var semesterText = ""
        for row in 1...3 {
            let rowText = grid[row]?
                .sorted(by: { $0.key < $1.key })
                .map(\.value).joined(separator: " ") ?? ""
            if rowText.contains("学年学期") || rowText.contains("学期") {
                semesterText = rowText
                break
            }
            if row == 1 && !rowText.isEmpty {
                semesterText = rowText
            }
        }

        // Parse semester info from text like "学年学期：2025-2026-2"
        let yearPattern = #"(\d{4})-(\d{4})-(\d)"#
        var startYear = 2025
        var semesterPart = 1

        if let range = semesterText.range(of: yearPattern, options: .regularExpression) {
            let match = String(semesterText[range])
            let parts = match.split(separator: "-")
            if parts.count >= 3 {
                startYear = Int(parts[0]) ?? 2025
                semesterPart = Int(parts[2]) ?? 1
            }
        }

        // Determine start/end dates based on semester part
        let calendar = Calendar.current
        let startDate: Date
        let endDate: Date

        if semesterPart == 1 {
            // Fall semester: September to January
            startDate = calendar.date(from: DateComponents(year: startYear, month: 9, day: 1)) ?? Date()
            endDate = calendar.date(from: DateComponents(year: startYear + 1, month: 1, day: 16)) ?? Date()
        } else {
            // Spring semester: February to June
            startDate = calendar.date(from: DateComponents(year: startYear + 1, month: 2, day: 20)) ?? Date()
            endDate = calendar.date(from: DateComponents(year: startYear + 1, month: 6, day: 30)) ?? Date()
        }

        let semesterName: String
        if semesterPart == 1 {
            semesterName = "\(startYear)-\(startYear + 1) 秋季学期"
        } else {
            semesterName = "\(startYear)-\(startYear + 1) 春季学期"
        }

        return SemesterInfo(
            name: semesterName,
            startDate: startDate,
            endDate: endDate,
            totalWeeks: 16
        )
    }

    /// Find the header row that contains weekday names (星期一, 星期二, etc.).
    private func detectHeaderRow(in grid: [Int: [Int: String]]) -> Int {
        for row in 1...5 {
            let rowText = grid[row]?
                .sorted(by: { $0.key < $1.key })
                .map(\.value).joined(separator: "") ?? ""
            if rowText.contains("星期一") || rowText.contains("星期") {
                return row
            }
        }
        // Default to row 3 if not found
        return 3
    }

    // MARK: - Course Parsing

    /// Parse all courses from the grid, starting below the header row.
    private func parseCoursesFromGrid(
        grid: [Int: [Int: String]],
        headerRow: Int
    ) -> [CourseDTO] {
        // Column mapping: the header row tells us which column is which weekday.
        var columnToWeekday: [Int: Int] = [:]  // column index -> weekday (1-7)
        let weekdayNames = ["星期一", "星期二", "星期三", "星期四", "星期五", "星期六", "星期日"]

        if let headerCells = grid[headerRow] {
            for (col, text) in headerCells {
                for (index, name) in weekdayNames.enumerated() {
                    if text.contains(name) {
                        columnToWeekday[col] = index + 1  // 1-based weekday
                        break
                    }
                }
            }
        }

        // If no header mapping found, use default column layout:
        // Column B(2)=Mon, C(3)=Tue, D(4)=Wed, E(5)=Thu, F(6)=Fri, G(7)=Sat, H(8)=Sun
        if columnToWeekday.isEmpty {
            for col in 2...8 {
                columnToWeekday[col] = col - 1
            }
        }

        // Parse data rows
        var courseMap: [String: CourseDTO] = [:]  // course name -> DTO (accumulate items)
        var colorIndex = 0
        var dataRowIndex = 0  // Tracks which time slot this maps to

        for row in (headerRow + 1)...(headerRow + 12) {
            guard let rowCells = grid[row] else { continue }

            // Check if this is a break row (午休, 晚休, etc.)
            let rowText = rowCells.values.joined()
            if rowText.contains("午休") || rowText.contains("晚休") ||
                rowText.contains("午") || rowText.contains("休息") {
                continue
            }

            // Check if this row has actual course content
            let hasContent = rowCells.values.contains { text in
                let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
                return trimmed.count > 2 && !trimmed.contains("备注")
            }

            guard hasContent else { continue }

            // Get the time slot for this row
            guard let timeSlot = XLSTimeSlot.slot(forRowIndex: dataRowIndex) else {
                dataRowIndex += 1
                continue
            }
            dataRowIndex += 1

            // Parse each weekday column in this row
            for (col, cellText) in rowCells {
                guard let weekday = columnToWeekday[col] else { continue }
                let trimmedText = cellText.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !trimmedText.isEmpty, trimmedText.count > 2 else { continue }

                let parsedCourses = parseCellText(
                    cellText: trimmedText,
                    weekday: weekday,
                    timeSlot: timeSlot
                )

                for parsed in parsedCourses {
                    if var existing = courseMap[parsed.name] {
                        existing.scheduleItems.append(parsed.item)
                        courseMap[parsed.name] = existing
                    } else {
                        let color = Self.courseColors[colorIndex % Self.courseColors.count]
                        colorIndex += 1
                        courseMap[parsed.name] = CourseDTO(
                            name: parsed.name,
                            instructor: parsed.instructor,
                            location: parsed.location,
                            colorHex: color,
                            scheduleItems: [parsed.item]
                        )
                    }
                }
            }
        }

        return Array(courseMap.values)
    }

    /// Result of parsing a single course entry within a cell.
    private struct ParsedCourseEntry {
        let name: String
        let instructor: String
        let location: String
        let item: ScheduleItemDTO
    }

    /// Parse the text content of a single cell, which may contain multiple courses.
    ///
    /// Each course block in a cell looks like:
    /// ```
    /// 课程名
    /// 教师(职称)
    /// 周次[周]
    /// 教室
    /// ```
    ///
    /// Multiple courses are separated by blank lines.
    private func parseCellText(
        cellText: String,
        weekday: Int,
        timeSlot: XLSTimeSlot
    ) -> [ParsedCourseEntry] {
        // Normalize line endings and split by double newlines (or multiple \n)
        let normalized = cellText
            .replacingOccurrences(of: "\r\n", with: "\n")
            .replacingOccurrences(of: "\r", with: "\n")

        // Split into course blocks by finding sequences of blank lines
        let lines = normalized.components(separatedBy: "\n")
        var blocks: [[String]] = []
        var currentBlock: [String] = []

        for line in lines {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            if trimmed.isEmpty {
                if !currentBlock.isEmpty {
                    blocks.append(currentBlock)
                    currentBlock = []
                }
            } else {
                currentBlock.append(trimmed)
            }
        }
        if !currentBlock.isEmpty {
            blocks.append(currentBlock)
        }

        // Parse each block into a course entry
        var entries: [ParsedCourseEntry] = []
        for block in blocks {
            guard let entry = parseCourseBlock(block, weekday: weekday, timeSlot: timeSlot) else {
                continue
            }
            entries.append(entry)
        }

        return entries
    }

    /// Parse a single course block (list of non-empty lines) into a course entry.
    private func parseCourseBlock(
        _ lines: [String],
        weekday: Int,
        timeSlot: XLSTimeSlot
    ) -> ParsedCourseEntry? {
        guard !lines.isEmpty else { return nil }

        // Line 0: Course name
        let name = lines[0].trimmingCharacters(in: .whitespaces)
        guard !name.isEmpty else { return nil }

        // Line 1: Instructor (strip parenthetical titles)
        var instructor = ""
        if lines.count > 1 {
            instructor = stripInstructorTitle(lines[1])
        }

        // Line 2: Week range (parse "1-16[周]" or "7[周]")
        var startWeek = 1
        var endWeek = 16
        var weekType = "all"

        if lines.count > 2 {
            let weekLine = lines[2]
            let (sw, ew, wt) = parseWeekRange(weekLine)
            startWeek = sw
            endWeek = ew
            weekType = wt
        }

        // Line 3: Location (optional)
        var location = ""
        if lines.count > 3 {
            location = lines[3].trimmingCharacters(in: .whitespaces)
        }

        let item = ScheduleItemDTO(
            weekday: weekday,
            startHour: timeSlot.startHour,
            startMinute: timeSlot.startMinute,
            endHour: timeSlot.endHour,
            endMinute: timeSlot.endMinute,
            weekType: weekType,
            startWeek: startWeek,
            endWeek: endWeek
        )

        return ParsedCourseEntry(
            name: name,
            instructor: instructor,
            location: location,
            item: item
        )
    }

    /// Strip parenthetical titles from instructor name.
    /// e.g. "郑一涛(讲师（高校）)" -> "郑一涛"
    private func stripInstructorTitle(_ text: String) -> String {
        let result = text.trimmingCharacters(in: .whitespaces)
        // Remove the outermost parenthetical suffix if present
        if let parenRange = result.range(of: "(", options: .backwards) {
            return String(result[..<parenRange.lowerBound])
                .trimmingCharacters(in: .whitespaces)
        }
        // Also handle full-width parentheses
        if let parenRange = result.range(of: "（", options: .backwards) {
            return String(result[..<parenRange.lowerBound])
                .trimmingCharacters(in: .whitespaces)
        }
        return result
    }

    /// Parse a week range string like "1-16[周]", "9-16[周]", "7[周]", "1-16[周](单周)", "1-16[周](双周)".
    /// Returns (startWeek, endWeek, weekType).
    private func parseWeekRange(_ text: String) -> (startWeek: Int, endWeek: Int, weekType: String) {
        var cleaned = text.trimmingCharacters(in: .whitespaces)
            .replacingOccurrences(of: "[周]", with: "")
            .replacingOccurrences(of: "周", with: "")

        // Detect odd/even week markers
        var weekType = "all"
        if cleaned.contains("单") {
            weekType = "odd"
            cleaned = cleaned.replacingOccurrences(of: "单", with: "")
        } else if cleaned.contains("双") {
            weekType = "even"
            cleaned = cleaned.replacingOccurrences(of: "双", with: "")
        }
        cleaned = cleaned.trimmingCharacters(in: .whitespaces)

        // Check for single week: "7"
        if let week = Int(cleaned) {
            return (week, week, weekType)
        }

        // Check for range: "1-16"
        let parts = cleaned.split(separator: "-").map(String.init)
        if parts.count == 2,
           let start = Int(parts[0].trimmingCharacters(in: .whitespaces)),
           let end = Int(parts[1].trimmingCharacters(in: .whitespaces)) {
            return (start, end, weekType)
        }

        // Default
        return (1, 16, "all")
    }
}
