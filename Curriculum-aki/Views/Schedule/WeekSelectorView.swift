import SwiftUI

/// Week selector with single/even/odd week support.
struct WeekSelectorView: View {
    @Binding var selectedWeek: Int
    let totalWeeks: Int

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: AppTheme.Spacing.xs) {
                    ForEach(1...totalWeeks, id: \.self) { week in
                        weekButton(week)
                    }
                }
                .padding(.horizontal, AppTheme.Spacing.md)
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
            withAnimation(AppTheme.Animation.springSnappy) {
                selectedWeek = week
            }
            HapticManager.shared.selectionChanged()
        } label: {
            Text("\(week)")
                .font(AppTheme.Typography.badge())
                .foregroundStyle(weekLabelColor(for: week))
                .frame(width: 32, height: 28)
                .background(weekBackgroundColor(for: week))
                .clipShape(ChamferedCornerShape(cutSize: 4, corners: .all))
        }
        .id(week)
        .accessibilityLabel("第\(week)周")
        .accessibilityAddTraits(selectedWeek == week ? .isSelected : [])
    }

    private func weekLabelColor(for week: Int) -> Color {
        if selectedWeek == week { return AppTheme.Colors.textPrimary }
        if ConflictDetector.weekTypeActive(.odd, forWeek: week) && week % 2 == 0 {
            return AppTheme.Colors.textSecondary
        }
        return AppTheme.Colors.textPrimary
    }

    private func weekBackgroundColor(for week: Int) -> Color {
        selectedWeek == week ? AppTheme.Colors.accent : AppTheme.Colors.surface
    }
}

#Preview("Week Selector") {
    @Previewable @State var week = 3
    WeekSelectorView(selectedWeek: $week, totalWeeks: 16)
        .padding(.vertical)
}
