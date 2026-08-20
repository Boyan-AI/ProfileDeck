import SwiftUI
import ProfileDeckCore

/// Cookie 管理面板，值默认隐藏并支持搜索、单条删除和清空。
struct CookieManagementView: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var manager: CookieManager
    @State private var confirmsClearAll = false

    init(workspace: Workspace) {
        _manager = StateObject(
            wrappedValue: CookieManager(
                workspaceName: workspace.name,
                dataStoreIdentifier: workspace.dataStoreIdentifier
            )
        )
    }

    var body: some View {
        VStack(spacing: 0) {
            header
            Divider()
            controls
            Divider()
            content
        }
        .frame(
            minWidth: 720,
            maxWidth: .infinity,
            minHeight: 500,
            maxHeight: .infinity,
            alignment: .topLeading
        )
        .background(Color(nsColor: .windowBackgroundColor))
        .task { manager.loadCookies() }
        .confirmationDialog("清空当前工作区 Cookie？", isPresented: $confirmsClearAll) {
            Button("清空 Cookie", role: .destructive, action: manager.deleteAll)
            Button("取消", role: .cancel) {}
        } message: {
            Text("此操作只影响“\(manager.workspaceName)”，但可能退出该工作区中已登录的网站。")
        }
    }

    /// 面板标题和关闭入口。
    private var header: some View {
        HStack {
            VStack(alignment: .leading, spacing: 3) {
                Text("Cookie 管理")
                    .font(.title2.bold())
                Text(manager.workspaceName)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Button("完成") { dismiss() }
                .keyboardShortcut(.defaultAction)
        }
        .padding(18)
    }

    /// 搜索、显示值和清空控制条。
    private var controls: some View {
        HStack(spacing: 12) {
            TextField("搜索名称、域名或路径", text: $manager.searchQuery)
                .textFieldStyle(.roundedBorder)
            Toggle("显示值", isOn: $manager.revealsValues)
                .toggleStyle(.checkbox)
            Button("刷新", action: manager.loadCookies)
            Button("清空当前工作区", role: .destructive) {
                confirmsClearAll = true
            }
            .disabled(manager.cookies.isEmpty)
        }
        .padding(14)
    }

    /// Cookie 列表或对应空状态。
    @ViewBuilder
    private var content: some View {
        Group {
            if manager.isLoading && manager.cookies.isEmpty {
                ProgressView("正在读取 Cookie…")
            } else if manager.filteredCookies.isEmpty {
                ContentUnavailableView(
                    manager.searchQuery.isEmpty ? "当前工作区没有 Cookie" : "没有匹配的 Cookie",
                    systemImage: "text.magnifyingglass"
                )
            } else {
                List(manager.filteredCookies, id: \.self) { cookie in
                    CookieRow(cookie: cookie, revealsValue: manager.revealsValues) {
                        manager.delete(cookie)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

/// 展示单条 Cookie 的关键字段和删除动作。
private struct CookieRow: View {
    let cookie: HTTPCookie
    let revealsValue: Bool
    let onDelete: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack {
                Text(cookie.name)
                    .font(.headline)
                Spacer()
                Button("删除", role: .destructive, action: onDelete)
                    .buttonStyle(.borderless)
            }
            Text("\(cookie.domain)\(cookie.path)")
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(revealsValue ? cookie.value : String(repeating: "•", count: min(max(cookie.value.count, 8), 32)))
                .font(.system(.body, design: .monospaced))
                .lineLimit(2)
        }
        .padding(.vertical, 6)
    }
}
