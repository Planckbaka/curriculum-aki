import SwiftUI

/// Specifies which corners of a rectangle should be chamfered.
nonisolated struct WidgetChamferedCorners: OptionSet, Sendable {
    let rawValue: UInt8

    static let topLeft = WidgetChamferedCorners(rawValue: 1 << 0)
    static let topRight = WidgetChamferedCorners(rawValue: 1 << 1)
    static let bottomLeft = WidgetChamferedCorners(rawValue: 1 << 2)
    static let bottomRight = WidgetChamferedCorners(rawValue: 1 << 3)
    static let all: WidgetChamferedCorners = [.topLeft, .topRight, .bottomLeft, .bottomRight]
    static let signature: WidgetChamferedCorners = [.topRight]
}

/// A rectangle shape with one or more corners chamfered (cut at an angle).
///
/// This is the signature visual element of the Honkai: Star Rail design language.
/// For widgets, the default cutSize is 4pt (smaller than the app's 8pt).
struct WidgetChamferedCornerShape: Shape, Sendable {
    var cutSize: CGFloat
    var corners: WidgetChamferedCorners

    init(cutSize: CGFloat = 4, corners: WidgetChamferedCorners = .all) {
        self.cutSize = cutSize
        self.corners = corners
    }

    func path(in rect: CGRect) -> Path {
        var path = Path()

        let w = rect.width
        let h = rect.height
        let cut = min(cutSize, min(w, h) / 2)

        let tlStart: CGPoint
        if corners.contains(.topLeft) {
            tlStart = CGPoint(x: cut, y: 0)
        } else {
            tlStart = CGPoint(x: 0, y: 0)
        }

        let trStart: CGPoint
        let trEnd: CGPoint
        if corners.contains(.topRight) {
            trStart = CGPoint(x: w - cut, y: 0)
            trEnd = CGPoint(x: w, y: cut)
        } else {
            trStart = CGPoint(x: w, y: 0)
            trEnd = CGPoint(x: w, y: 0)
        }

        let brStart: CGPoint
        let brEnd: CGPoint
        if corners.contains(.bottomRight) {
            brStart = CGPoint(x: w, y: h - cut)
            brEnd = CGPoint(x: w - cut, y: h)
        } else {
            brStart = CGPoint(x: w, y: h)
            brEnd = CGPoint(x: w, y: h)
        }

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
        path.addLine(to: tlStart)

        path.closeSubpath()
        return path
    }

    var animatableData: CGFloat {
        get { cutSize }
        set { cutSize = newValue }
    }
}
