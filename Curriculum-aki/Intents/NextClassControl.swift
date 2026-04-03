import AppIntents
import ControlCenter
import SwiftUI

// MARK: - Next Class Control Center Widget (iOS 18+)

/// Displays a countdown to the next class in Control Center.
///
/// Uses the ControlWidget protocol available on iOS 18+.
/// Tapping the control opens the app's schedule tab.
@available(iOS 18.0, *)
struct NextClassControl: ControlWidget {
    static let kind: String = "CurriculumNextClassControl"

    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: Self.kind) {
            ControlWidgetToggle(
                "下节课倒计时",
                isOn: true,
                action: OpenScheduleIntent()
            ) { _ in
                Label {
                    Text(nextClassTitle())
                } icon: {
                    Image(systemName: "book.circle.fill")
                }
            }
            .tint(.blue)
        }
        .displayName("下一节课")
        .description("显示下一节课的倒计时信息")
    }

    private func nextClassTitle() -> String {
        guard let data = AppGroupConstants.sharedDefaults.data(
            forKey: AppGroupConstants.Keys.todayCourses
        ) else {
            return "暂无课程"
        }

        guard let scheduleData = try? TodayScheduleData.decode(from: data) else {
            return "暂无课程"
        }

        let now = Date()
        let nowMinutes = now.hour * 60 + now.minute

        for item in scheduleData.items {
            let startMinutes = item.startHour * 60 + item.startMinute
            let endMinutes = item.endHour * 60 + item.endMinute

            if nowMinutes >= startMinutes && nowMinutes < endMinutes {
                return "\(item.courseName) 上课中"
            }

            if nowMinutes < startMinutes {
                let minutesUntil = startMinutes - nowMinutes
                return "\(item.courseName) \(minutesUntil)分钟后"
            }
        }

        return "今天没课了"
    }
}

// MARK: - Open Schedule Intent

/// Opens the app to the schedule tab when the Control Center widget is tapped.
struct OpenScheduleIntent: SetValueIntent {
    static var title: LocalizedStringResource = "打开课表"
    static var openAppWhenRun: Bool = true

    @Parameter(title: "启用", description: "切换控制状态")
    var value: Bool

    @MainActor
    func perform() async throws -> some IntentResult {
        // The app's onOpenURL handler will process the deep link.
        // Since openAppWhenRun is true, the app will come to foreground.
        return .result()
    }
}
