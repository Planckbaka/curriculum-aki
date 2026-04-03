import Foundation

/// Type aliases so widget code can reference short names.
/// The actual types live in the main app's shared files,
/// which are included in the widget target via Xcode group membership.
///
/// - `AppGroupConstants` (from Curriculum-aki/Utilities/AppGroupConstants.swift)
/// - `SharedScheduleItem` (from Curriculum-aki/Models/Shared/TodayScheduleData.swift)
/// - `TodayScheduleData` (from Curriculum-aki/Models/Shared/TodayScheduleData.swift)

/// Convenience alias used throughout widget code.
typealias WidgetScheduleItem = SharedScheduleItem

/// Convenience alias used throughout widget code.
typealias AppGroup = AppGroupConstants

/// Widget-specific wrapper for loading today's schedule data.
struct WidgetScheduleData: Codable, Sendable {
    let items: [SharedScheduleItem]
    let semesterName: String
    let generatedAt: String

    static func load() -> WidgetScheduleData? {
        let defaults = AppGroupConstants.sharedDefaults
        guard let data = defaults.data(forKey: AppGroupConstants.Keys.todayCourses) else {
            return nil
        }
        return try? JSONDecoder().decode(WidgetScheduleData.self, from: data)
    }
}
