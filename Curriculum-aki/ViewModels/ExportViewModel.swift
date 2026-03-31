import Foundation
import Observation
import SwiftData
import SwiftUI

@MainActor
@Observable
final class ExportViewModel {
    // MARK: - State

    var errorMessage: String?
    var isExporting = false
    var exportedFileURL: URL?
    var showShareSheet = false

    // MARK: - Dependencies

    private let exportService: any ExportService

    init(exportService: any ExportService = CurriculumExportService()) {
        self.exportService = exportService
    }

    // MARK: - Methods

    /// Export a semester to a JSON file and present the share sheet.
    func exportSemester(_ semester: Semester) {
        isExporting = true
        errorMessage = nil

        do {
            let url = try exportService.exportToJSON(semester: semester)
            exportedFileURL = url
            showShareSheet = true
        } catch {
            errorMessage = error.localizedDescription
        }

        isExporting = false
    }
}
