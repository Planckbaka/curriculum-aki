import Foundation
import Observation
import SwiftData

@MainActor
@Observable
final class ExportViewModel {
    // MARK: - State

    var errorMessage: String?
    var isExporting = false
    var exportedFileURL: URL?
    var showShareSheet = false
    var exportFormat: ExportFormat = .json

    // MARK: - Format

    /// Supported export formats.
    enum ExportFormat: String, CaseIterable, Sendable {
        case json = "JSON"
        case xlsx = "XLSX"

        var displayName: String { rawValue }

        var fileExtension: String {
            switch self {
            case .json: "json"
            case .xlsx: "xlsx"
            }
        }
    }

    // MARK: - Dependencies

    private let exportService: any ExportService
    private let xlsxExportService: any XLSXExportServiceProtocol

    init(
        exportService: any ExportService = CurriculumExportService(),
        xlsxExportService: any XLSXExportServiceProtocol = XLSXExportService()
    ) {
        self.exportService = exportService
        self.xlsxExportService = xlsxExportService
    }

    // MARK: - Methods

    /// Export a semester and present the share sheet.
    /// Routes to JSON or XLSX based on the selected `exportFormat`.
    func exportSemester(_ semester: Semester) {
        isExporting = true
        errorMessage = nil

        do {
            let url: URL
            switch exportFormat {
            case .json:
                url = try exportService.exportToJSON(semester: semester)
            case .xlsx:
                url = try xlsxExportService.exportToXLSX(semester: semester)
            }
            exportedFileURL = url
            showShareSheet = true
        } catch {
            errorMessage = error.localizedDescription
        }

        isExporting = false
    }
}
