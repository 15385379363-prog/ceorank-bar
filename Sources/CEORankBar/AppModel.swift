import AppKit
import Foundation
import Observation

@MainActor
@Observable final class AppModel {
    var state: AppState = .loading
    var isRefreshing = false

    private let configStore = ConfigStore()
    private var config: TokenboardConfig?
    private var refreshTask: Task<Void, Never>?
    private var loginTask: Task<Void, Never>?
    private var timer: Timer?

    var server: String {
        ServerResolver.resolve(config: config)
    }

    var statusDisplay: StatusDisplay {
        switch state {
        case .ready(let data): data.statusDisplay
        case .loading: .status(AppLanguage.current.t("status.loading"))
        case .loginNeeded, .waitingForApproval: .status(AppLanguage.current.t("status.login"))
        case .error: .status(AppLanguage.current.t("status.error"))
        }
    }

    func start() {
        config = configStore.load()
        refresh()
        timer = Timer.scheduledTimer(withTimeInterval: 5 * 60, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.refresh() }
        }
    }

    func stop() {
        refreshTask?.cancel()
        loginTask?.cancel()
        timer?.invalidate()
    }

    func refresh() {
        refreshTask?.cancel()
        refreshTask = Task { await loadDashboard() }
    }

    func beginDeviceLogin() {
        loginTask?.cancel()
        loginTask = Task { await loginWithDeviceCode() }
    }

    func open(_ target: LinkTarget) {
        guard let url = target.url(server: server, userId: currentUserId) else { return }
        NSWorkspace.shared.open(url)
    }

    private var currentUserId: Int? {
        if case .ready(let data) = state { data.me.id } else { nil }
    }

    private func loadDashboard() async {
        isRefreshing = true
        defer { isRefreshing = false }

        guard let config else {
            state = .loginNeeded
            beginDeviceLogin()
            return
        }

        let client = APIClient(server: ServerResolver.resolve(config: config))
        do {
            let me = try await client.getMe(key: config.key)
            let today: TodayResponse?
            let unavailable: Bool
            do {
                today = try await client.getToday(key: config.key)
                unavailable = false
            } catch APIError.notFound {
                today = nil
                unavailable = true
            } catch {
                today = nil
                unavailable = true
            }
            state = .ready(.init(me: me, today: today, todayUnavailable: unavailable, loadedAt: Date()))
        } catch APIError.unauthorized {
            state = .error(AppLanguage.current.t("error.unauthorized"))
            beginDeviceLogin()
        } catch {
            state = .error(AppLanguage.current.t("error.network"))
        }
    }

    private func loginWithDeviceCode() async {
        let server = ServerResolver.resolve(config: config)
        let client = APIClient(server: server)

        do {
            let started = try await client.startDevice(device: deviceName())
            if let url = try? client.linkURL(userCode: started.user_code) {
                NSWorkspace.shared.open(url)
            }
            let expiresAt = started.expires_in.map { Date().addingTimeInterval(TimeInterval($0)) }
            state = .waitingForApproval(code: started.user_code, expiresAt: expiresAt)

            let interval = max(1, started.interval ?? 3)
            while !Task.isCancelled {
                try await Task.sleep(for: .seconds(interval))
                let result = try await client.pollDevice(deviceCode: started.device_code)
                if result.status == "approved", let key = result.key, !key.isEmpty {
                    let next = TokenboardConfig(key: key, server: server)
                    try configStore.save(next)
                    config = next
                    await loadDashboard()
                    return
                }
                if let expiresAt, Date() > expiresAt {
                    state = .loginNeeded
                    return
                }
            }
        } catch {
            state = .error(AppLanguage.current.t("error.device"))
        }
    }

    private func deviceName() -> String {
        let host = Host.current().localizedName ?? "Mac"
        return "\(host) · macOS \(ProcessInfo.processInfo.operatingSystemVersionString)"
    }
}

enum LinkTarget {
    case home
    case board
    case profile

    func url(server: String, userId: Int?) -> URL? {
        switch self {
        case .home:
            return URL(string: server)
        case .board:
            return URL(string: server + "/#leaderboard")
        case .profile:
            guard let userId else { return URL(string: server + "/#profile") }
            return URL(string: server + "/user/\(userId)")
        }
    }
}
