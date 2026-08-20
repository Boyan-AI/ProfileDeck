import SwiftUI

/// 提供标签栏、地址导航和网页内容区的浏览器主视图。
struct BrowserView: View {
    @ObservedObject var session: BrowserSession

    var body: some View {
        VStack(spacing: 0) {
            tabBar
            Divider()
            if let selectedTab = session.selectedTab {
                BrowserNavigationBar(tab: selectedTab)
            }
            Divider()
            if let selectedTab = session.selectedTab {
                WebViewContainer(webView: selectedTab.webView)
                    .id(selectedTab.id)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
    }

    /// 横向标签栏，支持新增、选择与关闭。
    private var tabBar: some View {
        HStack(spacing: 4) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 4) {
                    ForEach(session.tabs) { tab in
                        BrowserTabItem(
                            tab: tab,
                            isSelected: session.selectedTabID == tab.id,
                            onSelect: { session.selectTab(id: tab.id) },
                            onClose: { session.closeTab(id: tab.id) }
                        )
                    }
                }
            }
            Button(action: session.addTab) {
                Image(systemName: "plus")
            }
            .buttonStyle(.plain)
            .help("新建标签页")
        }
        .padding(8)
        .background(Color(nsColor: .windowBackgroundColor))
    }
}

/// 观察单个标签页标题变化，并提供独立的选择和关闭操作。
private struct BrowserTabItem: View {
    @ObservedObject var tab: BrowserTabController
    let isSelected: Bool
    let onSelect: () -> Void
    let onClose: () -> Void

    var body: some View {
        HStack(spacing: 6) {
            Button(action: onSelect) {
                Text(tab.title).lineLimit(1)
            }
            Button(action: onClose) {
                Image(systemName: "xmark")
                    .font(.system(size: 9, weight: .bold))
            }
            .help("关闭标签页")
        }
        .buttonStyle(.plain)
        .padding(.horizontal, 10)
        .padding(.vertical, 7)
        .background(isSelected ? Color(nsColor: .controlBackgroundColor) : .clear)
        .clipShape(RoundedRectangle(cornerRadius: 7))
    }
}

/// 观察当前标签页导航状态并维护对应的地址栏文本。
private struct BrowserNavigationBar: View {
    @ObservedObject var tab: BrowserTabController
    @State private var addressText: String

    init(tab: BrowserTabController) {
        self.tab = tab
        _addressText = State(initialValue: tab.urlString)
    }

    var body: some View {
        HStack(spacing: 10) {
            Button(action: tab.goBack) { Image(systemName: "chevron.left") }
                .disabled(!tab.canGoBack)
            Button(action: tab.goForward) { Image(systemName: "chevron.right") }
                .disabled(!tab.canGoForward)
            Button(action: tab.reload) { Image(systemName: "arrow.clockwise") }
            TextField("输入网址或搜索内容", text: $addressText)
                .textFieldStyle(.roundedBorder)
                .onSubmit {
                    tab.navigate(to: addressText)
                }
            Image(systemName: "lock.shield")
                .foregroundStyle(.secondary)
                .help("当前工作区使用独立网站数据仓库")
        }
        .buttonStyle(.borderless)
        .padding(10)
        .onChange(of: tab.urlString) { _, newValue in
            addressText = newValue
        }
    }
}
