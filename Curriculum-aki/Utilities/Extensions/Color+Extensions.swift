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

    /// Preset course colors for the color picker (HSR theme, high-saturation for dark backgrounds).
    static let presetColors: [(name: String, hex: String)] = [
        ("开拓蓝", "#60A5FA"),
        ("烈焰红", "#F87171"),
        ("量子绿", "#34D399"),
        ("守护琥珀", "#FBBF24"),
        ("丰饶紫", "#A78BFA"),
        ("和谐青", "#22D3EE"),
        ("毁灭粉", "#F472B6"),
        ("虚无钢", "#64748B"),
        ("狩猎绿", "#A3E635"),
        ("智识橙", "#FB923C"),
    ]
}
