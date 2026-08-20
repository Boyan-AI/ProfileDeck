import AppKit
import SwiftUI
import ProfileDeckCore

/// 应用主界面；侧栏完整交互将在后续步骤扩展。
struct MainView: View {
    @ObservedObject var model: AppModel
    @State private var cookieWorkspace: Workspace?

    var body: some View {
        NavigationSplitView {
            SidebarView(
                model: model,
                onManageCookies: presentCookieManager,
                onRevealDataDirectory: revealDataDirectory
            )
        } detail: {
            if let workspaceID = model.selectedWorkspaceID,
               let session = model.session(for: workspaceID) {
                BrowserView(session: session)
            } else {
                ContentUnavailableView("选择一个工作区", systemImage: "rectangle.on.rectangle")
            }
        }
        .alert(
            "无法保存数据",
            isPresented: Binding(
                get: { model.persistenceErrorMessage != nil },
                set: { if !$0 { model.dismissPersistenceError() } }
            )
        ) {
            Button("好") { model.dismissPersistenceError() }
        } message: {
            Text(model.persistenceErrorMessage ?? "未知错误")
        }
        .sheet(item: $cookieWorkspace) { workspace in
            CookieManagementView(workspace: workspace)
        }
    }

    /// 为当前选中工作区打开 Cookie 管理面板。
    private func presentCookieManager() {
        guard let selectedWorkspaceID = model.selectedWorkspaceID else { return }
        cookieWorkspace = model.state.workspaces.first { $0.id == selectedWorkspaceID }
    }

    /// 创建并在 Finder 中显示 ProfileDeck 自己的 Application Support 目录。
    private func revealDataDirectory() {
        let directoryURL = ProfileDeckStore.defaultFileURL().deletingLastPathComponent()
        do {
            try FileManager.default.createDirectory(at: directoryURL, withIntermediateDirectories: true)
            NSWorkspace.shared.activateFileViewerSelecting([directoryURL])
        } catch {
            NSAlert(error: error).runModal()
        }
    }
}
