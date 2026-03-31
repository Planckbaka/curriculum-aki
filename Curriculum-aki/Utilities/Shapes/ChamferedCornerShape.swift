import SwiftUI

/// Specifies which corners of a rectangle should be chamfered (cut at an angle).
nonisolated struct ChamferedCorners: OptionSet, Sendable {
    let rawValue: UInt8

    static let topLeft = ChamferedCorners(rawValue: 1 << 0)
    static let topRight = ChamferedCorners(rawValue: 1 << 1)
    static let bottomLeft = ChamferedCorners(rawValue: 1 << 2)
    static let bottomRight = ChamferedCorners(rawValue: 1 << 3)

    /// Chamfer all four corners.
    static let all: ChamferedCorners = [.topLeft, .topRight, .bottomLeft, .bottomRight]

    /// Default HSR signature: top-right corner only.
    static let signature: ChamferedCorners = [.topRight]

    /// Left side corners (top-left + bottom-left).
    static let left: ChamferedCorners = [.topLeft, .bottomLeft]

    /// Right side corners (top-right + bottom-right).
    static let right: ChamferedCorners = [.topRight, .bottomRight]
}

/// A rectangle shape with one or more corners chamfered (cut at an angle).
///
/// This is the signature visual element of the Honkai: Star Rail design language.
/// By default, only the top-right corner is chamfered, creating the iconic HSR look.
///
/// Usage:
/// ```swift
/// // Default: top-right chamfer (HSR signature)
/// ChamferedCornerShape()
///
/// // Custom: all corners chamfered
/// ChamferedCornerShape(cutSize: 12, corners: .all)
///
/// // Left side chamfered
/// ChamferedCornerShape(corners: .left)
/// ```
struct ChamferedCornerShape: Shape, Sendable {
    /// Size of the chamfer cut on each selected corner.
    var cutSize: CGFloat

    /// Which corners to chamfer.
    var corners: ChamferedCorners

    /// Creates a chamfered corner shape.
    /// - Parameters:
    ///   - cutSize: The length of each chamfer cut. Defaults to 8pt (HSR standard).
    ///   - corners: Which corners to chamfer. Defaults to top-right (HSR signature).
    init(cutSize: CGFloat = AppTheme.Chamfer.cutSize, corners: ChamferedCorners = .signature) {
        self.cutSize = cutSize
        self.corners = corners
    }

    func path(in rect: CGRect) -> Path {
        var path = Path()

        let w = rect.width
        let h = rect.height
        let cut = min(cutSize, min(w, h) / 2)

        // Start at top-left, proceeding clockwise.
        // top-left
        let tlStart: CGPoint
        if corners.contains(.topLeft) {
            tlStart = CGPoint(x: cut, y: 0)
        } else {
            tlStart = CGPoint(x: 0, y: 0)
        }

        // top-right
        let trStart: CGPoint
        let trEnd: CGPoint
        if corners.contains(.topRight) {
            trStart = CGPoint(x: w - cut, y: 0)
            trEnd = CGPoint(x: w, y: cut)
        } else {
            trStart = CGPoint(x: w, y: 0)
            trEnd = CGPoint(x: w, y: 0)
        }

        // bottom-right
        let brStart: CGPoint
        let brEnd: CGPoint
        if corners.contains(.bottomRight) {
            brStart = CGPoint(x: w, y: h - cut)
            brEnd = CGPoint(x: w - cut, y: h)
        } else {
            brStart = CGPoint(x: w, y: h)
            brEnd = CGPoint(x: w, y: h)
        }

        // bottom-left
        let blStart: CGPoint
        let blEnd: CGPoint
        if corners.contains(.bottomLeft) {
            blStart = CGPoint(x: cut, y: h)
            blEnd = CGPoint(x: 0, y: h - cut)
        } else {
            blStart = CGPoint(x: 0, y: h)
            blEnd = CGPoint(x: 0, y: h)
        }

        path.move(to: tlStart)
        path.addLine(to: trStart)
        path.addLine(to: trEnd)
        path.addLine(to: brStart)
        path.addLine(to: brEnd)
        path.addLine(to: blStart)
        path.addLine(to: blEnd)
        path.addLine(to: tlStart) // close top-left chamfer

        path.closeSubpath()
        return path
    }

    /// Returns the animatable data for shape transitions.
    var animatableData: CGFloat {
        get { cutSize }
        set { cutSize = newValue }
    }
}

// MARK: - Preview

#Preview("Chamfered Corner — Signature (top-right)") {
    ChamferedCornerShape(corners: .signature)
        .fill(AppTheme.Colors.surface)
        .overlay(
            ChamferedCornerShape(corners: .signature)
                .stroke(AppTheme.Colors.accent, lineWidth: 1)
        )
        .frame(width: 200, height: 120)
        .modifier(AppTheme.Shadows.amberGlow())
        .padding(40)
        .background(AppTheme.Colors.background)
}

#Preview("Chamfered Corner — All corners") {
    ChamferedCornerShape(cutSize: 12, corners: .all)
        .fill(AppTheme.Colors.surface)
        .overlay(
            ChamferedCornerShape(cutSize: 12, corners: .all)
                .stroke(AppTheme.Colors.tertiary, lineWidth: 1)
        )
        .frame(width: 200, height: 120)
        .modifier(AppTheme.Shadows.cyanGlow())
        .padding(40)
        .background(AppTheme.Colors.background)
}
