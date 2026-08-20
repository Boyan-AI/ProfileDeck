import CoreTransferable
import SwiftUI
import UniformTypeIdentifiers
import ProfileDeckCore

/// 侧栏统一使用的浅灰背景，避免系统语义色在不同窗口状态下产生过深灰色。
private let sidebarBackground = Color(red: 0.955, green: 0.965, blue: 0.97)

/// 工作区侧栏，使用可折叠分组、身份卡片和固定底部导航组织主要功能。
struct SidebarView: View {
    @ObservedObject var model: AppModel
    let onManageCookies: () -> Void
    let onRevealDataDirectory: () -> Void

    @State private var expandedGroupIDs: Set<UUID> = []
    @State private var isUngroupedExpanded = true
    @State private var pendingDeleteGroup: WorkspaceGroup?
    @State private var isAddingGroup = false
    @State private var isAddingWorkspace = false
    @State private var draftName = ""
    @State private var newWorkspaceGroupID: UUID?
    @State private var workspaceDropTarget: WorkspaceDropTarget?
    @State private var groupDropTarget: UUID?
    @State private var showsRecentDeletions = false

    private var orderedGroups: [WorkspaceGroup] {
        model.state.groups.sorted { $0.order < $1.order }
    }

    var body: some View {
        VStack(spacing: 0) {
            sidebarToolbar
            Divider()
            workspaceTree
            Divider()
            toolsFooter
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(sidebarBackground)
        .navigationTitle("ProfileDeck")
        .navigationSplitViewColumnWidth(min: 250, ideal: 286, max: 360)
        .onAppear {
            expandedGroupIDs.formUnion(model.state.groups.map(\.id))
        }
        .onChange(of: model.state.groups.map(\.id)) { oldIDs, newIDs in
            expandedGroupIDs.formUnion(Set(newIDs).subtracting(oldIDs))
            expandedGroupIDs.formIntersection(newIDs)
        }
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
        .sheet(isPresented: $showsRecentDeletions) {
            RecentDeletionsView(model: model)
        }
    }

    /// 侧栏顶部标题和全局新增入口。
    private var sidebarToolbar: some View {
        HStack(spacing: 12) {
            Text("工作区")
                .font(.system(size: 17, weight: .semibold))
            Spacer()
            Button {
                beginAddingWorkspace(to: nil)
            } label: {
                Image(systemName: "plus.square")
                    .font(.system(size: 15, weight: .medium))
            }
            .buttonStyle(.plain)
            .help("新建未分组工作区")
            Button {
                draftName = ""
                isAddingGroup = true
            } label: {
                Image(systemName: "folder.badge.plus")
                    .font(.system(size: 15, weight: .medium))
            }
            .buttonStyle(.plain)
            .help("新建分组")
        }
        .padding(.horizontal, 16)
        .frame(height: 54)
        .background(sidebarBackground)
    }

    /// 可独立滚动的分组和工作区树。
    private var workspaceTree: some View {
        ScrollView {
            LazyVStack(spacing: 18) {
                ForEach(Array(orderedGroups.enumerated()), id: \.element.id) { index, group in
                    groupSection(group, index: index)
                }
                ungroupedSection
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 14)
        }
        .scrollIndicators(.hidden)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    /// 普通分组区块，折叠时只保留标题和数量徽标。
    @ViewBuilder
    private func groupSection(_ group: WorkspaceGroup, index: Int) -> some View {
        let workspaces = model.state.workspaces(in: group.id)
        VStack(spacing: 8) {
            groupHeader(group, count: workspaces.count, index: index)
            if expandedGroupIDs.contains(group.id) {
                workspaceRows(workspaces, in: group.id)
            }
        }
    }

    /// 固定置底于工作区树尾部的“未分组”区块。
    private var ungroupedSection: some View {
        let workspaces = model.state.workspaces(in: nil)
        return VStack(spacing: 8) {
            ungroupedHeader(count: workspaces.count)
            if isUngroupedExpanded {
                workspaceRows(workspaces, in: nil)
            }
        }
    }

    /// 普通分组标题，同时承载折叠、新建、删除、分组排序和跨组投放。
    private func groupHeader(_ group: WorkspaceGroup, count: Int, index: Int) -> some View {
        HStack(spacing: 8) {
            Button {
                toggleGroup(group.id)
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: expandedGroupIDs.contains(group.id) ? "chevron.down" : "chevron.right")
                        .font(.system(size: 11, weight: .semibold))
                        .frame(width: 12)
                    Text(group.name)
                        .lineLimit(1)
                    countBadge(count)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            Spacer(minLength: 4)
            Button {
                beginAddingWorkspace(to: group.id)
            } label: {
                Image(systemName: "plus")
            }
            .buttonStyle(.plain)
            .help("在“\(group.name)”中新建工作区")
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
        .font(.system(size: 13, weight: .semibold))
        .foregroundStyle(.secondary)
        .padding(.horizontal, 8)
        .frame(height: 32)
        .background(groupDropTarget == group.id ? Color.accentColor.opacity(0.1) : .clear)
        .clipShape(RoundedRectangle(cornerRadius: 8))
        .overlay {
            RoundedRectangle(cornerRadius: 8)
                .stroke(groupDropTarget == group.id ? Color.accentColor : .clear, lineWidth: 1)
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
            model.moveWorkspace(id: item.id, toGroupID: group.id, at: count)
            expandedGroupIDs.insert(group.id)
            return true
        } isTargeted: { targeted in
            workspaceDropTarget = targeted ? .group(group.id) : nil
        }
    }

    /// 未分组标题支持折叠、新建和工作区投放，但不参与分组排序或删除。
    private func ungroupedHeader(count: Int) -> some View {
        HStack(spacing: 8) {
            Button {
                isUngroupedExpanded.toggle()
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: isUngroupedExpanded ? "chevron.down" : "chevron.right")
                        .font(.system(size: 11, weight: .semibold))
                        .frame(width: 12)
                    Text("未分组")
                    countBadge(count)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            Spacer()
            Button {
                beginAddingWorkspace(to: nil)
            } label: {
                Image(systemName: "plus")
            }
            .buttonStyle(.plain)
            .help("新建未分组工作区")
        }
        .font(.system(size: 13, weight: .semibold))
        .foregroundStyle(.secondary)
        .padding(.horizontal, 8)
        .frame(height: 32)
        .background(workspaceDropTarget == .ungrouped ? Color.accentColor.opacity(0.1) : .clear)
        .clipShape(RoundedRectangle(cornerRadius: 8))
        .overlay {
            RoundedRectangle(cornerRadius: 8)
                .stroke(workspaceDropTarget == .ungrouped ? Color.accentColor : .clear, lineWidth: 1)
        }
        .dropDestination(for: WorkspaceDragItem.self) { items, _ in
            guard let item = items.first else { return false }
            model.moveWorkspace(id: item.id, toGroupID: nil, at: count)
            isUngroupedExpanded = true
            return true
        } isTargeted: { targeted in
            workspaceDropTarget = targeted ? .ungrouped : nil
        }
    }

    /// 构造指定分组的双行工作区卡片。
    @ViewBuilder
    private func workspaceRows(_ workspaces: [Workspace], in groupID: UUID?) -> some View {
        ForEach(Array(workspaces.enumerated()), id: \.element.id) { index, workspace in
            WorkspaceCard(
                workspace: workspace,
                isSelected: model.selectedWorkspaceID == workspace.id,
                isDropTarget: workspaceDropTarget == .row(groupID, index),
                onSelect: { model.selectedWorkspaceID = workspace.id },
                onDelete: { model.deleteWorkspace(id: workspace.id) }
            )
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

    /// 侧栏底部固定导航，不随工作区树滚动。
    private var toolsFooter: some View {
        VStack(spacing: 2) {
            SidebarFooterButton(
                title: "Cookie 管理",
                systemImage: "key",
                action: onManageCookies
            )
            .disabled(model.selectedWorkspaceID == nil)
            SidebarFooterButton(
                title: "最近删除",
                systemImage: "trash",
                badge: model.state.recentDeletions.count,
                action: { showsRecentDeletions = true }
            )
            SidebarFooterButton(
                title: "显示数据目录",
                systemImage: "folder",
                action: onRevealDataDirectory
            )
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(sidebarBackground)
    }

    /// 创建紧凑数量徽标。
    private func countBadge(_ count: Int) -> some View {
        Text("\(count)")
            .font(.system(size: 11, weight: .medium, design: .rounded))
            .foregroundStyle(.secondary)
            .padding(.horizontal, 7)
            .frame(minHeight: 23)
            .background(Color.primary.opacity(0.055), in: Capsule())
    }

    /// 展开或折叠指定分组。
    private func toggleGroup(_ id: UUID) {
        if expandedGroupIDs.contains(id) {
            expandedGroupIDs.remove(id)
        } else {
            expandedGroupIDs.insert(id)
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

/// 双行工作区卡片，展示身份头像、网络状态、标签页数量和明确选中态。
private struct WorkspaceCard: View {
    let workspace: Workspace
    let isSelected: Bool
    let isDropTarget: Bool
    let onSelect: () -> Void
    let onDelete: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            WorkspaceAvatarView(name: workspace.name)
            VStack(alignment: .leading, spacing: 4) {
                Text(workspace.name)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                Text("系统网络 · \(workspace.tabs.count) 个标签页")
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            Spacer(minLength: 4)
        }
        .padding(.horizontal, 12)
        .frame(height: 72)
        .contentShape(RoundedRectangle(cornerRadius: 12))
        .background {
            RoundedRectangle(cornerRadius: 12)
                .fill(isSelected ? Color.accentColor.opacity(0.13) : Color.clear)
        }
        .overlay(alignment: .leading) {
            Capsule()
                .fill(isSelected ? Color.accentColor : Color.clear)
                .frame(width: 4, height: 44)
                .offset(x: -1)
        }
        .overlay(alignment: .top) {
            Rectangle()
                .fill(isDropTarget ? Color.accentColor : Color.clear)
                .frame(height: 2)
                .offset(y: -4)
        }
        .onTapGesture(perform: onSelect)
        .contextMenu {
            Button("删除工作区", role: .destructive, action: onDelete)
        }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
    }
}

/// 底部导航行，使用一致的图标尺寸、行高和可选数量徽标。
private struct SidebarFooterButton: View {
    let title: String
    let systemImage: String
    var badge = 0
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 13) {
                Image(systemName: systemImage)
                    .font(.system(size: 17))
                    .foregroundStyle(.secondary)
                    .frame(width: 22)
                Text(title)
                    .font(.system(size: 14))
                    .foregroundStyle(.primary)
                Spacer()
                if badge > 0 {
                    Text("\(badge)")
                        .font(.system(size: 11, weight: .medium, design: .rounded))
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 7)
                        .frame(minHeight: 22)
                        .background(Color.primary.opacity(0.06), in: Capsule())
                }
            }
            .padding(.horizontal, 9)
            .frame(height: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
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
