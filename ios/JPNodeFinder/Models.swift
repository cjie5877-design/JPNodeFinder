import Foundation

// MARK: - 地区（离中国近的，延迟低）

enum Region: String, CaseIterable, Identifiable {
    case all = "全部"
    case japan = "日本"
    case taiwan = "台湾"
    case hongKong = "香港"
    case singapore = "新加坡"
    case korea = "韩国"
    case unknown = "其他"

    var id: String { rawValue }

    /// 下拉菜单里显示的选项（不含“其他”，“其他”是没认出地区的节点）
    static var pickerCases: [Region] {
        [.all, .japan, .taiwan, .hongKong, .singapore, .korea]
    }

    var flag: String {
        switch self {
        case .all: return "🌐"
        case .japan: return "🇯🇵"
        case .taiwan: return "🇹🇼"
        case .hongKong: return "🇭🇰"
        case .singapore: return "🇸🇬"
        case .korea: return "🇰🇷"
        case .unknown: return "❓"
        }
    }

    var displayName: String { "\(flag) \(rawValue)" }

    /// 文件名用的简码
    var code: String {
        switch self {
        case .all: return "all"
        case .japan: return "jp"
        case .taiwan: return "tw"
        case .hongKong: return "hk"
        case .singapore: return "sg"
        case .korea: return "kr"
        case .unknown: return "other"
        }
    }

    /// Clash 配置里的分组名
    var groupName: String {
        switch self {
        case .all: return "NEAR-FAST"
        case .japan: return "JP-FAST"
        case .taiwan: return "TW-FAST"
        case .hongKong: return "HK-FAST"
        case .singapore: return "SG-FAST"
        case .korea: return "KR-FAST"
        case .unknown: return "OTHER-FAST"
        }
    }
}

// MARK: - 节点模型

struct ProxyNode: Identifiable, Hashable {
    let id = UUID()
    var name: String
    var proto: String          // "vless" / "vmess" / "trojan" / "ss" / "hysteria2" ...
    var server: String
    var port: Int
    var rawLink: String        // 原始订阅链接（导出时原样输出）
    var source: String         // 来源仓库名
    var latencyMs: Int?        // nil=未测，-1=不通，>=0=毫秒
    var region: Region         // 节点所属地区（按名字判断，或按来源文件直接指定）

    var latencyText: String {
        guard let ms = latencyMs else { return "未测" }
        if ms < 0 { return "不通" }
        return "\(ms) ms"
    }

    /// 去重键：同一协议 + 同一服务器 + 同一端口视为同一个节点
    var dedupKey: String { "\(proto.lowercased())|\(server.lowercased())|\(port)" }

    func hash(into hasher: inout Hasher) {
        hasher.combine(dedupKey)
    }

    static func == (lhs: ProxyNode, rhs: ProxyNode) -> Bool {
        lhs.dedupKey == rhs.dedupKey
    }
}

// MARK: - 订阅源

enum SourceFormat {
    case base64   // 整个文件是一段 base64（解码后是多行链接）
    case plain    // 直接是多行链接
}

struct NodeSource: Identifiable, Hashable {
    /// 用 URL 做 id（稳定不变，避免自定义订阅每次刷新都换 id 导致列表闪烁）
    var id: String { url }
    let label: String      // 显示名
    let url: String        // 订阅地址
    let format: SourceFormat
    let regionOnly: Region?  // 该源全部是某地区节点时填（如 Au1rxx 按国家分文件的源），否则 nil
    let note: String       // 备注
}
