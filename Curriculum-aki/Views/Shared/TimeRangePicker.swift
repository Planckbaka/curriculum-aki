import SwiftUI

/// A picker for selecting start and end time (hour + minute).
struct TimeRangePicker: View {
    @Binding var startHour: Int
    @Binding var startMinute: Int
    @Binding var endHour: Int
    @Binding var endMinute: Int

    private let hours = Array(AppConstants.earliestHour...AppConstants.latestHour)
    private let minutes = stride(from: 0, to: 60, by: 5).map { $0 }

    var body: some View {
        HStack(spacing: AppTheme.Spacing.sm) {
            startTimePicker
            Text("至")
                .font(AppTheme.Typography.caption())
                .foregroundStyle(AppTheme.Colors.textSecondary)
            endTimePicker
        }
    }

    private var startTimePicker: some View {
        HStack(spacing: AppTheme.Spacing.xs) {
            Picker("开始时", selection: $startHour) {
                ForEach(hours, id: \.self) { h in
                    Text("\(h)").tag(h)
                }
            }
            .pickerStyle(.menu)

            Text(":")
                .font(AppTheme.Typography.caption())

            Picker("开始分", selection: $startMinute) {
                ForEach(minutes, id: \.self) { m in
                    Text(String(format: "%02d", m)).tag(m)
                }
            }
            .pickerStyle(.menu)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("开始时间")
    }

    private var endTimePicker: some View {
        HStack(spacing: AppTheme.Spacing.xs) {
            Picker("结束时", selection: $endHour) {
                ForEach(hours, id: \.self) { h in
                    Text("\(h)").tag(h)
                }
            }
            .pickerStyle(.menu)

            Text(":")
                .font(AppTheme.Typography.caption())

            Picker("结束分", selection: $endMinute) {
                ForEach(minutes, id: \.self) { m in
                    Text(String(format: "%02d", m)).tag(m)
                }
            }
            .pickerStyle(.menu)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("结束时间")
    }
}

// MARK: - Preview

private struct TimeRangePickerPreviewWrapper: View {
    @State private var startHour = 8
    @State private var startMinute = 0
    @State private var endHour = 9
    @State private var endMinute = 35

    var body: some View {
        TimeRangePicker(
            startHour: $startHour,
            startMinute: $startMinute,
            endHour: $endHour,
            endMinute: $endMinute
        )
        .padding(AppTheme.Spacing.lg)
    }
}

#Preview("Time Range Picker") {
    TimeRangePickerPreviewWrapper()
}
