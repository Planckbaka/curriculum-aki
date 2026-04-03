import SwiftUI

/// Honkai: Star Rail inspired design tokens for the Curriculum app.
/// Use these tokens instead of raw color/spacing/shadow values.
///
/// All views should reference `AppTheme` values rather than hardcoding
/// colors, fonts, spacing, or shadows. This ensures visual consistency
/// and makes theme-wide changes trivial.
enum AppTheme {

    // MARK: - Brand Colors

    enum Colors {
        /// Primary background — Cosmic Dark
        static let background = Color(hex: "#0D1117")
        /// Card and list background — Nebula Surface
        static let surface = Color(hex: "#161B22")
        /// Popups and sheets — Elevated Dark
        static let elevated = Color(hex: "#1E2A3A")
        /// Primary accent — Trailblaze Amber
        static let accent = Color(hex: "#E8A838")
        /// Secondary accent — Quantum Violet (AI features, special states)
        static let secondary = Color(hex: "#8B5CF6")
        /// Tertiary accent — Star Cyan (selection, highlights, links)
        static let tertiary = Color(hex: "#00D4FF")
        /// Primary text — Cool White
        static let textPrimary = Color(hex: "#E2E8F0")
        /// Secondary text — Nebula Gray
        static let textSecondary = Color(hex: "#94A3B8")
        /// Success — Celestia Green
        static let success = Color(hex: "#34D399")
        /// Warning — Amber Glow
        static let warning = Color(hex: "#FBBF24")
        /// Error — Crimson Pulse
        static let error = Color(hex: "#F87171")
        /// Accent overlay (15% opacity for hover/pressed states)
        static let accentOverlay = Color(hex: "#E8A838").opacity(0.15)
        /// Subtle separator line
        static let separator = Color(hex: "#E2E8F0").opacity(0.08)
    }

    // MARK: - Course Colors (high-saturation for dark theme)

    enum CourseColors {
        static let trailblazeBlue = Color(hex: "#60A5FA")
        static let fireRed = Color(hex: "#F87171")
        static let quantumGreen = Color(hex: "#34D399")
        static let preservationAmber = Color(hex: "#FBBF24")
        static let abundanceViolet = Color(hex: "#A78BFA")
        static let harmonyTeal = Color(hex: "#22D3EE")
        static let destructionPink = Color(hex: "#F472B6")
        static let nihilitySteel = Color(hex: "#64748B")
        static let huntLime = Color(hex: "#A3E635")
        static let eruditionRust = Color(hex: "#FB923C")

        /// All course colors in display order with localized names.
        static let all: [(name: String, color: Color)] = [
            ("开拓蓝", trailblazeBlue),
            ("烈焰红", fireRed),
            ("量子绿", quantumGreen),
            ("守护琥珀", preservationAmber),
            ("丰饶紫", abundanceViolet),
            ("和谐青", harmonyTeal),
            ("毁灭粉", destructionPink),
            ("虚无钢", nihilitySteel),
            ("狩猎绿", huntLime),
            ("智识橙", eruditionRust),
        ]
    }

    // MARK: - Typography

    enum Typography {
        /// Page title — largeTitle, monospaced, heavy
        /// Automatically scales with Dynamic Type.
        static func heroTitle() -> Font {
            .system(.largeTitle, design: .monospaced).weight(.heavy)
        }

        /// Section heading — title3, monospaced, bold
        /// Automatically scales with Dynamic Type.
        static func sectionTitle() -> Font {
            .system(.title3, design: .monospaced).weight(.bold)
        }

        /// Card title — headline, monospaced
        /// Automatically scales with Dynamic Type.
        static func cardTitle() -> Font {
            .system(.headline, design: .monospaced)
        }

        /// Body text — standard body
        /// Automatically scales with Dynamic Type.
        static func body() -> Font {
            .system(.body)
        }

        /// Caption text — caption, monospaced, medium weight
        /// Automatically scales with Dynamic Type.
        static func caption() -> Font {
            .system(.caption, design: .monospaced).weight(.medium)
        }

        /// Badge / tag label — caption2, monospaced, bold
        /// Automatically scales with Dynamic Type.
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
        static let xl: CGFloat = 24
    }

    // MARK: - Corner Radius

    enum CornerRadius {
        /// Tight corners for course blocks (compact feel)
        static let sharp: CGFloat = 4
        /// Standard cards and buttons
        static let standard: CGFloat = 8
        /// Sheets and large panels
        static let medium: CGFloat = 12
    }

    // MARK: - Chamfer Cut Size

    enum Chamfer {
        /// Signature HSR chamfer cut size
        static let cutSize: CGFloat = 8
    }

    // MARK: - Shadows & Glow

    enum Shadows {
        /// Subtle elevation shadow
        static func subtle() -> some ViewModifier {
            ShadowModifier(
                color: .black.opacity(0.3),
                radius: 4,
                y: 2
            )
        }

        /// Standard elevation shadow
        static func standard() -> some ViewModifier {
            ShadowModifier(
                color: .black.opacity(0.5),
                radius: 8,
                y: 4
            )
        }

        /// Trailblaze Amber glow (double-layer)
        static func amberGlow() -> some ViewModifier {
            GlowModifier(color: AppTheme.Colors.accent)
        }

        /// Star Cyan glow (double-layer)
        static func cyanGlow() -> some ViewModifier {
            GlowModifier(color: AppTheme.Colors.tertiary)
        }

        /// Quantum Violet glow (double-layer)
        static func violetGlow() -> some ViewModifier {
            GlowModifier(color: AppTheme.Colors.secondary)
        }
    }

    // MARK: - Animation

    enum Animation {
        /// Default spring animation for UI state changes (cards, buttons, selection).
        /// Use via `withAnimation(AppTheme.Animation.spring) { ... }`.
        static let spring = SwiftUI.Animation.spring(duration: 0.35, bounce: 0.15)

        /// Gentle spring for large layout transitions (display mode switch, tab change).
        static let springGentle = SwiftUI.Animation.spring(duration: 0.5, bounce: 0.1)

        /// Snappy spring for small interactive feedback (button press, toggle).
        static let springSnappy = SwiftUI.Animation.spring(duration: 0.25, bounce: 0.05)

        /// Standard ease-in-out for non-spring transitions (opacity, position).
        static let standardEase = SwiftUI.Animation.easeInOut(duration: 0.3)

        /// Card appear transition — fade + scale up from slightly below.
        static func cardTransition() -> AnyTransition {
            .asymmetric(
                insertion: .opacity.combined(with: .scale(scale: 0.95)).combined(with: .move(edge: .bottom)),
                removal: .opacity.combined(with: .scale(scale: 0.95))
            )
        }

        /// Sheet / modal appear transition — fade + slide from bottom.
        static func slideTransition() -> AnyTransition {
            .asymmetric(
                insertion: .opacity.combined(with: .move(edge: .bottom)),
                removal: .opacity.combined(with: .move(edge: .bottom))
            )
        }
    }

    // MARK: - Gradients

    enum Gradients {
        /// Main background gradient (vertical, Cosmic Dark to slightly lighter)
        static let background = LinearGradient(
            colors: [
                AppTheme.Colors.background,
                Color(hex: "#161B22"),
            ],
            startPoint: .top,
            endPoint: .bottom
        )

        /// Trailblaze Amber accent gradient (horizontal)
        static let amberAccent = LinearGradient(
            colors: [
                Color(hex: "#E8A838"),
                Color(hex: "#F0C060"),
            ],
            startPoint: .leading,
            endPoint: .trailing
        )

        /// Card shimmer overlay (diagonal, subtle)
        static let cardShimmer = LinearGradient(
            colors: [
                .white.opacity(0.0),
                .white.opacity(0.03),
                .white.opacity(0.0),
            ],
            startPoint: .bottomLeading,
            endPoint: .topTrailing
        )

        /// Neon separator line (horizontal, fading at edges)
        static let neonSeparator = LinearGradient(
            colors: [
                AppTheme.Colors.accent.opacity(0.0),
                AppTheme.Colors.accent.opacity(0.4),
                AppTheme.Colors.accent.opacity(0.0),
            ],
            startPoint: .leading,
            endPoint: .trailing
        )
    }
}

// MARK: - Shadow & Glow ViewModifiers

private struct ShadowModifier: ViewModifier {
    let color: Color
    let radius: CGFloat
    let y: CGFloat

    func body(content: Content) -> some View {
        content.shadow(color: color, radius: radius, x: 0, y: y)
    }
}

private struct GlowModifier: ViewModifier {
    let color: Color

    func body(content: Content) -> some View {
        content
            .shadow(color: color.opacity(0.6), radius: 8, x: 0, y: 0)
            .shadow(color: color.opacity(0.3), radius: 20, x: 0, y: 0)
    }
}
