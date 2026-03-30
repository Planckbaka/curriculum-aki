import SwiftUI
import SwiftData

@main
struct Curriculum_akiApp: App {
    let container: ModelContainer

    init() {
        do {
            container = try ModelContainer(
                for: Course.self, ScheduleItem.self, Semester.self,
                migrationPlan: CurriculumMigrationPlan.self
            )
        } catch {
            fatalError("Could not initialize ModelContainer: \(error)")
        }
    }

    var body: some Scene {
        WindowGroup {
            TabView {
                Tab("课表", systemImage: "calendar") {
                    NavigationStack {
                        SchedulePlaceholderView()
                    }
                }

                Tab("AI", systemImage: "sparkles") {
                    NavigationStack {
                        AIPlaceholderView()
                    }
                }

                Tab("设置", systemImage: "gearshape") {
                    NavigationStack {
                        SettingsPlaceholderView()
                    }
                }
            }
        }
        .modelContainer(container)
    }
}
