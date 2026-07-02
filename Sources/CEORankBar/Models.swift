import Foundation

struct TokenboardConfig: Codable, Equatable {
    var key: String
    var server: String
}

struct MeResponse: Codable, Equatable {
    struct Money: Codable, Equatable {
        var tokens: Int?
        var text: String?
        var tokenText: String?
        var rmb: String?
        var rmbYuan: Int?
    }

    struct RankInfo: Codable, Equatable {
        var rank: Int?
        var total: Int?
        var beat: Double?
    }

    var id: Int
    var nickname: String?
    var ranks: [String: RankInfo]?
    var rank: Int?
    var total: Int?
    var beat: Double?
    var today: Money?
    var month: Money?
    var all: Money?
}

struct TodayResponse: Codable, Equatable {
    struct Total: Codable, Equatable {
        var tokens: Int?
        var tokenText: String?
        var rmb: String?
        var rmbYuan: Int?
    }

    struct ModelUsage: Codable, Equatable, Identifiable {
        var model: String
        var tokens: Int
        var tokenText: String
        var rmb: String?
        var rmbYuan: Int?

        var id: String { model }
    }

    var date: String?
    var total: Total
    var models: [ModelUsage]
}

struct DeviceStartResponse: Codable, Equatable {
    var user_code: String
    var device_code: String
    var expires_in: Int?
    var interval: Int?
}

struct DevicePollResponse: Codable, Equatable {
    var status: String?
    var key: String?
}

struct DashboardData: Equatable {
    var me: MeResponse
    var today: TodayResponse?
    var todayUnavailable: Bool
    var loadedAt: Date

    // 菜单栏取数以 /me 为准(和网站「我的看板」一致),/me/today 只作兜底:
    // 老版 CLI 上报缺模型明细时,/me/today 的合计会偏小。
    var statusDisplay: StatusDisplay {
        let lang = AppLanguage.current
        let rawTokens = me.today?.tokens ?? today?.total.tokens
        let zhTokens = me.today?.text ?? me.today?.tokenText ?? today?.total.tokenText
        let rawYuan = me.today?.rmbYuan ?? today?.total.rmbYuan
        let zhYuan = me.today?.rmb ?? today?.total.rmb
        let tokens = lang == .en
            ? (rawTokens.map(NumText.tokenEn) ?? zhTokens)
            : (zhTokens ?? rawTokens.map(NumText.tokenEn))
        let money = lang == .en
            ? (rawYuan.map(NumText.yuanEn) ?? zhYuan)
            : (zhYuan ?? rawYuan.map(NumText.yuanEn))
        if let money, let tokens { return .data(money: money, tokens: tokens) }
        if let tokens { return .status(tokens) }
        return .status("CEO Rank")
    }
}

enum AppState: Equatable {
    case loading
    case loginNeeded
    case waitingForApproval(code: String, expiresAt: Date?)
    case ready(DashboardData)
    case error(String)
}

enum AppLanguage {
    case zh
    case en

    static var current: AppLanguage {
        let language = Locale.preferredLanguages.first?.lowercased() ?? ""
        return language.hasPrefix("zh") ? .zh : .en
    }

    func t(_ key: String) -> String {
        let zh: [String: String] = [
            "app.title": "CEO Rank",
            "status.loading": "加载中",
            "status.login": "等待登录",
            "status.error": "拉取失败",
            "today.title": "今日消耗",
            "today.empty": "暂无数据",
            "rank.title": "我的排名",
            "rank.today": "今日榜",
            "rank.month": "月榜",
            "rank.all": "总榜",
            "rank.unranked": "未上榜",
            "rank.people": "人",
            "rank.beat": "超过",
            "links.title": "快捷跳转",
            "links.home": "首页",
            "links.board": "榜单",
            "links.profile": "我的主页",
            "action.refresh": "刷新",
            "action.login": "打开登录页",
            "action.quit": "退出",
            "note.price": "金额按官方 API 价估算",
            "note.updated": "更新",
            "error.noConfig": "未登录，请完成设备码授权",
            "error.unauthorized": "密钥失效，请重新登录",
            "error.network": "无法连接服务器",
            "error.device": "设备码登录失败",
        ]
        let en: [String: String] = [
            "app.title": "CEO Rank",
            "status.loading": "Loading",
            "status.login": "Sign in",
            "status.error": "Fetch failed",
            "today.title": "Today",
            "today.empty": "No data",
            "rank.title": "My rank",
            "rank.today": "Daily",
            "rank.month": "Monthly",
            "rank.all": "All-time",
            "rank.unranked": "Unranked",
            "rank.people": "people",
            "rank.beat": "beats",
            "links.title": "Open",
            "links.home": "Home",
            "links.board": "Board",
            "links.profile": "My profile",
            "action.refresh": "Refresh",
            "action.login": "Open sign-in",
            "action.quit": "Quit",
            "note.price": "Estimated at official API prices",
            "note.updated": "Updated",
            "error.noConfig": "Not signed in. Approve the device code.",
            "error.unauthorized": "Key expired. Sign in again.",
            "error.network": "Cannot reach server",
            "error.device": "Device sign-in failed",
        ]
        return (self == .zh ? zh : en)[key] ?? key
    }
}
