import SwiftUI
import SwiftData

@main
struct Curriculum_akiApp: App {
    let container: ModelContainer
    let keychain = KeychainService()

    var body: some Scene {
        WindowGroup {
            ZStack {
                AppTheme.Gradients.background.ignoresSafeArea()

                TabView {
                    Tab("课表", systemImage: "calendar") {
                        NavigationStack {
                            SchedulePlaceholderView()
                        }
                    }

                    Tab("AI", systemImage: "sparkles") {
                        NavigationStack {
                            AIChatView(keychain: keychain)
                        }
                    }

                    Tab("设置", systemImage: "gearshape") {
                        NavigationStack {
                            SettingsPlaceholderView(keychain: keychain)
                        }
                    }
                }
                .tint(AppTheme.Colors.accent)
            }
            .preferredColorScheme(.dark)
        }
        .modelContainer(container)
    }

    init() {
        let appearance = UITabBarAppearance()
        appearance.configureWithOpaqueBackground()
        appearance.backgroundColor = UIColor(AppTheme.Colors.surface)
        UITabBar.appearance().standardAppearance = appearance
        UITabBar.appearance().scrollEdgeAppearance = appearance

        do {
            container = try ModelContainer(
                for: Course.self, ScheduleItem.self, Semester.self,
                AIConversation.self, AIChatMessage.self,
                Exam.self,
                migrationPlan: CurriculumMigrationPlan.self
            )
        } catch {
            fatalError("Could not initialize ModelContainer: \(error)")
        }
    }
}
