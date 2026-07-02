import Foundation

struct ConfigStore {
    private let fileURL: URL

    init(fileURL: URL = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".tokenboard.json")) {
        self.fileURL = fileURL
    }

    func load() -> TokenboardConfig? {
        guard let data = try? Data(contentsOf: fileURL) else { return nil }
        return try? JSONDecoder().decode(TokenboardConfig.self, from: data)
    }

    func save(_ config: TokenboardConfig) throws {
        let data = try JSONEncoder().encode(config)
        try data.write(to: fileURL, options: .atomic)
        try FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: fileURL.path)
    }
}

struct ServerResolver {
    static let defaultServer = "https://ceorank.cn"

    static func resolve(config: TokenboardConfig?) -> String {
        let env = ProcessInfo.processInfo.environment
        let value = env["CEORANK_SERVER"] ?? env["TOKENBOARD_SERVER"] ?? config?.server ?? defaultServer
        return value.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
    }
}
