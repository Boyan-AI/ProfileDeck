import Combine
import Foundation
import ProfileDeckCore

/// 管理一个工作区内共享网站数据仓库的全部标签页。
@MainActor
final class BrowserSession: ObservableObject, Identifiable {
    let id: UUID
    let dataStoreIdentifier: UUID
    let workspaceName: String

    @Published private(set) var tabs: [BrowserTabController]
    @Published var selectedTabID: UUID {
        didSet { notifyStateChange() }
    }

    private let onWorkspaceChange: (Workspace) -> Void
    private var groupID: UUID?
    private var order: Int

    init(workspace: Workspace, onWorkspaceChange: @escaping (Workspace) -> Void) {
        id = workspace.id
        dataStoreIdentifier = workspace.dataStoreIdentifier
        workspaceName = workspace.name
        groupID = workspace.groupID
        order = workspace.order
        tabs = workspace.tabs.map {
            BrowserTabController(tab: $0, dataStoreIdentifier: workspace.dataStoreIdentifier)
        }
        selectedTabID = workspace.selectedTabID
        self.onWorkspaceChange = onWorkspaceChange
        for tab in tabs {
            tab.onStateChange = { [weak self] in self?.notifyStateChange() }
        }
    }

    /// 当前选中的标签页控制器。
    var selectedTab: BrowserTabController? {
        tabs.first(where: { $0.id == selectedTabID }) ?? tabs.first
    }

    /// 新建空白标签页并立即选中。
    func addTab() {
        let tab = BrowserTab()
        let controller = BrowserTabController(tab: tab, dataStoreIdentifier: dataStoreIdentifier)
        controller.onStateChange = { [weak self] in self?.notifyStateChange() }
        tabs.append(controller)
        selectedTabID = controller.id
        notifyStateChange()
    }

    /// 关闭指定标签页；关闭最后一个标签页时自动补一个空白页。
    func closeTab(id: UUID) {
        guard let index = tabs.firstIndex(where: { $0.id == id }) else { return }
        tabs.remove(at: index)
        if tabs.isEmpty {
            addTab()
            return
        }
        if selectedTabID == id {
            selectedTabID = tabs[min(index, tabs.count - 1)].id
        }
        notifyStateChange()
    }

    /// 选择已有标签页。
    func selectTab(id: UUID) {
        guard tabs.contains(where: { $0.id == id }) else { return }
        selectedTabID = id
    }

    /// 生成包含标签页 URL 的最新工作区快照。
    func snapshot() -> Workspace {
        Workspace(
            id: id,
            dataStoreIdentifier: dataStoreIdentifier,
            name: workspaceName,
            groupID: groupID,
            order: order,
            tabs: tabs.map { $0.snapshot() },
            selectedTabID: selectedTabID
        )
    }

    /// 将会话变化上报给 AppModel 持久化。
    private func notifyStateChange() {
        guard !tabs.isEmpty else { return }
        objectWillChange.send()
        onWorkspaceChange(snapshot())
    }
}
