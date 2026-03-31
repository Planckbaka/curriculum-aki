import SwiftUI
import SwiftData

/// View for resolving conflicts detected during import.
/// User picks a strategy: skip, overwrite, or keep both.
struct ConflictResolveView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Bindable var importViewModel: ImportViewModel

    var body: some View {
        ScrollView {
            VStack(spacing: AppTheme.Spacing.lg) {
                conflictSummary
                strategyPicker
                conflictList
                actionButtons
            }
            .padding(AppTheme.Spacing.lg)
        }
        .background(AppTheme.Colors.background)
        .navigationTitle("解决冲突")
        .navigationBarTitleDisplayMode(.inline)
    }

    // MARK: - Subviews

    private var conflictSummary: some View {
        VStack(spacing: AppTheme.Spacing.sm) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 32))
                .foregroundStyle(AppTheme.Colors.warning)

            Text("发现 \(importViewModel.conflicts.count) 个时间冲突")
                .font(AppTheme.Typography.sectionTitle())
                .foregroundStyle(AppTheme.Colors.textPrimary)

            Text("导入的课程与现有课程在时间上存在重叠，请选择处理方式")
                .font(AppTheme.Typography.body())
                .foregroundStyle(AppTheme.Colors.textSecondary)
                .multilineTextAlignment(.center)
        }
        .padding(AppTheme.Spacing.md)
        .frame(maxWidth: .infinity)
        .background(AppTheme.Colors.surface)
        .clipShape(ChamferedCornerShape())
        .overlay(
            ChamferedCornerShape()
                .stroke(AppTheme.Colors.warning.opacity(0.3), lineWidth: 1)
        )
    }

    private var strategyPicker: some View {
        VStack(alignment: .leading, spacing: AppTheme.Spacing.sm) {
            Text("处理策略")
                .font(AppTheme.Typography.sectionTitle())
                .foregroundStyle(AppTheme.Colors.textPrimary)

            ForEach(ConflictStrategy.allCases, id: \.self) { strategy in
                strategyOption(strategy)
            }
        }
        .padding(AppTheme.Spacing.md)
        .background(AppTheme.Colors.surface)
        .clipShape(ChamferedCornerShape())
        .overlay(
            ChamferedCornerShape()
                .stroke(AppTheme.Colors.accent.opacity(0.2), lineWidth: 1)
        )
    }

    private func strategyOption(_ strategy: ConflictStrategy) -> some View {
        Button {
            importViewModel.conflictStrategy = strategy
        } label: {
            HStack(spacing: AppTheme.Spacing.sm) {
                Image(systemName: strategy == importViewModel.conflictStrategy
                    ? "checkmark.circle.fill"
                    : "circle")
                    .foregroundStyle(
                        strategy == importViewModel.conflictStrategy
                            ? AppTheme.Colors.accent
                            : AppTheme.Colors.textSecondary
                    )

                VStack(alignment: .leading, spacing: AppTheme.Spacing.xs) {
                    Text(strategy.displayName)
                        .font(AppTheme.Typography.cardTitle())
                        .foregroundStyle(AppTheme.Colors.textPrimary)
                    Text(strategyDescription(strategy))
                        .font(AppTheme.Typography.caption())
                        .foregroundStyle(AppTheme.Colors.textSecondary)
                }

                Spacer()
            }
            .padding(AppTheme.Spacing.sm)
            .background(
                strategy == importViewModel.conflictStrategy
                    ? AppTheme.Colors.accentOverlay
                    : Color.clear
            )
            .clipShape(RoundedRectangle(cornerRadius: AppTheme.CornerRadius.sharp))
        }
    }

    private func strategyDescription(_ strategy: ConflictStrategy) -> String {
        switch strategy {
        case .skip:
            return "跳过冲突的课表条目，仅导入无冲突部分"
        case .overwrite:
            return "用导入数据覆盖现有的冲突课表条目"
        case .keepBoth:
            return "保留所有数据，冲突条目将同时存在"
        }
    }

    private var conflictList: some View {
        VStack(alignment: .leading, spacing: AppTheme.Spacing.sm) {
            Text("冲突详情")
                .font(AppTheme.Typography.sectionTitle())
                .foregroundStyle(AppTheme.Colors.textPrimary)

            ForEach(importViewModel.conflicts) { conflict in
                HStack {
                    VStack(alignment: .leading, spacing: AppTheme.Spacing.xs) {
                        HStack {
                            Text(conflict.importedCourseName)
                                .font(AppTheme.Typography.body())
                                .foregroundStyle(AppTheme.Colors.tertiary)
                            Text("vs")
                                .font(AppTheme.Typography.caption())
                                .foregroundStyle(AppTheme.Colors.textSecondary)
                            Text(conflict.existingCourseName)
                                .font(AppTheme.Typography.body())
                                .foregroundStyle(AppTheme.Colors.error)
                        }
                        Text(conflict.timeDescription)
                            .font(AppTheme.Typography.caption())
                            .foregroundStyle(AppTheme.Colors.textSecondary)
                    }
                    Spacer()
                }
                .padding(AppTheme.Spacing.sm)
                .background(AppTheme.Colors.elevated)
                .clipShape(RoundedRectangle(cornerRadius: AppTheme.CornerRadius.sharp))
            }
        }
        .padding(AppTheme.Spacing.md)
        .background(AppTheme.Colors.surface)
        .clipShape(ChamferedCornerShape())
        .overlay(
            ChamferedCornerShape()
                .stroke(AppTheme.Colors.accent.opacity(0.2), lineWidth: 1)
        )
    }

    private var actionButtons: some View {
        VStack(spacing: AppTheme.Spacing.sm) {
            Button {
                importViewModel.commitImport(context: modelContext)
                dismiss()
            } label: {
                HStack {
                    Image(systemName: "checkmark.circle")
                    Text("确认导入")
                }
                .font(AppTheme.Typography.cardTitle())
                .foregroundStyle(AppTheme.Colors.background)
                .frame(maxWidth: .infinity)
                .padding(AppTheme.Spacing.md)
                .background(AppTheme.Gradients.amberAccent)
                .clipShape(ChamferedCornerShape())
            }

            Button {
                dismiss()
            } label: {
                Text("取消")
                    .font(AppTheme.Typography.body())
                    .foregroundStyle(AppTheme.Colors.textSecondary)
                    .frame(maxWidth: .infinity)
                    .padding(AppTheme.Spacing.sm)
            }
        }
    }
}

// MARK: - Preview

#Preview {
    NavigationStack {
        ConflictResolveView(importViewModel: {
            let vm = ImportViewModel()
            vm.conflicts = [
                ConflictInfo(
                    importedCourseName: "高等数学",
                    existingCourseName: "线性代数",
                    weekday: 1,
                    timeDescription: "周一 8:00-9:35",
                    courseIndex: 0,
                    scheduleItemIndex: 0
                ),
            ]
            return vm
        }())
    }
    .modelContainer(PreviewData.container)
}
