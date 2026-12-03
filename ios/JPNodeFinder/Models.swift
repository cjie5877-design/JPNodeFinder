import Foundation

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
    var isJP: Bool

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
    let jpOnly: Bool       // true 表示该源全部是日本节点（按国家分文件的源）
    let note: String       // 备注
}
