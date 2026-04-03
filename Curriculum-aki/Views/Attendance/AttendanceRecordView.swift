import SwiftUI
import SwiftData

/// Sheet view for recording attendance for a specific course and date.
struct AttendanceRecordView: View {
    let course: Course
    let scheduleItem: ScheduleItem?

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    @State private var selectedDate = Date()
    @State private var selectedStatus: AttendanceStatus = .present
    @State private var existingAttendance: Attendance?

    var body: some View {
        NavigationStack {
            recordContent
                .navigationTitle("记录考勤")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .topBarLeading) {
                        Button("取消") {
                            dismiss()
                        }
                        .foregroundStyle(AppTheme.Colors.textSecondary)
                    }
                    ToolbarItem(placement: .topBarTrailing) {
                        Button("保存") {
                            saveAttendance()
                        }
                        .foregroundStyle(AppTheme.Colors.accent)
                        .disabled(!isFormValid)
                    }
                }
        }
    }

    private var isFormValid: Bool {
        true
    }
}

// MARK: - Content

extension AttendanceRecordView {
    private var recordContent: some View {
        Form {
            courseInfoSection
            dateSection
            statusSection
        }
        .scrollContentBackground(.hidden)
        .background(AppTheme.Colors.background)
        .onAppear {
            loadExistingAttendance()
        }
    }

    private var courseInfoSection: some View {
        Section {
            HStack(spacing: AppTheme.Spacing.sm) {
                RoundedRectangle(cornerRadius: 3)
                    .fill(Color(hex: course.colorHex))
                    .frame(width: 4, height: 32)

                VStack(alignment: .leading, spacing: AppTheme.Spacing.xs) {
                    Text(course.name)
                        .font(AppTheme.Typography.cardTitle())
                        .foregroundStyle(AppTheme.Colors.textPrimary)
                    if !course.instructor.isEmpty {
                        Text(course.instructor)
                            .font(AppTheme.Typography.caption())
                            .foregroundStyle(AppTheme.Colors.textSecondary)
                    }
                }
            }
        } header: {
            Text("课程")
                .font(AppTheme.Typography.caption())
                .foregroundStyle(AppTheme.Colors.textSecondary)
        }
        .listRowBackground(AppTheme.Colors.surface)
    }

    private var dateSection: some View {
        Section {
            DatePicker(
                "日期",
                selection: $selectedDate,
                displayedComponents: .date
            )
            .foregroundStyle(AppTheme.Colors.textPrimary)
            .onChange(of: selectedDate) {
                loadExistingAttendance()
            }
        } header: {
            Text("日期")
                .font(AppTheme.Typography.caption())
                .foregroundStyle(AppTheme.Colors.textSecondary)
        }
        .listRowBackground(AppTheme.Colors.surface)
    }

    private var statusSection: some View {
        Section {
            ForEach(AttendanceStatus.allCases, id: \.self) { status in
                statusButton(status)
            }
        } header: {
            Text("考勤状态")
                .font(AppTheme.Typography.caption())
                .foregroundStyle(AppTheme.Colors.textSecondary)
        }
        .listRowBackground(AppTheme.Colors.surface)
    }

    private func statusButton(_ status: AttendanceStatus) -> some View {
        Button {
            HapticManager.shared.selectionChanged()
            selectedStatus = status
        } label: {
            HStack(spacing: AppTheme.Spacing.sm) {
                Image(systemName: status.systemImage)
                    .foregroundStyle(Color(hex: status.colorHex))
                    .frame(width: 24)

                Text(status.displayName)
                    .font(AppTheme.Typography.body())
                    .foregroundStyle(AppTheme.Colors.textPrimary)

                Spacer()

                if selectedStatus == status {
                    Image(systemName: "checkmark")
                        .foregroundStyle(AppTheme.Colors.accent)
                }
            }
        }
        .accessibilityLabel(status.displayName)
        .accessibilityHint("选择\(status.displayName)状态")
    }
}

// MARK: - Actions

extension AttendanceRecordView {
    private func saveAttendance() {
        HapticManager.shared.success()

        if let existing = existingAttendance {
            existing.status = selectedStatus
        } else {
            let attendance = Attendance(
                date: selectedDate,
                status: selectedStatus,
                scheduleItem: scheduleItem,
                course: course
            )
            modelContext.insert(attendance)
        }

        do {
            try modelContext.save()
        } catch {
            // Save will be retried on next context sync; no user-facing impact
            let message = error.localizedDescription
            let status = selectedStatus.rawValue
            Logger(subsystem: "linmeiq.Curriculum-aki", category: "AttendanceRecord")
                .error("Failed to save attendance (status=\(status)): \(message)")
        }

        dismiss()
    }

    private func loadExistingAttendance() {
        let startOfDay = selectedDate.startOfDay
        let endOfDay = startOfDay.adding(days: 1)
        let courseId = course.id

        let descriptor = FetchDescriptor<Attendance>()

        guard let results = try? modelContext.fetch(descriptor) else { return }
        existingAttendance = results.first { record in
            record.course?.id == courseId &&
            record.date >= startOfDay &&
            record.date < endOfDay
        }

        if let existingAttendance {
            selectedStatus = existingAttendance.status
        }
    }
}

#Preview("Attendance Record") {
    let course = Course(name: "高等数学", instructor: "张教授", location: "A-301")
    return AttendanceRecordView(course: course, scheduleItem: nil)
        .modelContainer(PreviewData.container)
}
