import SwiftUI

/// A horizontal weekday picker (周一-周日).
struct WeekdayPicker: View {
    @Binding var selected: Int

    var body: some View {
        HStack(spacing: 6) {
            ForEach(Weekday.allCases) { weekday in
                weekdayButton(weekday)
            }
        }
    }

    private func weekdayButton(_ weekday: Weekday) -> some View {
        Button {
            selected = weekday.rawValue
        } label: {
            Text(weekday.displayName)
                .font(.subheadline.weight(selected == weekday.rawValue ? .semibold : .regular))
                .foregroundStyle(selected == weekday.rawValue ? .white : .primary)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
                .background(selected == weekday.rawValue ? Color.accentColor : Color(.systemGray5))
                .clipShape(RoundedRectangle(cornerRadius: 8))
        }
        .accessibilityLabel(weekday.displayName)
        .accessibilityAddTraits(.isButton)
    }
}

#Preview("Weekday Picker") {
    @Previewable @State var selected = 1
    WeekdayPicker(selected: $selected)
        .padding()
}
