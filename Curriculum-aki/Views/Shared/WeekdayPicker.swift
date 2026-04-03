import SwiftUI

/// A horizontal weekday picker (周一-周日).
struct WeekdayPicker: View {
    @Binding var selected: Int

    var body: some View {
        HStack(spacing: AppTheme.Spacing.sm) {
            ForEach(Weekday.allCases) { weekday in
                weekdayButton(weekday)
            }
        }
    }

    private func weekdayButton(_ weekday: Weekday) -> some View {
        let isSelected = selected == weekday.rawValue
        return Button {
            withAnimation(AppTheme.Animation.springSnappy) {
                selected = weekday.rawValue
            }
            HapticManager.shared.selectionChanged()
        } label: {
            Text(weekday.displayName)
                .font(AppTheme.Typography.caption())
                .foregroundStyle(isSelected ? AppTheme.Colors.textPrimary : AppTheme.Colors.textSecondary)
                .frame(maxWidth: .infinity)
                .padding(.vertical, AppTheme.Spacing.sm)
                .background(isSelected ? AppTheme.Colors.accent : AppTheme.Colors.surface)
                .clipShape(ChamferedCornerShape(cutSize: 4, corners: .all))
        }
        .accessibilityLabel(weekday.displayName)
        .accessibilityAddTraits(.isButton)
    }
}

#Preview("Weekday Picker") {
    @Previewable @State var selected = 1
    WeekdayPicker(selected: $selected)
        .padding(AppTheme.Spacing.lg)
        .background(AppTheme.Colors.background)
}
