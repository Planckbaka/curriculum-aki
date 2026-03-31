import SwiftUI

/// A horizontal line indicating the current time in the schedule.
struct CurrentTimeIndicatorView: View {
    private let now = Date()
    private let hourHeight: CGFloat = 60

    private var yOffset: CGFloat {
        let hourFraction = Double(now.hour) + Double(now.minute) / 60.0
        return CGFloat(hourFraction - Double(AppConstants.earliestHour)) * hourHeight
    }

    var body: some View {
        if yOffset > 0 {
            HStack(spacing: 0) {
                Circle()
                    .fill(AppTheme.Colors.error)
                    .frame(width: 8, height: 8)

                Rectangle()
                    .fill(AppTheme.Colors.error)
                    .frame(height: 1.5)
            }
            .offset(y: yOffset)
        }
    }
}

#Preview("Current Time Indicator") {
    CurrentTimeIndicatorView()
        .padding()
}
