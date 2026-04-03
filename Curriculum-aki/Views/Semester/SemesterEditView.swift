import SwiftUI
import SwiftData

/// Semester add/edit form.
struct SemesterEditView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @State private var viewModel = SemesterViewModel()

    let semester: Semester?

    var body: some View {
        editForm
            .navigationTitle(semester == nil ? "创建学期" : "编辑学期")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { toolbarContent }
            .errorBanner($viewModel.errorMessage)
            .onAppear { setupForm() }
    }
}

// MARK: - Setup

extension SemesterEditView {
    private func setupForm() {
        if let semester {
            viewModel.populate(from: semester)
        } else {
            viewModel.resetForm()
        }
    }
}

// MARK: - Content

extension SemesterEditView {
    private var editForm: some View {
        Form {
            nameSection
            dateSection
            settingsSection
        }
        .scrollContentBackground(.hidden)
        .background(AppTheme.Colors.background)
    }

    private var nameSection: some View {
        Section {
            TextField("学期名称", text: $viewModel.name)
                .accessibilityLabel("学期名称")
        } header: {
            Text("名称")
                .font(AppTheme.Typography.caption())
        }
        .listRowBackground(AppTheme.Colors.surface)
    }

    private var dateSection: some View {
        Section {
            DatePicker("开始日期", selection: $viewModel.startDate, displayedComponents: .date)
                .accessibilityLabel("开始日期")
            DatePicker("结束日期", selection: $viewModel.endDate, displayedComponents: .date)
                .accessibilityLabel("结束日期")
        } header: {
            Text("日期范围")
                .font(AppTheme.Typography.caption())
        }
        .listRowBackground(AppTheme.Colors.surface)
    }

    private var settingsSection: some View {
        Section {
            Stepper("总周数: \(viewModel.totalWeeks)", value: $viewModel.totalWeeks, in: 1...30)
                .accessibilityLabel("总周数")
            Toggle("设为当前学期", isOn: $viewModel.isCurrent)
                .accessibilityLabel("设为当前学期")
        } header: {
            Text("学期设置")
                .font(AppTheme.Typography.caption())
        }
        .listRowBackground(AppTheme.Colors.surface)
    }
}

// MARK: - Toolbar

extension SemesterEditView {
    private var toolbarContent: some ToolbarContent {
        ToolbarItemGroup(placement: .primaryAction) {
            Button("取消") {
                HapticManager.shared.buttonTap()
                dismiss()
            }
            Button("保存") {
                saveSemester()
            }
            .disabled(!viewModel.isFormValid)
        }
    }
}

// MARK: - Save

extension SemesterEditView {
    private func saveSemester() {
        do {
            if let semester {
                try viewModel.updateSemester(semester, context: modelContext)
            } else {
                try viewModel.saveSemester(context: modelContext)
            }
            HapticManager.shared.success()
            dismiss()
        } catch {
            HapticManager.shared.error()
            viewModel.errorMessage = error.localizedDescription
        }
    }
}

#Preview("Add Semester") {
    NavigationStack {
        SemesterEditView(semester: nil)
            .modelContainer(PreviewData.container)
    }
}
