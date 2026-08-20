import Foundation

/// 将版本化领域状态原子写入 ProfileDeck 自己的 Application Support 目录。
public struct ProfileDeckStore: Sendable {
    public let fileURL: URL

    public init(fileURL: URL = Self.defaultFileURL()) {
        self.fileURL = fileURL
    }

    /// 返回 ProfileDeck 独立的数据文件位置，不读取旧版 SessionDeck 目录。
    public static func defaultFileURL(fileManager: FileManager = .default) -> URL {
        let applicationSupport = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        return applicationSupport
            .appendingPathComponent("ProfileDeck", isDirectory: true)
            .appendingPathComponent("state.json", isDirectory: false)
    }

    /// 从磁盘加载状态；文件不存在、损坏或版本不兼容时安全回退到空状态。
    public func load(fileManager: FileManager = .default) -> ProfileDeckState {
        guard let data = try? Data(contentsOf: fileURL),
              let document = try? Self.makeDecoder().decode(ProfileDeckDocument.self, from: data),
              document.version == ProfileDeckDocument.currentVersion else {
            return ProfileDeckState()
        }
        return document.state
    }

    /// 使用临时文件替换方式保存状态，避免中断写入留下半截 JSON。
    public func save(_ state: ProfileDeckState, fileManager: FileManager = .default) throws {
        let directoryURL = fileURL.deletingLastPathComponent()
        try fileManager.createDirectory(at: directoryURL, withIntermediateDirectories: true)
        let data = try Self.makeEncoder().encode(ProfileDeckDocument(state: state))
        try data.write(to: fileURL, options: [.atomic])
    }

    /// 创建统一日期与格式策略的编码器。
    private static func makeEncoder() -> JSONEncoder {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        return encoder
    }

    /// 创建与编码策略匹配的解码器。
    private static func makeDecoder() -> JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }
}
