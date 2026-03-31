import ActivityKit
import Foundation
import OSLog

/// Manages Live Activity lifecycle for the "Next Class" countdown feature.
///
/// Responsibilities:
/// - Start a Live Activity 30 minutes before the next class
/// - Update content state when the class starts (switch from countdown to progress)
/// - End the Live Activity when the class ends
///
/// Usage: Call `updateLiveActivity()` on app foreground and significant schedule changes.
final class LiveActivityManager {
    private static let logger = Logger(subsystem: "linmeiq.Curriculum-aki", category: "LiveActivity")

    /// The threshold in seconds before a class starts to begin the Live Activity.
    private static let preClassThreshold: TimeInterval = 30 * 60 // 30 minutes

    // MARK: - Public API

    /// Check the current schedule and start/update/end the Live Activity as needed.
    static func updateLiveActivity() {
        guard ActivityAuthorizationInfo().areActivitiesEnabled else {
            Self.logger.info("Live Activities not authorized, skipping update")
            return
        }

        let now = Date()
        let nextClass = findNextClass(from: now)

        // End any running activities that are stale
        endStaleActivities(currentDate: now)

        guard let next = nextClass else {
            Self.logger.info("No upcoming class found, ending all Live Activities")
            endAllActivities()
            return
        }

        let classStart = dateFrom(hour: next.startHour, minute: next.startMinute)
        let classEnd = dateFrom(hour: next.endHour, minute: next.endMinute)

        let timeUntilStart = classStart.timeIntervalSince(now)

        // Only start if within the pre-class threshold or class is in progress
        guard timeUntilStart <= preClassThreshold || now >= classStart else {
            Self.logger.info("Next class is too far away (\(Int(timeUntilStart/60)) min), not starting Live Activity")
            return
        }

        let isInProgress = now >= classStart && now < classEnd

        let state = NextClassAttributes.ContentState(
            location: next.location,
            instructor: next.instructor,
            classStartTime: classStart.timeIntervalSince1970,
            classEndTime: classEnd.timeIntervalSince1970,
            isClassInProgress: isInProgress
        )

        startOrUpdateActivity(
            courseName: next.courseName,
            colorHex: next.colorHex,
            state: state
        )
    }

    /// End all running Live Activities for this type.
    static func endAllActivities() {
        let activities = Activity<NextClassAttributes>.activities
        for activity in activities {
            Task {
                await activity.end(nil, dismissalPolicy: .immediate)
            }
        }
    }

    // MARK: - Private

    private static func findNextClass(from now: Date) -> SharedScheduleItem? {
        let defaults = AppGroupConstants.sharedDefaults
        guard let data = defaults.data(forKey: AppGroupConstants.Keys.todayCourses) else {
            return nil
        }

        let scheduleData: TodayScheduleData
        do {
            scheduleData = try TodayScheduleData.decode(from: data)
        } catch {
            Self.logger.error("Failed to decode shared schedule data: \(error.localizedDescription)")
            return nil
        }

        let nowMinutes = now.hour * 60 + now.minute

        // Find the next class that either:
        // 1. Hasn't started yet and is within 30 min, or
        // 2. Is currently in progress
        for item in scheduleData.items {
            let itemEnd = item.endMinutesFromMidnight
            let itemStart = item.startMinutesFromMidnight

            // Class is in progress
            if nowMinutes >= itemStart && nowMinutes < itemEnd {
                return item
            }

            // Class hasn't started yet
            if nowMinutes < itemStart {
                let minutesUntil = itemStart - nowMinutes
                if minutesUntil <= 30 {
                    return item
                }
                // Return the nearest upcoming class even if > 30 min away
                // (we won't start the LA, but we track it)
                return item
            }
        }

        return nil
    }

    private static func startOrUpdateActivity(
        courseName: String,
        colorHex: String,
        state: NextClassAttributes.ContentState
    ) {
        let attributes = NextClassAttributes(
            courseName: courseName,
            courseColorHex: colorHex
        )
        let content = ActivityContent(state: state, staleDate: nil)

        // Check if there's already a running activity for this course
        let existingActivity = Activity<NextClassAttributes>.activities.first { activity in
            activity.attributes.courseName == courseName
        }

        if let existing = existingActivity {
            Task {
                await existing.update(content)
                Self.logger.info("Updated existing Live Activity for: \(courseName)")
            }
        } else {
            do {
                let activity = try Activity.request(
                    attributes: attributes,
                    content: content,
                    pushType: nil
                )
                Self.logger.info("Started new Live Activity: \(activity.id) for \(courseName)")
            } catch {
                Self.logger.error("Failed to start Live Activity: \(error.localizedDescription)")
            }
        }
    }

    private static func endStaleActivities(currentDate: Date) {
        let activities = Activity<NextClassAttributes>.activities
        for activity in activities {
            let endTime = activity.content.state.classEndTime
            let endDate = Date(timeIntervalSince1970: endTime)
            if currentDate > endDate.addingTimeInterval(60) {
                Task {
                    await activity.end(nil, dismissalPolicy: .immediate)
                    Self.logger.info("Ended stale Live Activity: \(activity.id)")
                }
            }
        }
    }

    private static func dateFrom(hour: Int, minute: Int) -> Date {
        let calendar = Calendar.current
        let now = Date()
        var components = calendar.dateComponents([.year, .month, .day], from: now)
        components.hour = hour
        components.minute = minute
        components.second = 0
        return calendar.date(from: components) ?? now
    }
}
