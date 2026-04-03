import AppIntents

// MARK: - App Shortcuts Provider

/// Defines the App Shortcuts available for Siri voice commands.
///
/// Each shortcut maps a voice phrase to an AppIntent action,
/// enabling users to query their schedule hands-free.
struct CurriculumShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        [
            AppShortcut(
                intent: GetNextClass(),
                phrases: [
                    "我下节课是什么",
                    "下一节课在\(.applicationName)",
                    "查下节课"
                ],
                shortTitle: "查询下节课",
                systemImageName: "clock.badge"
            ),

            AppShortcut(
                intent: GetTodaySchedule(),
                phrases: [
                    "今天有什么课",
                    "今天的课程\(.applicationName)",
                    "今日课表"
                ],
                shortTitle: "查询今日课程",
                systemImageName: "calendar.badge.clock"
            ),

            AppShortcut(
                intent: GetWeekSchedule(),
                phrases: [
                    "这周有几门课",
                    "本周课程\(.applicationName)",
                    "这周课表"
                ],
                shortTitle: "查询本周课程",
                systemImageName: "calendar.badge"
            )
        ]
    }
}
