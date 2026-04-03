import CoreSpotlight
import SwiftUI
import SwiftData

@main
struct Curriculum_akiApp: App {
    let container: ModelContainer
    let keychain = KeychainService()
    @AppStorage("selectedTab") private var selectedTab: Int = 0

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
            .onAppear {
                refreshSharedData()
                indexSpotlightCourses()
                LiveActivityManager.updateLiveActivity()
            }
            .onOpenURL { url in
                handleDeepLink(url)
            }
            .onContinueUserActivity(.searchableItem) { activity in
                handleSpotlightActivity(activity)
            }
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
                Exam.self,
                migrationPlan: CurriculumMigrationPlan.self
            )
            ModelContextProvider.configure(container: container)
        } catch {
            fatalError("Could not initialize ModelContainer: \(error)")
        }
    }

    // MARK: - Spotlight Indexing

    private func indexSpotlightCourses() {
        let context = container.mainContext
        SpotlightIndexService.indexAllCourses(context: context)
    }

    // MARK: - Spotlight Activity Handling

    private func handleSpotlightActivity(_ activity: NSUserActivity) {
        // Navigate to schedule tab when a Spotlight result is tapped
        selectedTab = 0
    }

    // MARK: - Deep Link Handling

    private func handleDeepLink(_ url: URL) {
        guard url.scheme == "curriculumaki" else { return }

        switch url.host {
        case "schedule":
            selectedTab = 0
        case "ai":
            selectedTab = 1
        case "settings":
            selectedTab = 2
        default:
            break
        }
    }

    // MARK: - Shared Data Refresh

    private func refreshSharedData() {
        let context = container.mainContext

        // Fetch current semester
        let descriptor = FetchDescriptor<Semester>(
            predicate: #Predicate { $0.isCurrent == true }
        )

        guard let semester = try? context.fetch(descriptor).first else {
            return
        }

        ScheduleDataService.refreshSharedData(
            context: context,
            semesterStart: semester.startDate,
            totalWeeks: semester.totalWeeks
        )
    }
}
