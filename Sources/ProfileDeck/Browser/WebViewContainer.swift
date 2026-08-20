import SwiftUI
import WebKit

/// 将 WKWebView 嵌入 SwiftUI，并保持控制器持有的实例不被视图刷新重建。
struct WebViewContainer: NSViewRepresentable {
    let webView: WKWebView

    func makeNSView(context: Context) -> WKWebView {
        webView.autoresizingMask = [.width, .height]
        return webView
    }

    func updateNSView(_ nsView: WKWebView, context: Context) {}
}
