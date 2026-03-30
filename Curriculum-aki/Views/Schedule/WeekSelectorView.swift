import SwiftUI

/// Week selector with single/even/odd week support.
struct WeekSelectorView: View {
    @Binding var selectedWeek: Int
    let totalWeeks: Int

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 4) {
                    ForEach(1...totalWeeks, id: \.self) { week in
                        weekButton(week)
                    }
                }
                .padding(.horizontal, 12)
            }
            .onChange(of: selectedWeek) { _, newValue in
                withAnimation {
                    proxy.scrollTo(newValue, anchor: .center)
                }
            }
        }
    }

    private func weekButton(_ week: Int) -> some View {
        Button {
            selectedWeek = week
        } label: {
            Text("\(week)")
                .font(.caption.weight(selectedWeek == week ? .bold : .regular))
                .foregroundStyle(weekLabelColor(for: week))
                .frame(width: 32, height: 28)
                .background(weekBackgroundColor(for: week))
                .clipShape(RoundedRectangle(cornerRadius: 6))
        }
        .id(week)
        .accessibilityLabel("第\(week)周")
        .accessibilityAddTraits(selectedWeek == week ? .isSelected : [])
    }

    private func weekLabelColor(for week: Int) -> Color {
        if selectedWeek == week { return .white }
        if ConflictDetector.weekTypeActive(.odd, forWeek: week) && week % 2 == 0 {
            return .secondary
        }
        return .primary
    }

    private func weekBackgroundColor(for week: Int) -> Color {
        selectedWeek == week ? Color.accentColor : Color(.systemGray6)
    }
}

#Preview("Week Selector") {
    @Previewable @State var week = 3
    WeekSelectorView(selectedWeek: $week, totalWeeks: 16)
        .padding(.vertical)
}
