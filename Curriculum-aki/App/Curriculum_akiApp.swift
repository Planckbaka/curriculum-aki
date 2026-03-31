import SwiftUI
import SwiftData

@main
struct Curriculum_akiApp: App {
    let container: ModelContainer
    let keychain = KeychainService()
    @State private var selectedTab: Int = 0

    var body: some Scene {
        WindowGroup {
            ZStack {
                AppTheme.Gradients.background.ignoresSafeArea()

                TabView(selection: $selectedTab) {
                    Tab("课表", systemImage: "calendar", value: 0) {
                        NavigationStack {
                            SchedulePlaceholderView()
                        }
                    }

                    Tab("AI", systemImage: "sparkles", value: 1) {
                        NavigationStack {
                            AIChatView(keychain: keychain)
                        }
                    }

                    Tab("设置", systemImage: "gearshape", value: 2) {
                        NavigationStack {
                            SettingsPlaceholderView(keychain: keychain)
                        }
                    }
                }
                .tint(AppTheme.Colors.accent)
                .onChange(of: selectedTab) { _, _ in
                    HapticManager.shared.selectionChanged()
                }
            }
            .preferredColorScheme(.dark)
        }
        .modelContainer(container)
    }

    init() {
        if #available(iOS 26, *) {
            // iOS 26+ uses Liquid Glass TabBar by default — no manual appearance needed.
        } else {
            let appearance = UITabBarAppearance()
            appearance.configureWithOpaqueBackground()
            appearance.backgroundColor = UIColor(AppTheme.Colors.surface)
            UITabBar.appearance().standardAppearance = appearance
            UITabBar.appearance().scrollEdgeAppearance = appearance
        }

        do {
            container = try ModelContainer(
                for: Course.self, ScheduleItem.self, Semester.self,
                AIConversation.self, AIChatMessage.self,
                migrationPlan: CurriculumMigrationPlan.self
            )
        } catch {
            fatalError("Could not initialize ModelContainer: \(error)")
        }
    }
}
