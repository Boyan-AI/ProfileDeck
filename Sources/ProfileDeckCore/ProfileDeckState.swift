import Foundation

/// 管理分组、工作区及最近删除记录的领域状态。
public struct ProfileDeckState: Codable, Equatable, Sendable {
    public var groups: [WorkspaceGroup]
    public var workspaces: [Workspace]
    public var recentDeletions: [DeletionRecord]

    public init(
        groups: [WorkspaceGroup] = [],
        workspaces: [Workspace] = [],
        recentDeletions: [DeletionRecord] = []
    ) {
        self.groups = groups
        self.workspaces = workspaces
        self.recentDeletions = recentDeletions
        normalizeOrders()
    }

    /// 返回指定分组中按显示顺序排列的工作区，nil 表示固定置底的“未分组”。
    public func workspaces(in groupID: UUID?) -> [Workspace] {
        workspaces
            .filter { $0.groupID == groupID }
            .sorted { lhs, rhs in
                lhs.order == rhs.order ? lhs.id.uuidString < rhs.id.uuidString : lhs.order < rhs.order
            }
    }

    /// 在组内重排或跨组移动工作区，并保持网站数据标识和标签页不变。
    public mutating func moveWorkspace(id: UUID, toGroupID: UUID?, at destinationIndex: Int) {
        guard let source = workspaces.first(where: { $0.id == id }) else { return }
        guard toGroupID == nil || groups.contains(where: { $0.id == toGroupID }) else { return }

        let sourceGroupID = source.groupID
        var destination = workspaces(in: toGroupID).filter { $0.id != id }
        let insertionIndex = min(max(destinationIndex, 0), destination.count)

        if let workspaceIndex = workspaces.firstIndex(where: { $0.id == id }) {
            workspaces[workspaceIndex].groupID = toGroupID
        }
        destination.insert(source, at: insertionIndex)

        for (order, workspace) in destination.enumerated() {
            if let index = workspaces.firstIndex(where: { $0.id == workspace.id }) {
                workspaces[index].groupID = toGroupID
                workspaces[index].order = order
            }
        }
        normalizeWorkspaceOrders(in: sourceGroupID)
        if sourceGroupID != toGroupID {
            normalizeWorkspaceOrders(in: toGroupID)
        }
    }

    /// 调整普通分组顺序；“未分组”不在数组中，因此始终固定置底。
    public mutating func moveGroup(id: UUID, to destinationIndex: Int) {
        var orderedGroups = groups.sorted { $0.order < $1.order }
        guard let sourceIndex = orderedGroups.firstIndex(where: { $0.id == id }) else { return }
        let group = orderedGroups.remove(at: sourceIndex)
        orderedGroups.insert(group, at: min(max(destinationIndex, 0), orderedGroups.count))
        groups = orderedGroups.enumerated().map { order, group in
            var reordered = group
            reordered.order = order
            return reordered
        }
    }

    /// 仅删除分组，将其工作区按原相对顺序追加到“未分组”。
    public mutating func deleteGroupKeepingWorkspaces(id: UUID) {
        guard groups.contains(where: { $0.id == id }) else { return }
        let ungroupedStart = workspaces(in: nil).count
        let moved = workspaces(in: id)
        for (offset, workspace) in moved.enumerated() {
            if let index = workspaces.firstIndex(where: { $0.id == workspace.id }) {
                workspaces[index].groupID = nil
                workspaces[index].order = ungroupedStart + offset
            }
        }
        groups.removeAll { $0.id == id }
        normalizeOrders()
    }

    /// 删除分组及其全部工作区，并生成可恢复记录；网站数据标识不会被销毁。
    @discardableResult
    public mutating func deleteGroupAndWorkspaces(id: UUID, at date: Date = Date()) -> UUID? {
        guard let group = groups.first(where: { $0.id == id }) else { return nil }
        let deletedWorkspaces = workspaces(in: id)
        let record = DeletionRecord(deletedAt: date, originalGroup: group, workspaces: deletedWorkspaces)
        groups.removeAll { $0.id == id }
        workspaces.removeAll { $0.groupID == id }
        recentDeletions.insert(record, at: 0)
        normalizeOrders()
        return record.id
    }

    /// 删除单个工作区并保留其原分组、顺序、标签页和网站数据标识。
    @discardableResult
    public mutating func deleteWorkspace(id: UUID, at date: Date = Date()) -> UUID? {
        guard let workspace = workspaces.first(where: { $0.id == id }) else { return nil }
        let originalGroup = workspace.groupID.flatMap { groupID in
            groups.first(where: { $0.id == groupID })
        }
        let record = DeletionRecord(deletedAt: date, originalGroup: originalGroup, workspaces: [workspace])
        workspaces.removeAll { $0.id == id }
        recentDeletions.insert(record, at: 0)
        normalizeOrders()
        return record.id
    }

    /// 恢复一次删除记录，并尽量回到原分组位置和原工作区顺序。
    public mutating func restoreDeletion(id: UUID) {
        guard let recordIndex = recentDeletions.firstIndex(where: { $0.id == id }) else { return }
        let record = recentDeletions.remove(at: recordIndex)

        if let originalGroup = record.originalGroup,
           !groups.contains(where: { $0.id == originalGroup.id }) {
            var orderedGroups = groups.sorted { $0.order < $1.order }
            orderedGroups.insert(originalGroup, at: min(max(originalGroup.order, 0), orderedGroups.count))
            groups = orderedGroups.enumerated().map { order, group in
                var restored = group
                restored.order = order
                return restored
            }
        }

        let affectedGroupIDs = Set(record.workspaces.map(\.groupID))
        for groupID in affectedGroupIDs {
            var ordered = workspaces(in: groupID)
            let restoring = record.workspaces
                .filter { $0.groupID == groupID }
                .sorted { $0.order < $1.order }
            for workspace in restoring where !ordered.contains(where: { $0.id == workspace.id }) {
                ordered.insert(workspace, at: min(max(workspace.order, 0), ordered.count))
            }
            for (order, workspace) in ordered.enumerated() {
                var restored = workspace
                restored.order = order
                if let existingIndex = workspaces.firstIndex(where: { $0.id == restored.id }) {
                    workspaces[existingIndex] = restored
                } else {
                    workspaces.append(restored)
                }
            }
        }
        normalizeOrders()
    }

    /// 永久移除指定最近删除记录，并返回需要销毁的稳定 Data Store UUID。
    @discardableResult
    public mutating func permanentlyDeleteDeletions(ids: Set<UUID>) -> [UUID] {
        let dataStoreIdentifiers = recentDeletions
            .filter { ids.contains($0.id) }
            .flatMap(\.workspaces)
            .map(\.dataStoreIdentifier)
        recentDeletions.removeAll { ids.contains($0.id) }
        return Array(Set(dataStoreIdentifiers)).sorted { $0.uuidString < $1.uuidString }
    }

    /// 清空全部最近删除记录，并返回需要销毁的稳定 Data Store UUID。
    @discardableResult
    public mutating func clearRecentDeletions() -> [UUID] {
        let ids = Set(recentDeletions.map(\.id))
        return permanentlyDeleteDeletions(ids: ids)
    }

    /// 规范所有显示顺序，消除持久化文件中的重复或空洞序号。
    public mutating func normalizeOrders() {
        normalizeGroupOrders()
        let groupIDs: [UUID?] = groups.map(\.id) + [nil]
        for groupID in groupIDs {
            normalizeWorkspaceOrders(in: groupID)
        }
    }

    /// 重新编号普通分组。
    private mutating func normalizeGroupOrders() {
        let ordered = groups.sorted { lhs, rhs in
            lhs.order == rhs.order ? lhs.id.uuidString < rhs.id.uuidString : lhs.order < rhs.order
        }
        for (order, group) in ordered.enumerated() {
            if let index = groups.firstIndex(where: { $0.id == group.id }) {
                groups[index].order = order
            }
        }
    }

    /// 重新编号指定分组内的工作区。
    private mutating func normalizeWorkspaceOrders(in groupID: UUID?) {
        let ordered = workspaces(in: groupID)
        for (order, workspace) in ordered.enumerated() {
            if let index = workspaces.firstIndex(where: { $0.id == workspace.id }) {
                workspaces[index].order = order
            }
        }
    }
}
