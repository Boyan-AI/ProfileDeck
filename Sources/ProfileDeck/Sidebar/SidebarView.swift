import CoreTransferable
import SwiftUI
import UniformTypeIdentifiers
import ProfileDeckCore

/// Dub 风格工作区侧栏，承载分组、拖放、删除和恢复入口。
struct SidebarView: View {
    @ObservedObject var model: AppModel
    let onManageCookies: () -> Void
    let onRevealDataDirectory: () -> Void
    @State private var pendingDeleteGroup: WorkspaceGroup?
    @State private var isAddingGroup = false
    @State private var isAddingWorkspace = false
    @State private var draftName = ""
    @State private var newWorkspaceGroupID: UUID?
    @State private var workspaceDropTarget: WorkspaceDropTarget?
    @State private var groupDropTarget: UUID?
    @State private var pendingPermanentDeletion: DeletionRecord?
    @State private var confirmsClearRecentDeletions = false

    private var orderedGroups: [WorkspaceGroup] {
        model.state.groups.sorted { $0.order < $1.order }
    }

    var body: some View {
        List(selection: $model.selectedWorkspaceID) {
            ForEach(Array(orderedGroups.enumerated()), id: \.element.id) { index, group in
                Section {
                    workspaceRows(in: group.id)
                } header: {
                    groupHeader(group, index: index)
                }
            }

            Section {
                workspaceRows(in: nil)
            } header: {
                ungroupedHeader
            }

            recentDeletions
        }
        .listStyle(.sidebar)
        .font(.system(size: 13))
        .navigationTitle("ProfileDeck")
        .navigationSplitViewColumnWidth(min: 220, ideal: 260, max: 340)
        .safeAreaInset(edge: .top) { sidebarToolbar }
        .safeAreaInset(edge: .bottom) { toolsFooter }
        .alert("新建分组", isPresented: $isAddingGroup) {
            TextField("分组名称", text: $draftName)
            Button("创建") {
                model.addGroup(named: draftName)
                draftName = ""
            }
            Button("取消", role: .cancel) { draftName = "" }
        }
        .alert("新建工作区", isPresented: $isAddingWorkspace) {
            TextField("工作区名称", text: $draftName)
            Button("创建") {
                model.addWorkspace(named: draftName, groupID: newWorkspaceGroupID)
                draftName = ""
            }
            Button("取消", role: .cancel) { draftName = "" }
        }
        .confirmationDialog(
            "删除非空分组",
            isPresented: Binding(
                get: { pendingDeleteGroup != nil },
                set: { if !$0 { pendingDeleteGroup = nil } }
            ),
            presenting: pendingDeleteGroup
        ) { group in
            Button("仅删除分组") {
                model.deleteGroupKeepingWorkspaces(id: group.id)
                pendingDeleteGroup = nil
            }
            Button("删除分组和工作区", role: .destructive) {
                model.deleteGroupAndWorkspaces(id: group.id)
                pendingDeleteGroup = nil
            }
            Button("取消", role: .cancel) { pendingDeleteGroup = nil }
        } message: { group in
            Text("“\(group.name)”包含 \(model.state.workspaces(in: group.id).count) 个工作区。网站数据会保留，之后可从最近删除恢复。")
        }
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
        .confirmationDialog("清空最近删除？", isPresented: $confirmsClearRecentDeletions) {
            Button("全部永久删除", role: .destructive) {
                model.clearRecentDeletions()
            }
            Button("取消", role: .cancel) {}
        } message: {
            Text("将永久删除最近删除中所有工作区的 Cookie 和网站数据，此操作无法恢复。")
        }
    }

    /// 侧栏顶部的新增入口。
    private var sidebarToolbar: some View {
        HStack {
            Text("工作区")
                .font(.system(size: 16, weight: .semibold))
            Spacer()
            Button {
                beginAddingWorkspace(to: nil)
            } label: {
                Image(systemName: "plus.square")
            }
            .buttonStyle(.plain)
            .help("新建未分组工作区")
            Button {
                draftName = ""
                isAddingGroup = true
            } label: {
                Image(systemName: "folder.badge.plus")
            }
            .buttonStyle(.plain)
            .help("新建分组")
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(.bar)
    }

    /// 将低频工具固定在侧栏底部，避免挤占工作区列表的纵向空间。
    private var toolsFooter: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("工具")
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(.secondary)
                .padding(.horizontal, 4)
            VStack(spacing: 8) {
                Button(action: onManageCookies) {
                    Label("Cookie 管理", systemImage: "shippingbox")
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .disabled(model.selectedWorkspaceID == nil)
                Button(action: onRevealDataDirectory) {
                    Label("显示数据目录", systemImage: "folder")
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .buttonStyle(.borderless)
            .font(.system(size: 13))
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 12)
        .background(.bar)
    }

    /// 普通分组标题，同时接收工作区跨组移动和分组重排。
    private func groupHeader(_ group: WorkspaceGroup, index: Int) -> some View {
        HStack {
            Label(group.name, systemImage: "folder")
            Spacer()
            Button {
                beginAddingWorkspace(to: group.id)
            } label: {
                Image(systemName: "plus")
            }
            .buttonStyle(.plain)
            Menu {
                Button("仅删除分组") { requestGroupDeletion(group) }
                Button("删除分组和工作区", role: .destructive) {
                    if model.state.workspaces(in: group.id).isEmpty {
                        model.deleteGroupKeepingWorkspaces(id: group.id)
                    } else {
                        pendingDeleteGroup = group
                    }
                }
            } label: {
                Image(systemName: "ellipsis")
            }
            .menuStyle(.borderlessButton)
            .fixedSize()
        }
        .padding(.vertical, 4)
        .padding(.horizontal, 5)
        .font(.system(size: 12, weight: .semibold))
        .background(groupDropTarget == group.id ? Color.blue.opacity(0.12) : .clear)
        .overlay {
            RoundedRectangle(cornerRadius: 7)
                .stroke(groupDropTarget == group.id ? Color.blue : .clear, lineWidth: 1)
        }
        .draggable(GroupDragItem(id: group.id))
        .dropDestination(for: GroupDragItem.self) { items, _ in
            guard let item = items.first else { return false }
            model.moveGroup(id: item.id, to: index)
            return true
        } isTargeted: { targeted in
            groupDropTarget = targeted ? group.id : nil
        }
        .dropDestination(for: WorkspaceDragItem.self) { items, _ in
            guard let item = items.first else { return false }
            model.moveWorkspace(id: item.id, toGroupID: group.id, at: model.state.workspaces(in: group.id).count)
            return true
        } isTargeted: { targeted in
            workspaceDropTarget = targeted ? .group(group.id) : nil
        }
    }

    /// 固定置底的系统“未分组”标题，只接收工作区，不参与分组拖动。
    private var ungroupedHeader: some View {
        HStack {
            Label("未分组", systemImage: "tray")
            Spacer()
            Button {
                beginAddingWorkspace(to: nil)
            } label: {
                Image(systemName: "plus")
            }
            .buttonStyle(.plain)
        }
        .padding(.vertical, 4)
        .padding(.horizontal, 5)
        .font(.system(size: 12, weight: .semibold))
        .background(workspaceDropTarget == .ungrouped ? Color.blue.opacity(0.12) : .clear)
        .overlay {
            RoundedRectangle(cornerRadius: 7)
                .stroke(workspaceDropTarget == .ungrouped ? Color.blue : .clear, lineWidth: 1)
        }
        .dropDestination(for: WorkspaceDragItem.self) { items, _ in
            guard let item = items.first else { return false }
            model.moveWorkspace(id: item.id, toGroupID: nil, at: model.state.workspaces(in: nil).count)
            return true
        } isTargeted: { targeted in
            workspaceDropTarget = targeted ? .ungrouped : nil
        }
    }

    /// 构造指定分组的工作区条目，并显示插入位置反馈。
    @ViewBuilder
    private func workspaceRows(in groupID: UUID?) -> some View {
        let workspaces = model.state.workspaces(in: groupID)
        ForEach(Array(workspaces.enumerated()), id: \.element.id) { index, workspace in
            WorkspaceRow(
                workspace: workspace,
                isDropTarget: workspaceDropTarget == .row(groupID, index),
                onDelete: { model.deleteWorkspace(id: workspace.id) }
            )
            .tag(workspace.id)
            .draggable(WorkspaceDragItem(id: workspace.id))
            .dropDestination(for: WorkspaceDragItem.self) { items, _ in
                guard let item = items.first else { return false }
                model.moveWorkspace(id: item.id, toGroupID: groupID, at: index)
                return true
            } isTargeted: { targeted in
                workspaceDropTarget = targeted ? .row(groupID, index) : nil
            }
        }
    }

    /// 最近删除列表，恢复时由领域层重建原分组和顺序。
    private var recentDeletions: some View {
        Section {
            if model.state.recentDeletions.isEmpty {
                Text("暂无最近删除")
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
            } else {
                ForEach(model.state.recentDeletions) { record in
                    VStack(alignment: .leading, spacing: 7) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(record.originalGroup?.name ?? record.workspaces.first?.name ?? "工作区")
                                .font(.system(size: 13, weight: .medium))
                                .lineLimit(1)
                            Text("\(record.workspaces.count) 个工作区")
                                .font(.system(size: 11))
                                .foregroundStyle(.secondary)
                        }
                        HStack(spacing: 6) {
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
                        .disabled(model.isPermanentlyDeleting(record.id))
                    }
                }
            }
        } header: {
            HStack {
                Label("最近删除", systemImage: "trash")
                Spacer()
                Button("清空", role: .destructive) {
                    confirmsClearRecentDeletions = true
                }
                .buttonStyle(.borderless)
                .font(.system(size: 11))
                .disabled(
                    model.state.recentDeletions.isEmpty ||
                    !model.pendingPermanentDeletionIDs.isEmpty
                )
            }
            .font(.system(size: 12, weight: .semibold))
        }
    }

    /// 开始创建工作区并记录目标分组。
    private func beginAddingWorkspace(to groupID: UUID?) {
        draftName = ""
        newWorkspaceGroupID = groupID
        isAddingWorkspace = true
    }

    /// 空分组直接删除，非空分组进入三选一确认流程。
    private func requestGroupDeletion(_ group: WorkspaceGroup) {
        if model.state.workspaces(in: group.id).isEmpty {
            model.deleteGroupKeepingWorkspaces(id: group.id)
        } else {
            pendingDeleteGroup = group
        }
    }
}

/// 单个工作区行，删除动作保留在行内菜单中。
private struct WorkspaceRow: View {
    let workspace: Workspace
    let isDropTarget: Bool
    let onDelete: () -> Void

    var body: some View {
        HStack {
            Label(workspace.name, systemImage: "person.crop.square")
                .font(.system(size: 13, weight: .medium))
                .lineLimit(1)
            Spacer()
            Menu {
                Button("删除工作区", role: .destructive, action: onDelete)
            } label: {
                Image(systemName: "ellipsis")
            }
            .menuStyle(.borderlessButton)
            .fixedSize()
        }
        .padding(.vertical, 3)
        .overlay(alignment: .top) {
            Rectangle()
                .fill(isDropTarget ? Color.blue : .clear)
                .frame(height: 2)
                .offset(y: -4)
        }
        .background(isDropTarget ? Color.blue.opacity(0.08) : .clear)
    }
}

/// 工作区拖动载荷，仅传输稳定 UUID。
private struct WorkspaceDragItem: Codable, Transferable {
    let id: UUID

    static var transferRepresentation: some TransferRepresentation {
        CodableRepresentation(contentType: .profileDeckWorkspace)
    }
}

/// 分组拖动载荷，仅传输稳定 UUID。
private struct GroupDragItem: Codable, Transferable {
    let id: UUID

    static var transferRepresentation: some TransferRepresentation {
        CodableRepresentation(contentType: .profileDeckGroup)
    }
}

private extension UTType {
    static let profileDeckWorkspace = UTType(exportedAs: "com.by.ProfileDeck.workspace")
    static let profileDeckGroup = UTType(exportedAs: "com.by.ProfileDeck.group")
}

/// 当前工作区拖动反馈位置。
private enum WorkspaceDropTarget: Equatable {
    case group(UUID)
    case ungrouped
    case row(UUID?, Int)
}
