import Combine
import Foundation
import WebKit
import ProfileDeckCore

/// 管理单个 WKWebView，并把导航状态同步成 SwiftUI 可观察属性。
@MainActor
final class BrowserTabController: NSObject, ObservableObject, Identifiable {
    let id: UUID
    let webView: WKWebView

    @Published private(set) var title: String
    @Published private(set) var urlString: String
    @Published private(set) var canGoBack = false
    @Published private(set) var canGoForward = false
    @Published private(set) var isLoading = false

    var onStateChange: (() -> Void)?

    init(tab: BrowserTab, dataStoreIdentifier: UUID) {
        id = tab.id
        title = tab.title
        urlString = tab.urlString
        let configuration = WKWebViewConfiguration()
        configuration.websiteDataStore = WKWebsiteDataStore(forIdentifier: dataStoreIdentifier)
        webView = WKWebView(frame: .zero, configuration: configuration)
        super.init()
        webView.navigationDelegate = self
        loadPersistedURL()
    }

    /// 生成用于领域状态持久化的标签页快照。
    func snapshot() -> BrowserTab {
        BrowserTab(id: id, title: title, urlString: urlString)
    }

    /// 解析用户输入并发起导航；无协议域名默认使用 HTTPS，其余输入转为搜索。
    func navigate(to input: String) {
        let trimmed = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, let url = Self.resolvedURL(from: trimmed) else { return }
        webView.load(URLRequest(url: url))
    }

    /// 刷新当前页面。
    func reload() {
        webView.reload()
    }

    /// 返回上一条页面历史。
    func goBack() {
        guard webView.canGoBack else { return }
        webView.goBack()
    }

    /// 前进到下一条页面历史。
    func goForward() {
        guard webView.canGoForward else { return }
        webView.goForward()
    }

    /// 将用户输入规范为可加载 URL。
    private static func resolvedURL(from input: String) -> URL? {
        if let direct = URL(string: input), direct.scheme != nil {
            return direct
        }
        if input.contains(".") && !input.contains(" ") {
            return URL(string: "https://\(input)")
        }
        var components = URLComponents(string: "https://www.google.com/search")
        components?.queryItems = [URLQueryItem(name: "q", value: input)]
        return components?.url
    }

    /// 恢复上次保存的 URL，about:blank 使用本地空页避免无效请求。
    private func loadPersistedURL() {
        guard let url = URL(string: urlString) else { return }
        if url.absoluteString == "about:blank" {
            webView.loadHTMLString(NewTabPage.html, baseURL: nil)
        } else {
            webView.load(URLRequest(url: url))
        }
    }

    /// 从 WKWebView 刷新标题、地址和导航按钮状态。
    private func synchronizeState() {
        title = webView.title?.isEmpty == false ? webView.title! : "新标签页"
        urlString = webView.url?.absoluteString ?? urlString
        canGoBack = webView.canGoBack
        canGoForward = webView.canGoForward
        isLoading = webView.isLoading
        onStateChange?()
    }
}

extension BrowserTabController: WKNavigationDelegate {
    func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
        synchronizeState()
    }

    func webView(_ webView: WKWebView, didCommit navigation: WKNavigation!) {
        synchronizeState()
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        synchronizeState()
    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: any Error) {
        synchronizeState()
    }

    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: any Error) {
        synchronizeState()
    }
}
