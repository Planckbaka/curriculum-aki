import SwiftUI

/// A regular hexagon shape for HSR-themed decorative accents.
///
/// Used for background patterns, badge shapes, and decorative overlays.
/// The hexagon is oriented with a flat top and bottom (pointy sides).
///
/// Usage:
/// ```swift
/// HexagonShape()
///     .fill(AppTheme.Colors.accent.opacity(0.1))
///     .frame(width: 40, height: 40)
///
/// HexagonShape()
///     .stroke(AppTheme.Colors.accent.opacity(0.3), lineWidth: 1)
///     .frame(width: 80, height: 80)
/// ```
struct HexagonShape: Shape, Sendable {
    func path(in rect: CGRect) -> Path {
        var path = Path()

        let w = rect.width
        let h = rect.height
        let centerX = rect.midX
        let centerY = rect.midY

        // Regular hexagon vertices (flat-top orientation):
        // 0 = top-left, 1 = top-right, 2 = right,
        // 3 = bottom-right, 4 = bottom-left, 5 = left
        let points: [CGPoint] = [
            CGPoint(x: centerX - w / 4, y: centerY - h / 2),       // top-left
            CGPoint(x: centerX + w / 4, y: centerY - h / 2),       // top-right
            CGPoint(x: centerX + w / 2, y: centerY),               // right
            CGPoint(x: centerX + w / 4, y: centerY + h / 2),       // bottom-right
            CGPoint(x: centerX - w / 4, y: centerY + h / 2),       // bottom-left
            CGPoint(x: centerX - w / 2, y: centerY),               // left
        ]

        path.move(to: points[0])
        for index in 1..<points.count {
            path.addLine(to: points[index])
        }
        path.closeSubpath()

        return path
    }
}

// MARK: - Preview

#Preview("Hexagon Shape") {
    VStack(spacing: AppTheme.Spacing.lg) {
        // Small filled hexagon (badge)
        HexagonShape()
            .fill(AppTheme.Colors.accent.opacity(0.2))
            .overlay(
                HexagonShape()
                    .stroke(AppTheme.Colors.accent, lineWidth: 1)
            )
            .frame(width: 24, height: 24)

        // Medium hexagon (decorative element)
        HexagonShape()
            .stroke(AppTheme.Colors.tertiary.opacity(0.4), lineWidth: 1)
            .frame(width: 48, height: 48)

        // Large hexagon (background pattern)
        HexagonShape()
            .fill(AppTheme.Colors.secondary.opacity(0.08))
            .overlay(
                HexagonShape()
                    .stroke(AppTheme.Colors.secondary.opacity(0.2), lineWidth: 1)
            )
            .frame(width: 80, height: 80)
    }
    .padding(40)
    .background(AppTheme.Colors.background)
}
