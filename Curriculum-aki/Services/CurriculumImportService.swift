import Foundation
import OSLog

// MARK: - Import Service Protocol

/// Protocol for importing curriculum data from external sources.
protocol ImportService: Sendable {
    /// Parse a JSON file into a `CurriculumBackup`.
    /// - Parameter url: File URL of the JSON to import.
    /// - Returns: Parsed backup data.
    func importFromJSON(url: URL) throws -> CurriculumBackup

    /// Parse an XLSX file into a `CurriculumBackup`.
    /// - Parameter url: File URL of the .xlsx file to import.
    /// - Returns: Parsed backup data.
    func importFromXLSX(url: URL) throws -> CurriculumBackup

    /// Detect conflicts between backup items and existing schedule items.
    func detectConflicts(
        backup: CurriculumBackup,
        existingItems: [ScheduleItem],
        currentWeek: Int
    ) -> [ConflictInfo]
}

// MARK: - Conflict Info

/// Describes a single conflict between an imported and existing schedule item.
struct ConflictInfo: Sendable, Identifiable {
    let id = UUID()
    /// The imported course name involved in the conflict.
    let importedCourseName: String
    /// The existing course name involved in the conflict.
    let existingCourseName: String
    /// Weekday of the conflict (1=Mon, 7=Sun).
    let weekday: Int
    /// Human-readable time range of the overlap.
    let timeDescription: String
    /// The index of the course in the backup's courses array.
    let courseIndex: Int
    /// The index of the schedule item within the course.
    let scheduleItemIndex: Int
}

// MARK: - Import Errors

/// Errors that can occur during import.
enum ImportError: LocalizedError, Sendable {
    case fileNotFound
    case unreadableData
    case decodingFailed(String)
    case unsupportedVersion(Int)

    var errorDescription: String? {
        switch self {
        case .fileNotFound:
            "文件不存在"
        case .unreadableData:
            "无法读取文件数据"
        case .decodingFailed(let detail):
            "解析失败：\(detail)"
        case .unsupportedVersion(let v):
            "不支持的备份版本：V\(v)"
        }
    }
}

// MARK: - Curriculum Import Service

/// Concrete implementation of curriculum JSON and XLSX import.
final class CurriculumImportService: ImportService, Sendable {

    private let decoder: JSONDecoder = {
        let dec = JSONDecoder()
        dec.dateDecodingStrategy = .iso8601
        return dec
    }()

    private let xlsxParser: any XLSXParserServiceProtocol

    init(xlsxParser: any XLSXParserServiceProtocol = XLSXParserService()) {
        self.xlsxParser = xlsxParser
    }

    /// Parse a JSON file into a `CurriculumBackup`.
    /// - Parameter url: File URL of the JSON file.
    /// - Returns: The parsed `CurriculumBackup`.
    func importFromJSON(url: URL) throws -> CurriculumBackup {
        Logger.export.info("Importing from: \(url.lastPathComponent)")

        guard FileManager.default.fileExists(atPath: url.path) else {
            throw ImportError.fileNotFound
        }

        let data = try Data(contentsOf: url)
        guard !data.isEmpty else {
            throw ImportError.unreadableData
        }

        let backup: CurriculumBackup
        do {
            backup = try decoder.decode(CurriculumBackup.self, from: data)
        } catch let error as DecodingError {
            let message = decodingErrorDescription(error)
            Logger.export.error("Decoding failed: \(message)")
            throw ImportError.decodingFailed(message)
        }

        // Version check: only support current version.
        guard backup.version <= CurriculumBackup.currentVersion else {
            Logger.export.error("Unsupported version: V\(backup.version)")
            throw ImportError.unsupportedVersion(backup.version)
        }

        Logger.export.info("Import success: \(backup.semester.name), \(backup.semester.courses.count) courses")
        return backup
    }

    /// Parse an XLSX file into a `CurriculumBackup`.
    /// - Parameter url: File URL of the .xlsx file.
    /// - Returns: The parsed `CurriculumBackup`.
    func importFromXLSX(url: URL) throws -> CurriculumBackup {
        Logger.export.info("Importing XLSX from: \(url.lastPathComponent)")
        return try xlsxParser.parseXLSX(url: url)
    }

    /// Detect conflicts between backup schedule items and existing items.
    func detectConflicts(
        backup: CurriculumBackup,
        existingItems: [ScheduleItem],
        currentWeek: Int
    ) -> [ConflictInfo] {
        var results: [ConflictInfo] = []

        for (courseIndex, courseDTO) in backup.semester.courses.enumerated() {
            for (itemIndex, itemDTO) in courseDTO.scheduleItems.enumerated() {
                let candidate = ScheduleItem(
                    weekday: itemDTO.weekday,
                    startHour: itemDTO.startHour,
                    startMinute: itemDTO.startMinute,
                    endHour: itemDTO.endHour,
                    endMinute: itemDTO.endMinute,
                    weekType: WeekType(rawValue: itemDTO.weekType) ?? .all,
                    startWeek: itemDTO.startWeek,
                    endWeek: itemDTO.endWeek
                )

                let conflicting = ConflictDetector.findConflicts(
                    candidate: candidate,
                    existing: existingItems,
                    currentWeek: currentWeek
                )

                for existing in conflicting {
                    let weekdayName = Weekday(rawValue: itemDTO.weekday)?.displayName ?? "第\(itemDTO.weekday)天"
                    let timeDesc = "\(weekdayName) \(itemDTO.startHour):\(String(format: "%02d", itemDTO.startMinute))-\(itemDTO.endHour):\(String(format: "%02d", itemDTO.endMinute))"

                    results.append(ConflictInfo(
                        importedCourseName: courseDTO.name,
                        existingCourseName: existing.course?.name ?? "未知课程",
                        weekday: itemDTO.weekday,
                        timeDescription: timeDesc,
                        courseIndex: courseIndex,
                        scheduleItemIndex: itemIndex
                    ))
                }
            }
        }

        return results
    }

    // MARK: - Private Helpers

    /// Produce a human-readable description of a `DecodingError`.
    private func decodingErrorDescription(_ error: DecodingError) -> String {
        switch error {
        case .keyNotFound(let key, let ctx):
            "\(key.stringValue) missing — \(ctx.debugDescription)"
        case .typeMismatch(let type, let ctx):
            "Expected \(type) — \(ctx.debugDescription)"
        case .valueNotFound(let type, let ctx):
            "\(type) value missing — \(ctx.debugDescription)"
        case .dataCorrupted(let ctx):
            "Corrupted data — \(ctx.debugDescription)"
        @unknown default:
            error.localizedDescription
        }
    }
}
