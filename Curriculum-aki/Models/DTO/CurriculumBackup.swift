import Foundation

/// Top-level backup container for curriculum data export/import.
/// Wraps a semester with all its courses and schedule items.
struct CurriculumBackup: Codable, Sendable, Equatable {
    /// Schema version for forward compatibility (currently V1).
    var version: Int
    /// Timestamp when this backup was exported.
    var exportedAt: Date
    /// The semester data including nested courses and schedule items.
    var semester: SemesterDTO

    /// Current schema version constant.
    static let currentVersion = 1
}

// MARK: - Convenience Initializer

extension CurriculumBackup {
    /// Create a backup from a SwiftData `Semester` model.
    /// Sets `version` to `currentVersion` and `exportedAt` to now.
    init(from model: Semester) {
        self.version = Self.currentVersion
        self.exportedAt = Date()
        self.semester = SemesterDTO(from: model)
    }
}
