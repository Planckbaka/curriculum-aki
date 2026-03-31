import SwiftUI

// MARK: - Shimmer Effect Modifier

/// A ViewModifier that sweeps a shimmer highlight from leading to trailing.
/// The highlight band travels across the content in a repeating 1.5s cycle.
private struct ShimmerModifier: ViewModifier {
    @State private var phase: CGFloat = -1

    func body(content: Content) -> some View {
        content
            .foregroundStyle(AppTheme.Colors.elevated)
            .mask(
                GeometryReader { geometry in
                    let width = geometry.size.width
                    LinearGradient(
                        stops: [
                            .init(color: .white.opacity(0.3), location: 0.0),
                            .init(color: .white, location: 0.35),
                            .init(color: .white.opacity(0.3), location: 0.7),
                        ],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                    .frame(width: width * 2.5)
                    .offset(x: phase * width * 2.5)
                }
            )
            .animation(
                .linear(duration: 1.5).repeatForever(autoreverses: false),
                value: phase
            )
            .onAppear { phase = 1 }
    }
}

// MARK: - ShimmerView

/// A skeleton loading placeholder that applies a shimmer gradient mask over
/// custom content. Use this to build loading skeletons that match your layout.
///
/// Usage:
/// ```swift
/// ShimmerView {
///     VStack(alignment: .leading, spacing: AppTheme.Spacing.sm) {
///         RoundedRectangle(cornerRadius: AppTheme.CornerRadius.standard)
///             .frame(height: 20)
///         RoundedRectangle(cornerRadius: AppTheme.CornerRadius.sharp)
///             .frame(height: 14)
///             .frame(maxWidth: 180)
///     }
///     .padding(AppTheme.Spacing.md)
/// }
/// ```
@MainActor
struct ShimmerView<Content: View>: View {
    /// Placeholder content that the shimmer mask sweeps over.
    let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        content
            .modifier(ShimmerModifier())
    }
}

// MARK: - ShimmerLine

/// A single rounded-rectangle placeholder line with a pre-applied shimmer.
///
/// Usage:
/// ```swift
/// ShimmerLine(height: 20)
/// ShimmerLine(width: 180, height: 14)
/// ```
@MainActor
struct ShimmerLine: View {
    var width: CGFloat?
    var height: CGFloat = 16

    var body: some View {
        ShimmerView {
            RoundedRectangle(cornerRadius: AppTheme.CornerRadius.sharp)
                .fill(AppTheme.Colors.elevated)
                .frame(width: width, height: height)
                .frame(maxWidth: width == nil ? .infinity : nil)
        }
    }
}

// MARK: - HSRActivityIndicatorView

/// A Honkai: Star Rail themed loading indicator using a rotating hexagon
/// with an amber glow and optional text label.
///
/// Usage:
/// ```swift
/// HSRActivityIndicatorView()
/// HSRActivityIndicatorView(size: 60, message: "正在保存")
/// ```
@MainActor
struct HSRActivityIndicatorView: View {
    var size: CGFloat = 40
    var message: String?

    @State private var isRotating = false
    @State private var isPulsing = false

    var body: some View {
        VStack(spacing: AppTheme.Spacing.md) {
            hexagonSpinner

            if let message {
                Text(message)
                    .font(AppTheme.Typography.caption())
                    .foregroundStyle(AppTheme.Colors.textSecondary)
            }
        }
    }

    private var hexagonSpinner: some View {
        HexagonShape()
            .stroke(AppTheme.Colors.accent, lineWidth: 2)
            .frame(width: size, height: size)
            .overlay(
                HexagonShape()
                    .fill(AppTheme.Colors.accent.opacity(0.15))
                    .frame(width: size, height: size)
            )
            .modifier(AppTheme.Shadows.amberGlow())
            .scaleEffect(isPulsing ? 1.1 : 0.9)
            .animation(
                .easeInOut(duration: 1.0).repeatForever(autoreverses: true),
                value: isPulsing
            )
            .rotationEffect(.degrees(isRotating ? 360 : 0))
            .animation(
                .linear(duration: 2.0).repeatForever(autoreverses: false),
                value: isRotating
            )
            .onAppear {
                isRotating = true
                isPulsing = true
            }
    }
}

// MARK: - Preview

#Preview("Shimmer — Card Skeleton") {
    VStack(alignment: .leading, spacing: AppTheme.Spacing.md) {
        // Card skeleton
        ShimmerView {
            VStack(alignment: .leading, spacing: AppTheme.Spacing.sm) {
                RoundedRectangle(cornerRadius: AppTheme.CornerRadius.standard)
                    .frame(height: 24)
                HStack(spacing: AppTheme.Spacing.sm) {
                    RoundedRectangle(cornerRadius: AppTheme.CornerRadius.sharp)
                        .frame(width: 80, height: 16)
                    RoundedRectangle(cornerRadius: AppTheme.CornerRadius.sharp)
                        .frame(width: 120, height: 16)
                }
                RoundedRectangle(cornerRadius: AppTheme.CornerRadius.sharp)
                    .frame(height: 14)
                    .frame(maxWidth: 200)
            }
            .padding(AppTheme.Spacing.md)
        }

        // Individual shimmer lines
        ShimmerLine(height: 20)
        ShimmerLine(width: 160, height: 14)
        ShimmerLine(height: 16)
    }
    .padding(AppTheme.Spacing.lg)
    .background(AppTheme.Colors.background)
}

#Preview("HSR Activity Indicator") {
    VStack(spacing: AppTheme.Spacing.xl) {
        HSRActivityIndicatorView()

        HSRActivityIndicatorView(size: 60, message: "正在保存")
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .background(AppTheme.Colors.background)
}
