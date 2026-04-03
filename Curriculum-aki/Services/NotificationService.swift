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
    func scheduleAttendanceReminders(
        scheduleItems: [ScheduleReminderItem],
        currentWeek: Int
    ) async
    func cancelAll() async
    func cancelAttendanceReminders() async
}

/// A simple data struct representing a schedule item for notification scheduling.
/// Used to pass schedule data across actor boundaries without referencing @Model types.
struct ScheduleReminderItem: Sendable {
    let id: UUID
    let weekday: Int
    let startHour: Int
    let startMinute: Int
    let endHour: Int
    let endMinute: Int
    let courseName: String
    let courseLocation: String
}

/// Schedules local notifications for upcoming classes.
///
/// Each notification fires N minutes before a class starts, only on days
/// that have scheduled classes. Notifications are rescheduled weekly.
///
/// iOS limits local notifications to 64 pending requests.
/// This service prioritizes the nearest upcoming notifications to stay within the limit.
actor NotificationService: NotificationServiceProtocol {
    private let logger = Logger(
        subsystem: "linmeiq.Curriculum-aki",
        category: "Notification"
    )

    /// iOS limits local notifications to 64 pending requests.
    /// We prioritize the nearest upcoming notifications to stay within this limit.
    private static let maxNotifications = 64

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

        // Build candidate notifications sorted by fire time (soonest first)
        var candidates: [(fireTime: Date, item: ScheduleReminderItem, classDay: Date)] = []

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

            // Only schedule if the fire time is in the future
            guard fireTime > today else { continue }

            candidates.append((fireTime: fireTime, item: item, classDay: classDay))
        }

        // Sort by fire time (soonest first) and limit to maxNotifications
        candidates.sort { $0.fireTime < $1.fireTime }
        let limitedCandidates = Array(candidates.prefix(Self.maxNotifications))

        if candidates.count > Self.maxNotifications {
            logger.info("Notification limit reached: pruning \(candidates.count - Self.maxNotifications) of \(candidates.count) candidates")
        }

        // Schedule the limited set of notifications
        for candidate in limitedCandidates {
            let triggerComponents = calendar.dateComponents(
                [.year, .month, .day, .hour, .minute],
                from: candidate.fireTime
            )

            let trigger = UNCalendarNotificationTrigger(
                dateMatching: triggerComponents,
                repeats: false
            )

            let content = UNMutableNotificationContent()
            let courseName = candidate.item.courseName
            let location = candidate.item.courseLocation
            content.title = "课程提醒"
            if !location.isEmpty {
                content.body = "\(courseName) 将在 \(minutesBefore) 分钟后开始（\(location)）"
            } else {
                content.body = "\(courseName) 将在 \(minutesBefore) 分钟后开始"
            }
            content.sound = .default

            let identifier = "curriculum-\(candidate.item.id.uuidString)-\(currentWeek)"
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

        logger.info("Scheduled \(limitedCandidates.count) class reminders for week \(currentWeek)")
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

    // MARK: - Attendance Reminders

    /// Register the attendance notification category with action buttons.
    func registerAttendanceCategory() {
        let presentAction = UNNotificationAction(
            identifier: AppConstants.AttendanceNotification.presentAction,
            title: "已到",
            options: []
        )
        let absentAction = UNNotificationAction(
            identifier: AppConstants.AttendanceNotification.absentAction,
            title: "缺课",
            options: []
        )
        let lateAction = UNNotificationAction(
            identifier: AppConstants.AttendanceNotification.lateAction,
            title: "迟到",
            options: []
        )

        let category = UNNotificationCategory(
            identifier: AppConstants.AttendanceNotification.categoryIdentifier,
            actions: [presentAction, absentAction, lateAction],
            intentIdentifiers: [],
            options: .customDismissAction
        )

        UNUserNotificationCenter.current().setNotificationCategories([category])
        logger.info("Registered attendance notification category")
    }

    /// Schedule attendance check reminders that fire 15 minutes after each class ends.
    func scheduleAttendanceReminders(
        scheduleItems: [ScheduleReminderItem],
        currentWeek: Int
    ) async {
        let center = UNUserNotificationCenter.current()

        // Register the attendance category
        registerAttendanceCategory()

        // Cancel existing attendance reminders
        let pending = await center.pendingNotificationRequests()
        let idsToRemove = pending.filter { $0.identifier.hasPrefix("attendance-") }
            .map { $0.identifier }
        center.removePendingNotificationRequests(withIdentifiers: idsToRemove)

        let calendar = Calendar.current
        let today = Date()
        guard let weekStart = findMonday(of: today, calendar: calendar) else {
            logger.error("Could not determine Monday of current week for attendance reminders")
            return
        }

        var candidateCount = 0

        for item in scheduleItems {
            let daysToAdd = item.weekday - 1
            guard let classDay = calendar.date(byAdding: .day, value: daysToAdd, to: weekStart) else {
                continue
            }

            // Only schedule for today or future days
            guard classDay >= calendar.startOfDay(for: today) else {
                continue
            }

            // Calculate end time + delay for attendance reminder
            let endTotalMinutes = item.endHour * 60 + item.endMinute
            let reminderTotalMinutes = endTotalMinutes + AppConstants.AttendanceNotification.reminderDelayMinutes
            let adjustedEndHour = reminderTotalMinutes / 60
            let adjustedEndMinute = reminderTotalMinutes % 60

            var dateComponents = calendar.dateComponents([.year, .month, .day], from: classDay)
            dateComponents.hour = adjustedEndHour
            dateComponents.minute = adjustedEndMinute

            guard let fireTime = calendar.date(from: dateComponents), fireTime > today else {
                continue
            }

            let triggerComponents = calendar.dateComponents(
                [.year, .month, .day, .hour, .minute],
                from: fireTime
            )

            let trigger = UNCalendarNotificationTrigger(
                dateMatching: triggerComponents,
                repeats: false
            )

            let content = UNMutableNotificationContent()
            let courseName = item.courseName
            content.title = "考勤提醒"
            content.body = "你上了 \(courseName) 吗？"
            content.sound = .default
            content.categoryIdentifier = AppConstants.AttendanceNotification.categoryIdentifier
            content.userInfo = [
                "courseName": courseName,
                "scheduleItemId": item.id.uuidString,
            ]

            let identifier = "attendance-\(item.id.uuidString)-\(currentWeek)"
            let request = UNNotificationRequest(
                identifier: identifier,
                content: content,
                trigger: trigger
            )

            do {
                try await center.add(request)
                candidateCount += 1
            } catch {
                logger.error("Failed to schedule attendance reminder: \(error.localizedDescription)")
            }
        }

        logger.info("Scheduled \(candidateCount) attendance reminders for week \(currentWeek)")
    }

    /// Cancel all attendance reminders.
    func cancelAttendanceReminders() async {
        let center = UNUserNotificationCenter.current()
        let pending = await center.pendingNotificationRequests()
        let idsToRemove = pending.filter { $0.identifier.hasPrefix("attendance-") }
            .map { $0.identifier }
        center.removePendingNotificationRequests(withIdentifiers: idsToRemove)
        logger.info("Cancelled all attendance reminders")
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
