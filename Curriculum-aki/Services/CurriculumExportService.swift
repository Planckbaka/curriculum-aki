import Foundation
import OSLog

// MARK: - Export Service Protocol

/// Protocol for exporting curriculum data to various formats.
protocol ExportService: Sendable {
    /// Export a semester's full data as a JSON file.
    /// - Returns: URL of the temporary JSON file.
    func exportToJSON(semester: Semester) throws -> URL
}

// MARK: - Curriculum Export Service

/// Concrete implementation of curriculum JSON export.
final class CurriculumExportService: ExportService, Sendable {

    private let encoder: JSONEncoder = {
        let enc = JSONEncoder()
        enc.outputFormatting = [.prettyPrinted, .sortedKeys]
        enc.dateEncodingStrategy = .iso8601
        return enc
    }()

    /// Export a semester to a JSON file in the temporary directory.
    /// - Parameter semester: The SwiftData `Semester` model to export.
    /// - Returns: URL of the written JSON file (caller is responsible for sharing).
    func exportToJSON(semester: Semester) throws -> URL {
        Logger.export.info("Exporting semester: \(semester.name)")

        let backup = CurriculumBackup(from: semester)

        let data = try encoder.encode(backup)

        let fileName = sanitizedFileName(from: semester.name)
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("\(fileName).json")

        try data.write(to: url, options: .atomic)

        Logger.export.info("Export complete: \(url.lastPathComponent), \(data.count) bytes")
        return url
    }

    // MARK: - Private Helpers

    /// Sanitize semester name for use as a file name.
    private func sanitizedFileName(from name: String) -> String {
        let invalid = CharacterSet(charactersIn: "/:\\*?\"<>|")
        let parts = name.components(separatedBy: invalid)
        let safe = parts.joined(separator: "_")
        let trimmed = safe.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? "curriculum_backup" : "curriculum_\(trimmed)"
    }
}
