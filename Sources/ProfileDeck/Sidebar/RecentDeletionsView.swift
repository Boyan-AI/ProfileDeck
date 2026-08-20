import SwiftUI
import ProfileDeckCore

/// 独立管理最近删除记录，避免危险操作和工作区导航混在同一信息层级。
struct RecentDeletionsView: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject var model: AppModel
    @State private var pendingPermanentDeletion: DeletionRecord?
    @State private var confirmsClearAll = false

    var body: some View {
        VStack(spacing: 0) {
            header
            Divider()
            content
        }
        .frame(
            minWidth: 560,
            maxWidth: .infinity,
            minHeight: 440,
            maxHeight: .infinity,
            alignment: .top
        )
        .background(Color(nsColor: .windowBackgroundColor))
        .confirmationDialog(
            "永久删除工作区？",
            isPresented: Binding(
                get: { pendingPermanentDeletion != nil },
                set: { if !$0 { pendingPermanentDeletion = nil } }
            ),
            presenting: pendingPermanentDeletion
        ) { record in
            Button("永久删除", role: .destructive) {
                model.permanentlyDeleteDeletion(id: record.id)
                pendingPermanentDeletion = nil
            }
            Button("取消", role: .cancel) { pendingPermanentDeletion = nil }
        } message: { record in
            Text("将永久删除 \(record.workspaces.count) 个工作区的 Cookie 和全部网站数据，此操作无法恢复。")
        }
        .confirmationDialog("清空最近删除？", isPresented: $confirmsClearAll) {
            Button("全部永久删除", role: .destructive) {
                model.clearRecentDeletions()
            }
            Button("取消", role: .cancel) {}
        } message: {
            Text("将永久删除最近删除中所有工作区的 Cookie 和网站数据，此操作无法恢复。")
        }
    }

    /// 面板标题、记录数量、清空入口和关闭按钮。
    private var header: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 8) {
                    Text("最近删除")
                        .font(.title2.weight(.semibold))
                    Text("\(model.state.recentDeletions.count)")
                        .font(.system(size: 12, weight: .medium, design: .rounded))
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 8)
                        .frame(minHeight: 24)
                        .background(Color.primary.opacity(0.06), in: Capsule())
                }
                Text("恢复工作区，或永久销毁对应 Cookie 和网站数据。")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Button("清空", role: .destructive) {
                confirmsClearAll = true
            }
            .disabled(
                model.state.recentDeletions.isEmpty ||
                !model.pendingPermanentDeletionIDs.isEmpty
            )
            Button("完成") { dismiss() }
                .keyboardShortcut(.defaultAction)
        }
        .padding(20)
    }

    /// 最近删除记录列表或空状态。
    @ViewBuilder
    private var content: some View {
        if model.state.recentDeletions.isEmpty {
            ContentUnavailableView(
                "最近删除为空",
                systemImage: "trash",
                description: Text("删除的工作区会暂存在这里，永久删除前仍可恢复。")
            )
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            ScrollView {
                LazyVStack(spacing: 10) {
                    ForEach(model.state.recentDeletions) { record in
                        deletionCard(record)
                    }
                }
                .padding(16)
            }
        }
    }

    /// 单条最近删除卡片，分开展示记录信息和恢复/永久删除操作。
    private func deletionCard(_ record: DeletionRecord) -> some View {
        HStack(spacing: 14) {
            WorkspaceAvatarView(name: displayName(for: record), size: 42)
            VStack(alignment: .leading, spacing: 4) {
                Text(displayName(for: record))
                    .font(.system(size: 14, weight: .medium))
                    .lineLimit(1)
                Text("\(record.workspaces.count) 个工作区 · \(record.deletedAt.formatted(date: .abbreviated, time: .shortened))")
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Button {
                model.restoreDeletion(id: record.id)
            } label: {
                Label("恢复", systemImage: "arrow.uturn.backward")
            }
            .buttonStyle(.bordered)
            Button(role: .destructive) {
                pendingPermanentDeletion = record
            } label: {
                Label("永久删除", systemImage: "trash")
            }
            .buttonStyle(.bordered)
            .tint(.red)
        }
        .controlSize(.small)
        .padding(.horizontal, 14)
        .frame(minHeight: 70)
        .background(Color(nsColor: .controlBackgroundColor), in: RoundedRectangle(cornerRadius: 12))
        .overlay {
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color.primary.opacity(0.06), lineWidth: 1)
        }
        .disabled(model.isPermanentlyDeleting(record.id))
    }

    /// 优先显示原分组名，单工作区记录则显示工作区名称。
    private func displayName(for record: DeletionRecord) -> String {
        if record.workspaces.count == 1, let workspace = record.workspaces.first {
            return workspace.name
        }
        return record.originalGroup?.name ?? "已删除工作区"
    }
}
