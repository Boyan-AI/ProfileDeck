import Combine
import Foundation
import WebKit

/// 读取和修改单个工作区独立 WKHTTPCookieStore 的可观察模型。
@MainActor
final class CookieManager: ObservableObject {
    @Published private(set) var cookies: [HTTPCookie] = []
    @Published var searchQuery = ""
    @Published var revealsValues = false
    @Published private(set) var isLoading = false
    @Published private(set) var errorMessage: String?

    let workspaceName: String
    private let cookieStore: WKHTTPCookieStore

    init(workspaceName: String, dataStoreIdentifier: UUID) {
        self.workspaceName = workspaceName
        cookieStore = WKWebsiteDataStore(forIdentifier: dataStoreIdentifier).httpCookieStore
    }

    /// 根据名称、域名、路径和值筛选当前工作区 Cookie。
    var filteredCookies: [HTTPCookie] {
        let query = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !query.isEmpty else { return cookies }
        return cookies.filter { cookie in
            [cookie.name, cookie.domain, cookie.path, cookie.value]
                .contains { $0.lowercased().contains(query) }
        }
    }

    /// 异步读取当前工作区全部 Cookie。
    func loadCookies() {
        isLoading = true
        cookieStore.getAllCookies { [weak self] cookies in
            guard let self else { return }
            self.cookies = cookies.sorted {
                ($0.domain, $0.name, $0.path) < ($1.domain, $1.name, $1.path)
            }
            self.isLoading = false
            self.errorMessage = nil
        }
    }

    /// 删除当前工作区的一条 Cookie，并在完成后刷新列表。
    func delete(_ cookie: HTTPCookie) {
        cookieStore.delete(cookie) { [weak self] in
            self?.loadCookies()
        }
    }

    /// 清空当前工作区 Cookie，不触碰其他工作区网站数据。
    func deleteAll() {
        let pending = cookies
        guard !pending.isEmpty else { return }
        let group = DispatchGroup()
        for cookie in pending {
            group.enter()
            cookieStore.delete(cookie) { group.leave() }
        }
        group.notify(queue: .main) { [weak self] in
            self?.loadCookies()
        }
    }
}
