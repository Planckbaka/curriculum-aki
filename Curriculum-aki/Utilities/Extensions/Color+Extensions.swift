import SwiftUI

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

    /// Preset course colors for the color picker.
    static let presetColors: [(name: String, hex: String)] = [
        ("蓝色", "#4A90D9"),
        ("红色", "#E74C3C"),
        ("绿色", "#2ECC71"),
        ("橙色", "#F39C12"),
        ("紫色", "#9B59B6"),
        ("青色", "#1ABC9C"),
        ("粉色", "#E91E63"),
        ("深蓝", "#34495E"),
        ("黄绿", "#8BC34A"),
        ("棕色", "#795548"),
    ]
}
