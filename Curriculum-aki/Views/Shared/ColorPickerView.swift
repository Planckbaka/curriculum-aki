import SwiftUI

/// A preset color picker grid for course color selection.
struct ColorPickerView: View {
    @Binding var selectedHex: String

    private let columns = [
        GridItem(.adaptive(minimum: 40, maximum: 50), spacing: 12),
    ]

    var body: some View {
        LazyVGrid(columns: columns, spacing: 12) {
            ForEach(Color.presetColors, id: \.hex) { preset in
                colorButton(for: preset)
            }
        }
    }

    private func colorButton(for preset: (name: String, hex: String)) -> some View {
        Button {
            selectedHex = preset.hex
        } label: {
            Circle()
                .fill(Color(hex: preset.hex))
                .frame(width: 40, height: 40)
                .overlay {
                    if selectedHex == preset.hex {
                        Image(systemName: "checkmark")
                            .font(.body.weight(.bold))
                            .foregroundStyle(.white)
                    }
                }
        }
        .accessibilityLabel(preset.name)
        .accessibilityAddTraits(.isButton)
    }
}

#Preview("Color Picker") {
    @Previewable @State var hex = "#4A90D9"
    ColorPickerView(selectedHex: $hex)
        .padding()
}
