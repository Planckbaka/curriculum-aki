import Foundation
import Observation
import SwiftData

/// Strategy for resolving import conflicts.
enum ConflictStrategy: String, CaseIterable, Sendable {
    case skip = "跳过"
    case overwrite = "覆盖"
    case keepBoth = "保留两者"

    var displayName: String { rawValue }
}

@MainActor
@Observable
final class ImportViewModel {
    // MARK: - State

    var errorMessage: String?
    var isImporting = false
    var backup: CurriculumBackup?
    var conflicts: [ConflictInfo] = []
    var conflictStrategy: ConflictStrategy = .keepBoth
    var isPreviewReady = false

    /// Total number of courses in the backup.
    var courseCount: Int {
        backup?.semester.courses.count ?? 0
    }

    /// Total number of schedule items across all courses.
    var scheduleItemCount: Int {
        backup?.semester.courses.reduce(0) { $0 + $1.scheduleItems.count } ?? 0
    }

    /// Formatted export date from the backup.
    var exportedAtString: String {
        guard let date = backup?.exportedAt else { return "" }
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        formatter.locale = Locale(identifier: "zh_CN")
        return formatter.string(from: date)
    }

    // MARK: - Dependencies

    private let importService: any ImportService

    init(importService: any ImportService = CurriculumImportService()) {
        self.importService = importService
    }

    // MARK: - Methods

    /// Import a JSON file and prepare the preview.
    func importFromURL(_ url: URL, context: ModelContext, currentWeek: Int) {
        isImporting = true
        errorMessage = nil
        isPreviewReady = false
        backup = nil
        conflicts = []

        do {
            let result = try importService.importFromJSON(url: url)
            backup = result

            // Fetch existing schedule items for conflict detection
            let descriptor = FetchDescriptor<ScheduleItem>()
            let existingItems = (try? context.fetch(descriptor)) ?? []

            conflicts = importService.detectConflicts(
                backup: result,
                existingItems: existingItems,
                currentWeek: currentWeek
            )

            isPreviewReady = true
        } catch {
            errorMessage = error.localizedDescription
        }

        isImporting = false
    }

    /// Import a file (JSON or XLSX) and prepare the preview.
    /// The file type is detected from the URL extension.
    func importFromFileURL(_ url: URL, context: ModelContext, currentWeek: Int) {
        isImporting = true
        errorMessage = nil
        isPreviewReady = false
        backup = nil
        conflicts = []

        do {
            let ext = url.pathExtension.lowercased()
            let result: CurriculumBackup

            if ext == "xlsx" {
                result = try importService.importFromXLSX(url: url)
            } else {
                result = try importService.importFromJSON(url: url)
            }

            backup = result

            // Fetch existing schedule items for conflict detection
            let descriptor = FetchDescriptor<ScheduleItem>()
            let existingItems = (try? context.fetch(descriptor)) ?? []

            conflicts = importService.detectConflicts(
                backup: result,
                existingItems: existingItems,
                currentWeek: currentWeek
            )

            isPreviewReady = true
        } catch {
            errorMessage = error.localizedDescription
        }

        isImporting = false
    }

    /// Commit the import, applying the selected conflict strategy.
    func commitImport(context: ModelContext) {
        guard let backup else {
            errorMessage = "没有可导入的数据"
            return
        }

        do {
            switch conflictStrategy {
            case .skip:
                try importSkippingConflicts(backup: backup, context: context)
            case .overwrite:
                try importOverwritingConflicts(backup: backup, context: context)
            case .keepBoth:
                try importKeepingBoth(backup: backup, context: context)
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    /// Reset state for a new import.
    func reset() {
        backup = nil
        conflicts = []
        errorMessage = nil
        isPreviewReady = false
        isImporting = false
        conflictStrategy = .keepBoth
    }

    // MARK: - Private Import Strategies

    private func importSkippingConflicts(backup: CurriculumBackup, context: ModelContext) throws {
        let semester = buildFilteredSemester(
            backup: backup,
            shouldSkip: { courseIndex, itemIndex in
                self.conflicts.contains { $0.courseIndex == courseIndex && $0.scheduleItemIndex == itemIndex }
            },
            context: context
        )
        guard semester.courses.contains(where: { !$0.scheduleItems.isEmpty || true }) else {
            // Insert semester even if all courses had conflicts
            context.insert(semester)
            try context.save()
            return
        }
        context.insert(semester)
        try context.save()
    }

    private func importOverwritingConflicts(backup: CurriculumBackup, context: ModelContext) throws {
        // Delete existing conflicting items first
        let descriptor = FetchDescriptor<ScheduleItem>()
        let existingItems = (try? context.fetch(descriptor)) ?? []

        for conflict in conflicts {
            let matchingItems = existingItems.filter { item in
                guard let course = item.course else { return false }
                return course.name == conflict.existingCourseName &&
                    item.weekday == conflict.weekday
            }
            for item in matchingItems {
                context.delete(item)
            }
        }

        let semester = backup.semester.toModel()
        context.insert(semester)
        try context.save()
    }

    private func importKeepingBoth(backup: CurriculumBackup, context: ModelContext) throws {
        let semester = backup.semester.toModel()
        context.insert(semester)
        try context.save()
    }

    private func buildFilteredSemester(
        backup: CurriculumBackup,
        shouldSkip: (Int, Int) -> Bool,
        context: ModelContext
    ) -> Semester {
        let semesterModel = Semester(
            name: backup.semester.name,
            startDate: backup.semester.startDate,
            endDate: backup.semester.endDate,
            totalWeeks: backup.semester.totalWeeks,
            isCurrent: false
        )

        var filteredCourses: [Course] = []
        for (courseIndex, courseDTO) in backup.semester.courses.enumerated() {
            let course = Course(
                name: courseDTO.name,
                instructor: courseDTO.instructor,
                location: courseDTO.location,
                colorHex: courseDTO.colorHex
            )
            course.semester = semesterModel

            var filteredItems: [ScheduleItem] = []
            for (itemIndex, itemDTO) in courseDTO.scheduleItems.enumerated() {
                if shouldSkip(courseIndex, itemIndex) { continue }
                let item = itemDTO.toModel()
                item.course = course
                filteredItems.append(item)
            }
            course.scheduleItems = filteredItems
            filteredCourses.append(course)
        }
        semesterModel.courses = filteredCourses
        return semesterModel
    }
}
