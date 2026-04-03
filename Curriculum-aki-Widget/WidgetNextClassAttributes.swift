import ActivityKit
import Foundation

/// Attributes for the "Next Class" Live Activity.
///
/// This is a duplicate of the main app's NextClassAttributes, needed
/// because the widget extension cannot import the main app target.
/// Both copies must be kept in sync.
///
/// `NextClassAttributes` contains static data set when the Live Activity starts.
/// `NextClassContentState` contains dynamic data that updates over time.
struct NextClassAttributes: ActivityAttributes, Sendable {
    /// Static data set at Live Activity creation time.
    let courseName: String
    let courseColorHex: String

    /// Dynamic content state updated as time progresses.
    struct ContentState: Codable, Sendable {
        /// The classroom location.
        let location: String
        /// The instructor name.
        let instructor: String
        /// When the class starts (time interval since 1970).
        let classStartTime: TimeInterval
        /// When the class ends (time interval since 1970).
        let classEndTime: TimeInterval
        /// Whether the class has started (vs. countdown to start).
        let isClassInProgress: Bool
    }
}
