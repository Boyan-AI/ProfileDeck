import Foundation

/// ProfileDeck 核心模块的公开产品信息。
public enum ProfileDeckCore {
    public static let productName = "ProfileDeck"
}

/// 浏览器标签页的可持久化状态。
public struct BrowserTab: Codable, Equatable, Identifiable, Sendable {
    public var id: UUID
    public var title: String
    public var urlString: String

    public init(id: UUID = UUID(), title: String = "新标签页", urlString: String = "about:blank") {
        self.id = id
        self.title = title
        self.urlString = urlString
    }
}

/// 用户创建的普通工作区分组；未分组使用 nil，不创建伪分组记录。
public struct WorkspaceGroup: Codable, Equatable, Identifiable, Sendable {
    public var id: UUID
    public var name: String
    public var order: Int

    public init(id: UUID = UUID(), name: String, order: Int) {
        self.id = id
        self.name = name
        self.order = order
    }
}

/// 一个隔离浏览工作区及其稳定的网站数据标识。
public struct Workspace: Codable, Equatable, Identifiable, Sendable {
    public var id: UUID
    public var dataStoreIdentifier: UUID
    public var name: String
    public var groupID: UUID?
    public var order: Int
    public var tabs: [BrowserTab]
    public var selectedTabID: UUID

    public init(
        id: UUID = UUID(),
        dataStoreIdentifier: UUID = UUID(),
        name: String,
        groupID: UUID? = nil,
        order: Int,
        tabs: [BrowserTab] = [BrowserTab()],
        selectedTabID: UUID? = nil
    ) {
        let safeTabs = tabs.isEmpty ? [BrowserTab()] : tabs
        self.id = id
        self.dataStoreIdentifier = dataStoreIdentifier
        self.name = name
        self.groupID = groupID
        self.order = order
        self.tabs = safeTabs
        self.selectedTabID = selectedTabID.flatMap { candidate in
            safeTabs.contains(where: { $0.id == candidate }) ? candidate : nil
        } ?? safeTabs[0].id
    }
}

/// 最近删除中的一次原子删除记录，用于完整恢复分组和工作区顺序。
public struct DeletionRecord: Codable, Equatable, Identifiable, Sendable {
    public var id: UUID
    public var deletedAt: Date
    public var originalGroup: WorkspaceGroup?
    public var workspaces: [Workspace]

    public init(
        id: UUID = UUID(),
        deletedAt: Date = Date(),
        originalGroup: WorkspaceGroup?,
        workspaces: [Workspace]
    ) {
        self.id = id
        self.deletedAt = deletedAt
        self.originalGroup = originalGroup
        self.workspaces = workspaces
    }
}

/// 领域状态的版本化持久化信封。
public struct ProfileDeckDocument: Codable, Equatable, Sendable {
    public static let currentVersion = 1

    public var version: Int
    public var state: ProfileDeckState

    public init(version: Int = currentVersion, state: ProfileDeckState) {
        self.version = version
        self.state = state
    }
}
