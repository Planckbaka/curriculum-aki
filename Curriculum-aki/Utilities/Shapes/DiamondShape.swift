import SwiftUI

/// A diamond (rhombus) shape centered in its bounding rect.
///
/// Used for accent markers and decorative elements throughout the HSR theme.
/// Commonly placed as inline icons, bullet markers, or corner decorations.
///
/// Usage:
/// ```swift
/// DiamondShape()
///     .fill(AppTheme.Colors.accent)
///     .frame(width: 8, height: 8)
/// ```
struct DiamondShape: Shape, Sendable {
    func path(in rect: CGRect) -> Path {
        var path = Path()

        let midX = rect.midX
        let midY = rect.midY
        let halfW = rect.width / 2
        let halfH = rect.height / 2

        path.move(to: CGPoint(x: midX, y: midY - halfH)) // top
        path.addLine(to: CGPoint(x: midX + halfW, y: midY)) // right
        path.addLine(to: CGPoint(x: midX, y: midY + halfH)) // bottom
        path.addLine(to: CGPoint(x: midX - halfW, y: midY)) // left
        path.closeSubpath()

        return path
    }
}

// MARK: - Preview

#Preview("Diamond Shape") {
    VStack(spacing: AppTheme.Spacing.lg) {
        // Small accent diamond
        DiamondShape()
            .fill(AppTheme.Colors.accent)
            .frame(width: 8, height: 8)

        // Medium decorative diamond
        DiamondShape()
            .fill(AppTheme.Colors.tertiary)
            .frame(width: 16, height: 16)

        // Large diamond with stroke
        DiamondShape()
            .stroke(AppTheme.Colors.secondary, lineWidth: 2)
            .frame(width: 32, height: 32)
    }
    .padding(40)
    .background(AppTheme.Colors.background)
}
