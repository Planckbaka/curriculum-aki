import SwiftUI

/// A preset color picker grid for course color selection.
struct ColorPickerView: View {
    @Binding var selectedHex: String

    private let columns = [
        GridItem(.adaptive(minimum: 40, maximum: 50), spacing: AppTheme.Spacing.md),
    ]

    var body: some View {
        LazyVGrid(columns: columns, spacing: AppTheme.Spacing.md) {
            ForEach(Color.presetColors, id: \.hex) { preset in
                colorButton(for: preset)
            }
        }
    }

    private func colorButton(for preset: (name: String, hex: String)) -> some View {
        Button {
            withAnimation(AppTheme.Animation.springSnappy) {
                selectedHex = preset.hex
            }
            HapticManager.shared.selectionChanged()
        } label: {
            HexagonShape()
                .fill(Color(hex: preset.hex))
                .frame(width: 40, height: 40)
                .overlay {
                    if selectedHex == preset.hex {
                        Image(systemName: "checkmark")
                            .font(AppTheme.Typography.cardTitle())
                            .foregroundStyle(AppTheme.Colors.textPrimary)
                    }
                }
        }
        .accessibilityLabel(preset.name)
        .accessibilityAddTraits(.isButton)
    }
}

#Preview("Color Picker") {
    @Previewable @State var hex = "#60A5FA"
    ColorPickerView(selectedHex: $hex)
        .padding(AppTheme.Spacing.lg)
        .background(AppTheme.Colors.surface)
}
