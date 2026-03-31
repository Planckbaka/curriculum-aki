import Foundation
import OSLog
import UserNotifications

/// Protocol for notification scheduling, enabling testability with mocks.
protocol NotificationServiceProtocol {
    func requestPermission() async -> Bool
    func scheduleWeeklyReminders(
        semesterStart: Date,
        semesterTotalWeeks: Int,
        scheduleItems: [ScheduleReminderItem],
        currentWeek: Int,
        minutesBefore: Int
    ) async
    func cancelAll() async
}

/// A simple data struct representing a schedule item for notification scheduling.
/// Used to pass schedule data across actor boundaries without referencing @Model types.
struct ScheduleReminderItem: Sendable {
    let id: UUID
    let weekday: Int
    let startHour: Int
    let startMinute: Int
    let courseName: String
    let courseLocation: String
}

/// Schedules local notifications for upcoming classes.
///
/// Each notification fires N minutes before a class starts, only on days
/// that have scheduled classes. Notifications are rescheduled weekly.
actor NotificationService: NotificationServiceProtocol {
    private let logger = Logger(
        subsystem: "linmeiq.Curriculum-aki",
        category: "Notification"
    )

    // MARK: - Permission

    func requestPermission() async -> Bool {
        do {
            let center = UNUserNotificationCenter.current()
            let granted = try await center.requestAuthorization(options: [.alert, .sound, .badge])
            if granted {
                logger.info("Notification permission granted")
            } else {
                logger.info("Notification permission denied")
            }
            return granted
        } catch {
            logger.error("Notification permission error: \(error.localizedDescription)")
            return false
        }
    }

    // MARK: - Schedule

    func scheduleWeeklyReminders(
        semesterStart: Date,
        semesterTotalWeeks: Int,
        scheduleItems: [ScheduleReminderItem],
        currentWeek: Int,
        minutesBefore: Int
    ) async {
        let center = UNUserNotificationCenter.current()

        // Cancel existing curriculum reminders
        let pending = await center.pendingNotificationRequests()
        let idsToRemove = pending.filter { $0.identifier.hasPrefix("curriculum-") }
            .map { $0.identifier }
        center.removePendingNotificationRequests(withIdentifiers: idsToRemove)

        // Determine the Monday of the current week
        let calendar = Calendar.current
        let today = Date()
        guard let weekStart = findMonday(of: today, calendar: calendar) else {
            logger.error("Could not determine Monday of current week")
            return
        }

        // Schedule notifications for each class this week
        for item in scheduleItems {
            let daysToAdd = item.weekday - 1 // weekday 1=Monday, so offset is 0-based
            guard let classDay = calendar.date(byAdding: .day, value: daysToAdd, to: weekStart) else {
                continue
            }

            // Only schedule if the class day is today or in the future
            guard classDay >= calendar.startOfDay(for: today) else {
                continue
            }

            // Build the fire date components
            var dateComponents = calendar.dateComponents([.year, .month, .day], from: classDay)
            dateComponents.hour = item.startHour
            dateComponents.minute = item.startMinute

            // Create trigger with advance reminder
            let triggerDate = calendar.date(from: dateComponents)
            let triggerTime = triggerDate?.addingTimeInterval(-Double(minutesBefore * 60))

            guard let fireTime = triggerTime else { continue }
            let triggerComponents = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: fireTime)

            let trigger = UNCalendarNotificationTrigger(
                dateMatching: triggerComponents,
                repeats: false
            )

            let content = UNMutableNotificationContent()
            let courseName = item.courseName
            let location = item.courseLocation
            content.title = "课程提醒"
            if !location.isEmpty {
                content.body = "\(courseName) 将在 \(minutesBefore) 分钟后开始（\(location)）"
            } else {
                content.body = "\(courseName) 将在 \(minutesBefore) 分钟后开始"
            }
            content.sound = .default

            let identifier = "curriculum-\(item.id.uuidString)-\(currentWeek)"
            let request = UNNotificationRequest(
                identifier: identifier,
                content: content,
                trigger: trigger
            )

            do {
                try await center.add(request)
            } catch {
                logger.error("Failed to schedule notification: \(error.localizedDescription)")
            }
        }

        let count = scheduleItems.count
        logger.info("Scheduled \(count) class reminders for week \(currentWeek)")
    }

    // MARK: - Cancel

    func cancelAll() async {
        let center = UNUserNotificationCenter.current()
        let pending = await center.pendingNotificationRequests()
        let idsToRemove = pending.filter { $0.identifier.hasPrefix("curriculum-") }
            .map { $0.identifier }
        center.removePendingNotificationRequests(withIdentifiers: idsToRemove)
        logger.info("Cancelled all curriculum notifications")
    }

    // MARK: - Helpers

    private func findMonday(of date: Date, calendar: Calendar) -> Date? {
        let weekday = calendar.component(.weekday, from: date)
        // Calendar: 1=Sun, 2=Mon, ..., 7=Sat
        // We need daysToSubtract to get to Monday (2)
        let daysToSubtract: Int
        if weekday == 1 {
            // Sunday -> go back 6 days
            daysToSubtract = 6
        } else {
            // Mon(2)->0, Tue(3)->1, ..., Sat(7)->5
            daysToSubtract = weekday - 2
        }
        return calendar.date(byAdding: .day, value: -daysToSubtract, to: date)
    }
}
