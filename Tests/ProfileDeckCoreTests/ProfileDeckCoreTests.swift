import Foundation
import Testing
@testable import ProfileDeckCore

@Test("组内排序保留网站数据和标签页")
func reorderWithinGroup() {
    let fixture = Fixture()
    var state = fixture.state
    let original = state.workspaces.first { $0.id == fixture.workspaceA.id }!

    state.moveWorkspace(id: fixture.workspaceA.id, toGroupID: fixture.groupA.id, at: 1)

    #expect(state.workspaces(in: fixture.groupA.id).map(\.id) == [fixture.workspaceB.id, fixture.workspaceA.id])
    let moved = state.workspaces.first { $0.id == fixture.workspaceA.id }!
    #expect(moved.dataStoreIdentifier == original.dataStoreIdentifier)
    #expect(moved.tabs == original.tabs)
}

@Test("工作区可跨组移动")
func moveAcrossGroups() {
    let fixture = Fixture()
    var state = fixture.state

    state.moveWorkspace(id: fixture.workspaceA.id, toGroupID: fixture.groupB.id, at: 0)

    #expect(state.workspaces(in: fixture.groupA.id).map(\.id) == [fixture.workspaceB.id])
    #expect(state.workspaces(in: fixture.groupB.id).map(\.id) == [fixture.workspaceA.id, fixture.workspaceC.id])
}

@Test("普通分组支持排序")
func reorderGroups() {
    let fixture = Fixture()
    var state = fixture.state

    state.moveGroup(id: fixture.groupB.id, to: 0)

    #expect(state.groups.sorted { $0.order < $1.order }.map(\.id) == [fixture.groupB.id, fixture.groupA.id])
}

@Test("仅删除分组会把工作区追加到未分组")
func deleteGroupKeepingWorkspaces() {
    let fixture = Fixture()
    var state = fixture.state

    state.deleteGroupKeepingWorkspaces(id: fixture.groupA.id)

    #expect(!state.groups.contains { $0.id == fixture.groupA.id })
    #expect(state.workspaces(in: nil).map(\.id) == [fixture.ungrouped.id, fixture.workspaceA.id, fixture.workspaceB.id])
    #expect(state.recentDeletions.isEmpty)
}

@Test("删除并恢复会重建原分组和顺序")
func deleteAndRestoreGroup() {
    let fixture = Fixture()
    var state = fixture.state
    let dataStoreIDs = Set(state.workspaces(in: fixture.groupA.id).map(\.dataStoreIdentifier))
    let recordID = state.deleteGroupAndWorkspaces(id: fixture.groupA.id)!

    #expect(!state.groups.contains { $0.id == fixture.groupA.id })
    #expect(state.workspaces(in: fixture.groupA.id).isEmpty)

    state.restoreDeletion(id: recordID)

    #expect(state.groups.sorted { $0.order < $1.order }.map(\.id) == [fixture.groupA.id, fixture.groupB.id])
    #expect(state.workspaces(in: fixture.groupA.id).map(\.id) == [fixture.workspaceA.id, fixture.workspaceB.id])
    #expect(Set(state.workspaces(in: fixture.groupA.id).map(\.dataStoreIdentifier)) == dataStoreIDs)
    #expect(state.recentDeletions.isEmpty)
}

@Test("持久化可往返编码解码")
func persistenceRoundTrip() throws {
    let fixture = Fixture()
    let store = ProfileDeckStore(fileURL: temporaryFileURL())

    try store.save(fixture.state)

    #expect(store.load() == fixture.state)
}

@Test("损坏文件安全回退为空状态")
func corruptedPersistenceFallsBack() throws {
    let location = temporaryFileURL()
    try FileManager.default.createDirectory(at: location.deletingLastPathComponent(), withIntermediateDirectories: true)
    try Data("not-json".utf8).write(to: location)

    #expect(ProfileDeckStore(fileURL: location).load() == ProfileDeckState())
}

@Test("不同工作区使用不同网站数据标识")
func workspacesHaveIndependentDataStores() {
    let first = Workspace(name: "A", order: 0)
    let second = Workspace(name: "B", order: 1)

    #expect(first.dataStoreIdentifier != second.dataStoreIdentifier)
}

@Test("标签页 URL 和选中状态可持久化")
func tabStatePersists() throws {
    let firstTab = BrowserTab(title: "首页", urlString: "https://example.com")
    let secondTab = BrowserTab(title: "账户", urlString: "https://example.com/account")
    let workspace = Workspace(
        name: "持久化测试",
        order: 0,
        tabs: [firstTab, secondTab],
        selectedTabID: secondTab.id
    )
    let store = ProfileDeckStore(fileURL: temporaryFileURL())

    try store.save(ProfileDeckState(workspaces: [workspace]))
    let restored = store.load().workspaces[0]

    #expect(restored.tabs.map(\.urlString) == [firstTab.urlString, secondTab.urlString])
    #expect(restored.selectedTabID == secondTab.id)
}

@Test("单个工作区删除恢复保留原位置")
func deleteAndRestoreWorkspace() {
    let fixture = Fixture()
    var state = fixture.state
    let recordID = state.deleteWorkspace(id: fixture.workspaceA.id)!

    #expect(state.workspaces(in: fixture.groupA.id).map(\.id) == [fixture.workspaceB.id])

    state.restoreDeletion(id: recordID)

    #expect(state.workspaces(in: fixture.groupA.id).map(\.id) == [fixture.workspaceA.id, fixture.workspaceB.id])
    #expect(state.workspaces.first { $0.id == fixture.workspaceA.id }?.dataStoreIdentifier == fixture.workspaceA.dataStoreIdentifier)
}

@Test("永久删除返回对应网站数据标识")
func permanentlyDeleteReturnsDataStoreIdentifiers() {
    let fixture = Fixture()
    var state = fixture.state
    let recordID = state.deleteWorkspace(id: fixture.workspaceA.id)!

    let identifiers = state.permanentlyDeleteDeletions(ids: [recordID])

    #expect(identifiers == [fixture.workspaceA.dataStoreIdentifier])
    #expect(state.recentDeletions.isEmpty)
    #expect(!state.workspaces.contains { $0.id == fixture.workspaceA.id })
}

@Test("清空最近删除返回全部网站数据标识")
func clearRecentDeletionsReturnsAllDataStoreIdentifiers() {
    let fixture = Fixture()
    var state = fixture.state
    state.deleteWorkspace(id: fixture.workspaceA.id)
    state.deleteWorkspace(id: fixture.workspaceC.id)

    let identifiers = Set(state.clearRecentDeletions())

    #expect(identifiers == [fixture.workspaceA.dataStoreIdentifier, fixture.workspaceC.dataStoreIdentifier])
    #expect(state.recentDeletions.isEmpty)
}

/// 提供确定性的领域模型测试数据。
private struct Fixture {
    let groupA = WorkspaceGroup(id: UUID(uuidString: "00000000-0000-0000-0000-000000000001")!, name: "工作", order: 0)
    let groupB = WorkspaceGroup(id: UUID(uuidString: "00000000-0000-0000-0000-000000000002")!, name: "个人", order: 1)
    let workspaceA: Workspace
    let workspaceB: Workspace
    let workspaceC: Workspace
    let ungrouped: Workspace
    let state: ProfileDeckState

    init() {
        workspaceA = Self.workspace("A", groupID: groupA.id, order: 0, suffix: 11)
        workspaceB = Self.workspace("B", groupID: groupA.id, order: 1, suffix: 12)
        workspaceC = Self.workspace("C", groupID: groupB.id, order: 0, suffix: 13)
        ungrouped = Self.workspace("未分组", groupID: nil, order: 0, suffix: 14)
        state = ProfileDeckState(
            groups: [groupA, groupB],
            workspaces: [workspaceA, workspaceB, workspaceC, ungrouped]
        )
    }

    /// 创建 ID 可预测且 Data Store ID 独立的工作区。
    private static func workspace(_ name: String, groupID: UUID?, order: Int, suffix: Int) -> Workspace {
        let id = UUID(uuidString: String(format: "00000000-0000-0000-0000-%012d", suffix))!
        let dataStoreID = UUID(uuidString: String(format: "10000000-0000-0000-0000-%012d", suffix))!
        let tab = BrowserTab(
            id: UUID(uuidString: String(format: "20000000-0000-0000-0000-%012d", suffix))!,
            title: name,
            urlString: "https://example.com/\(name)"
        )
        return Workspace(
            id: id,
            dataStoreIdentifier: dataStoreID,
            name: name,
            groupID: groupID,
            order: order,
            tabs: [tab],
            selectedTabID: tab.id
        )
    }
}

/// 为每个持久化测试返回独立的临时 JSON 文件。
private func temporaryFileURL() -> URL {
    FileManager.default.temporaryDirectory
        .appendingPathComponent("ProfileDeckTests-\(UUID().uuidString)", isDirectory: true)
        .appendingPathComponent("state.json")
}
