import Combine
import Foundation
import WebKit
import ProfileDeckCore

/// 连接持久化领域状态和 WebKit 浏览会话的应用级模型。
@MainActor
final class AppModel: ObservableObject {
    @Published private(set) var state: ProfileDeckState
    @Published var selectedWorkspaceID: UUID?
    @Published private(set) var persistenceErrorMessage: String?
    @Published private(set) var pendingPermanentDeletionIDs: Set<UUID> = []

    private let store: ProfileDeckStore
    private var sessions: [UUID: BrowserSession] = [:]

    init(store: ProfileDeckStore = ProfileDeckStore()) {
        self.store = store
        var loadedState = store.load()
        if loadedState.workspaces.isEmpty {
            let workspace = Workspace(name: "默认工作区", order: 0)
            loadedState.workspaces = [workspace]
        }
        state = loadedState
        selectedWorkspaceID = loadedState.workspaces.first?.id
    }

    /// 返回工作区对应的长生命周期浏览会话，相同工作区始终复用同一实例。
    func session(for workspaceID: UUID) -> BrowserSession? {
        if let existing = sessions[workspaceID] {
            return existing
        }
        guard let workspace = state.workspaces.first(where: { $0.id == workspaceID }) else { return nil }
        let session = BrowserSession(workspace: workspace) { [weak self] snapshot in
            self?.updateWorkspace(snapshot)
        }
        sessions[workspaceID] = session
        return session
    }

    /// 新建普通分组并放在现有普通分组末尾。
    func addGroup(named name: String) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        var updated = state
        updated.groups.append(WorkspaceGroup(name: trimmed, order: updated.groups.count))
        updated.normalizeOrders()
        commit(updated)
    }

    /// 在目标分组末尾新建工作区，并自动选中。
    func addWorkspace(named name: String, groupID: UUID?) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        var updated = state
        let workspace = Workspace(
            name: trimmed,
            groupID: groupID,
            order: updated.workspaces(in: groupID).count
        )
        updated.workspaces.append(workspace)
        updated.normalizeOrders()
        commit(updated)
        selectedWorkspaceID = workspace.id
    }

    /// 执行工作区组内排序或跨组移动。
    func moveWorkspace(id: UUID, toGroupID: UUID?, at index: Int) {
        var updated = state
        updated.moveWorkspace(id: id, toGroupID: toGroupID, at: index)
        commit(updated)
    }

    /// 调整普通分组顺序。
    func moveGroup(id: UUID, to index: Int) {
        var updated = state
        updated.moveGroup(id: id, to: index)
        commit(updated)
    }

    /// 仅删除分组，将其工作区移到未分组。
    func deleteGroupKeepingWorkspaces(id: UUID) {
        var updated = state
        updated.deleteGroupKeepingWorkspaces(id: id)
        commit(updated)
    }

    /// 删除分组和其中的工作区，并关闭对应内存浏览会话。
    func deleteGroupAndWorkspaces(id: UUID) {
        let deletedIDs = Set(state.workspaces(in: id).map(\.id))
        var updated = state
        updated.deleteGroupAndWorkspaces(id: id)
        sessions = sessions.filter { !deletedIDs.contains($0.key) }
        if let selectedWorkspaceID, deletedIDs.contains(selectedWorkspaceID) {
            self.selectedWorkspaceID = updated.workspaces.first?.id
        }
        commit(updated)
    }

    /// 删除单个工作区并关闭对应内存浏览会话。
    func deleteWorkspace(id: UUID) {
        var updated = state
        updated.deleteWorkspace(id: id)
        sessions[id] = nil
        if selectedWorkspaceID == id {
            selectedWorkspaceID = updated.workspaces.first?.id
        }
        commit(updated)
    }

    /// 从最近删除恢复分组或工作区，并选中首个恢复项。
    func restoreDeletion(id: UUID) {
        let restoredWorkspaceID = state.recentDeletions
            .first(where: { $0.id == id })?
            .workspaces.first?.id
        var updated = state
        updated.restoreDeletion(id: id)
        commit(updated)
        if let restoredWorkspaceID {
            selectedWorkspaceID = restoredWorkspaceID
        }
    }

    /// 判断最近删除记录是否正在销毁网站数据，供界面禁用重复操作。
    func isPermanentlyDeleting(_ id: UUID) -> Bool {
        pendingPermanentDeletionIDs.contains(id)
    }

    /// 销毁单条记录的网站数据，成功后再从最近删除移除记录。
    func permanentlyDeleteDeletion(id: UUID) {
        guard let record = state.recentDeletions.first(where: { $0.id == id }),
              !pendingPermanentDeletionIDs.contains(id) else { return }
        let identifiers = Array(Set(record.workspaces.map(\.dataStoreIdentifier)))
        pendingPermanentDeletionIDs.insert(id)
        removeWebsiteDataStores(identifiers) { [weak self] result in
            guard let self else { return }
            self.pendingPermanentDeletionIDs.remove(id)
            switch result {
            case .success:
                var updated = self.state
                updated.permanentlyDeleteDeletions(ids: [id])
                self.commit(updated)
            case .failure(let error):
                self.persistenceErrorMessage = "永久删除失败：\(error.localizedDescription)"
            }
        }
    }

    /// 销毁当前全部最近删除记录的网站数据，成功后再清空对应记录。
    func clearRecentDeletions() {
        let recordIDs = Set(state.recentDeletions.map(\.id))
        guard !recordIDs.isEmpty, pendingPermanentDeletionIDs.isDisjoint(with: recordIDs) else { return }
        let identifiers = Array(Set(
            state.recentDeletions.flatMap(\.workspaces).map(\.dataStoreIdentifier)
        ))
        pendingPermanentDeletionIDs.formUnion(recordIDs)
        removeWebsiteDataStores(identifiers) { [weak self] result in
            guard let self else { return }
            self.pendingPermanentDeletionIDs.subtract(recordIDs)
            switch result {
            case .success:
                var updated = self.state
                updated.permanentlyDeleteDeletions(ids: recordIDs)
                self.commit(updated)
            case .failure(let error):
                self.persistenceErrorMessage = "清空最近删除失败：\(error.localizedDescription)"
            }
        }
    }

    /// 清除已展示的持久化错误提示。
    func dismissPersistenceError() {
        persistenceErrorMessage = nil
    }

    /// 接收浏览会话快照并保存标签页标题、URL 和选中状态。
    private func updateWorkspace(_ workspace: Workspace) {
        guard let index = state.workspaces.firstIndex(where: { $0.id == workspace.id }) else { return }
        var updated = state
        updated.workspaces[index].tabs = workspace.tabs
        updated.workspaces[index].selectedTabID = workspace.selectedTabID
        commit(updated)
    }

    /// 依次销毁 WebKit Data Store，任一失败立即停止并保留最近删除记录。
    private func removeWebsiteDataStores(
        _ identifiers: [UUID],
        index: Int = 0,
        completion: @escaping (Result<Void, any Error>) -> Void
    ) {
        guard index < identifiers.count else {
            completion(.success(()))
            return
        }
        WKWebsiteDataStore.remove(forIdentifier: identifiers[index]) { [weak self] error in
            guard let self else { return }
            if let error {
                completion(.failure(error))
            } else {
                self.removeWebsiteDataStores(identifiers, index: index + 1, completion: completion)
            }
        }
    }

    /// 发布并持久化一次领域状态变更，保存失败时向界面暴露错误。
    private func commit(_ updatedState: ProfileDeckState) {
        state = updatedState
        do {
            try store.save(updatedState)
            persistenceErrorMessage = nil
        } catch {
            persistenceErrorMessage = "保存失败：\(error.localizedDescription)"
        }
    }
}
