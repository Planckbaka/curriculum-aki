import UIKit

/// Centralized haptic feedback manager for the Curriculum app.
///
/// Wraps `UIImpactFeedbackGenerator`, `UINotificationFeedbackGenerator`,
/// and `UISelectionFeedbackGenerator` with app-specific semantic methods.
///
/// Usage:
/// ```swift
/// HapticManager.shared.buttonTap()     // light impact on button press
/// HapticManager.shared.cardLongPress() // medium impact on long press
/// HapticManager.shared.success()       // notification success
/// ```
@MainActor
final class HapticManager: Sendable {

    /// Shared singleton. Acceptable here because this is a thin UIKit wrapper
    /// with no mutable state and is only used from the main thread.
    static let shared = HapticManager()

    // MARK: - Generators

    private let lightImpact = UIImpactFeedbackGenerator(style: .light)
    private let mediumImpact = UIImpactFeedbackGenerator(style: .medium)
    private let heavyImpact = UIImpactFeedbackGenerator(style: .heavy)
    private let selection = UISelectionFeedbackGenerator()
    private let notification = UINotificationFeedbackGenerator()

    private init() {
        // Pre-prepare generators so first use has no perceptible delay.
        lightImpact.prepare()
        mediumImpact.prepare()
        heavyImpact.prepare()
        selection.prepare()
        notification.prepare()
    }

    // MARK: - Semantic Haptics

    /// Light impact — button taps, picker selection, toggle.
    func buttonTap() {
        lightImpact.impactOccurred()
        lightImpact.prepare()
    }

    /// Medium impact — card long press, drag begin.
    func cardLongPress() {
        mediumImpact.impactOccurred()
        mediumImpact.prepare()
    }

    /// Heavy impact — destructive actions, significant state change.
    func heavyAction() {
        heavyImpact.impactOccurred()
        heavyImpact.prepare()
    }

    /// Selection changed — week selector, segment picker, slider.
    func selectionChanged() {
        selection.selectionChanged()
        selection.prepare()
    }

    /// Notification: success — save, import/export complete.
    func success() {
        notification.notificationOccurred(.success)
        notification.prepare()
    }

    /// Notification: error — validation failure, network error.
    func error() {
        notification.notificationOccurred(.error)
        notification.prepare()
    }

    /// Notification: warning — conflict detected.
    func warning() {
        notification.notificationOccurred(.warning)
        notification.prepare()
    }
}
