import SwiftUI
import Foundation

/// Lightweight theme tokens for the widget extension.
///
/// This is a self-contained copy of the main app's AppTheme color/spacing
/// tokens, since the widget extension cannot import the main app target.
/// Values must be kept in sync with the main app's `AppTheme`.
enum WidgetTheme {
    // MARK: - Brand Colors

    enum Colors {
        static let background = Color(hex: "#0D1117")
        static let surface = Color(hex: "#161B22")
        static let elevated = Color(hex: "#1E2A3A")
        static let accent = Color(hex: "#E8A838")
        static let secondary = Color(hex: "#8B5CF6")
        static let tertiary = Color(hex: "#00D4FF")
        static let textPrimary = Color(hex: "#E2E8F0")
        static let textSecondary = Color(hex: "#94A3B8")
        static let success = Color(hex: "#34D399")
        static let warning = Color(hex: "#FBBF24")
        static let error = Color(hex: "#F87171")
        static let separator = Color(hex: "#E2E8F0").opacity(0.08)
    }

    // MARK: - Typography

    enum Typography {
        static func cardTitle() -> Font {
            .system(.headline, design: .monospaced)
        }

        static func body() -> Font {
            .system(.body)
        }

        static func caption() -> Font {
            .system(.caption, design: .monospaced).weight(.medium)
        }

        static func badge() -> Font {
            .system(.caption2, design: .monospaced).weight(.bold)
        }
    }

    // MARK: - Spacing

    enum Spacing {
        static let xs: CGFloat = 4
        static let sm: CGFloat = 8
        static let md: CGFloat = 12
        static let lg: CGFloat = 16
    }

    // MARK: - Corner Radius

    enum CornerRadius {
        static let sharp: CGFloat = 4
        static let standard: CGFloat = 8
    }
}

// MARK: - Color Extension

extension Color {
    /// Create a Color from a hex string like "#4A90D9" or "4A90D9".
    init(hex: String) {
        let cleaned = hex.trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "#", with: "")
        var rgb: UInt64 = 0
        Scanner(string: cleaned).scanHexInt64(&rgb)

        let red = Double((rgb >> 16) & 0xFF) / 255.0
        let green = Double((rgb >> 8) & 0xFF) / 255.0
        let blue = Double(rgb & 0xFF) / 255.0
        self.init(red: red, green: green, blue: blue)
    }
}
