import ActivityKit
import Foundation

/// Attributes for the "Next Class" Live Activity.
///
/// `NextClassAttributes` contains static data set when the Live Activity starts.
/// `NextClassContentState` contains dynamic data that updates over time.
///
/// The ActivityKit framework uses these to render the Dynamic Island and
/// Lock Screen Live Activity views.
struct NextClassAttributes: ActivityAttributes, Sendable {
    /// Static data set at Live Activity creation time.
    /// Course name and color do not change during the activity's lifetime.
    let courseName: String
    let courseColorHex: String

    /// Dynamic content state updated as time progresses.
    struct ContentState: Codable, Hashable, Sendable {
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
