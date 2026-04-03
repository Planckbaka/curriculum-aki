import SwiftUI

// MARK: - HSR Card Modifier

/// Standard HSR card with chamfered corner, surface fill, subtle shadow, and shimmer overlay.
///
/// Apply via `.hsrCard()` on any view.
struct HSRCardModifier: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding(AppTheme.Spacing.md)
            .background(
                ChamferedCornerShape()
                    .fill(AppTheme.Colors.surface)
            )
            .modifier(AppTheme.Shadows.subtle())
            .overlay(
                ChamferedCornerShape()
                    .fill(AppTheme.Gradients.cardShimmer)
            )
            .overlay(
                ChamferedCornerShape()
                    .stroke(AppTheme.Colors.accent.opacity(0.2), lineWidth: 1)
            )
            .clipShape(ChamferedCornerShape())
    }
}

// MARK: - HSR Glow Card Modifier

/// Glow style options for `HSRGlowCardModifier`.
enum HSRGlowStyle: String, Sendable, CaseIterable {
    case amber
    case violet
    case cyan
}

/// HSR card with a colored glow effect (amber, violet, or cyan).
///
/// Apply via `.hsrGlowCard(.amber)`, `.hsrGlowCard(.violet)`, or `.hsrGlowCard(.cyan)`.
struct HSRGlowCardModifier: ViewModifier {
    let style: HSRGlowStyle

    init(style: HSRGlowStyle) {
        self.style = style
    }

    private var glowColor: Color {
        switch style {
        case .amber: AppTheme.Colors.accent
        case .violet: AppTheme.Colors.secondary
        case .cyan: AppTheme.Colors.tertiary
        }
    }

    func body(content: Content) -> some View {
        content
            .padding(AppTheme.Spacing.md)
            .background(
                ChamferedCornerShape()
                    .fill(AppTheme.Colors.surface)
            )
            .shadow(color: glowColor.opacity(0.6), radius: 8, x: 0, y: 0)
            .shadow(color: glowColor.opacity(0.3), radius: 20, x: 0, y: 0)
            .overlay(
                ChamferedCornerShape()
                    .fill(AppTheme.Gradients.cardShimmer)
            )
            .overlay(
                ChamferedCornerShape()
                    .stroke(glowColor, lineWidth: 1.5)
            )
            .clipShape(ChamferedCornerShape())
    }
}

// MARK: - HSR Neon Separator Modifier

/// A horizontal neon gradient separator line (1pt height).
///
/// Apply via `.hsrNeonSeparator()` on a view rendered as a divider.
struct HSRNeonSeparatorModifier: ViewModifier {
    func body(content: Content) -> some View {
        content
            .overlay(
                AppTheme.Gradients.neonSeparator
                    .frame(height: 1)
            )
    }
}

// MARK: - HSR Button Style

/// Amber gradient button with chamfered corner shape and haptic feedback.
///
/// Apply via `.buttonStyle(.hsrPrimary)`.
struct HSRButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(AppTheme.Typography.cardTitle())
            .foregroundStyle(AppTheme.Colors.background)
            .padding(.horizontal, AppTheme.Spacing.lg)
            .padding(.vertical, AppTheme.Spacing.sm)
            .background(
                ChamferedCornerShape()
                    .fill(AppTheme.Gradients.amberAccent)
            )
            .clipShape(ChamferedCornerShape())
            .scaleEffect(configuration.isPressed ? 0.97 : 1.0)
            .opacity(configuration.isPressed ? 0.8 : 1.0)
            .animation(AppTheme.Animation.springSnappy, value: configuration.isPressed)
            .onChange(of: configuration.isPressed) { _, isPressed in
                if isPressed {
                    HapticManager.shared.buttonTap()
                }
            }
    }
}

extension ButtonStyle where Self == HSRButtonStyle {
    /// Amber gradient HSR primary button style.
    static var hsrPrimary: HSRButtonStyle { HSRButtonStyle() }
}

// MARK: - HSR TextField Modifier

/// Dark theme text field with elevated background and optional amber focus border.
///
/// Apply via `.hsrTextField()` on a TextField or TextEditor.
struct HSRTextFieldModifier: ViewModifier {
    @FocusState private var isFocused: Bool

    func body(content: Content) -> some View {
        content
            .focused($isFocused)
            .padding(.horizontal, AppTheme.Spacing.md)
            .padding(.vertical, AppTheme.Spacing.sm)
            .background(
                RoundedRectangle(cornerRadius: AppTheme.CornerRadius.standard)
                    .fill(AppTheme.Colors.elevated)
            )
            .overlay(
                RoundedRectangle(cornerRadius: AppTheme.CornerRadius.standard)
                    .stroke(
                        isFocused ? AppTheme.Colors.accent : AppTheme.Colors.separator,
                        lineWidth: 1
                    )
            )
            .font(AppTheme.Typography.body())
            .foregroundStyle(AppTheme.Colors.textPrimary)
    }
}

// MARK: - View Convenience Extensions

extension View {
    /// Applies Dynamic Type scaling with a minimum scale factor of 0.7.
    ///
    /// Use on key text views (titles, labels, card content) to ensure they
    /// remain readable at large Dynamic Type sizes without breaking layout.
    /// The `.system(.xxx)` font styles already scale with Dynamic Type;
    /// this modifier ensures text can shrink if the container is too small.
    func dynamicTypeScaling() -> some View {
        minimumScaleFactor(0.7)
    }

    /// Wraps the view in a standard HSR card with chamfered corner, surface background,
    /// subtle shadow, shimmer overlay, and a faint accent border.
    func hsrCard() -> some View {
        modifier(HSRCardModifier())
    }

    /// Wraps the view in an HSR card with a colored glow effect.
    ///
    /// - Parameter style: The glow style (`.amber`, `.violet`, or `.cyan`).
    func hsrGlowCard(_ style: HSRGlowStyle) -> some View {
        modifier(HSRGlowCardModifier(style: style))
    }

    /// Overlays a horizontal neon gradient separator (1pt height).
    func hsrNeonSeparator() -> some View {
        modifier(HSRNeonSeparatorModifier())
    }

    /// Applies the HSR dark theme text field styling with elevated background,
    /// separator border, and amber focus highlight.
    func hsrTextField() -> some View {
        modifier(HSRTextFieldModifier())
    }

}

// MARK: - Preview

#Preview("HSR ViewModifiers") {
    ScrollView {
        VStack(spacing: AppTheme.Spacing.xl) {

            // MARK: HSR Card
            Text("HSRCardModifier")
                .font(AppTheme.Typography.cardTitle())
                .foregroundStyle(AppTheme.Colors.textPrimary)
                .hsrCard()

            // MARK: Glow Cards
            Text("Amber Glow")
                .font(AppTheme.Typography.cardTitle())
                .foregroundStyle(AppTheme.Colors.textPrimary)
                .hsrGlowCard(.amber)

            Text("Violet Glow")
                .font(AppTheme.Typography.cardTitle())
                .foregroundStyle(AppTheme.Colors.textPrimary)
                .hsrGlowCard(.violet)

            Text("Cyan Glow")
                .font(AppTheme.Typography.cardTitle())
                .foregroundStyle(AppTheme.Colors.textPrimary)
                .hsrGlowCard(.cyan)

            // MARK: Neon Separator
            Text("Above Separator")
                .font(AppTheme.Typography.caption())
                .foregroundStyle(AppTheme.Colors.textSecondary)
                .hsrNeonSeparator()
                .padding(.vertical, AppTheme.Spacing.sm)

            // MARK: HSR Button
            Button("HSR Primary Button") {
                // no-op
            }
            .buttonStyle(.hsrPrimary)

            // MARK: HSR TextField
            TextField("Enter text...", text: .constant(""))
                .hsrTextField()
        }
        .padding(AppTheme.Spacing.lg)
    }
    .background(AppTheme.Colors.background)
}
