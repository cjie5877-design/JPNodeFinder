import Foundation

// MARK: - 内置订阅源（2026-12-03 实测有效）
//
// 来源均为 GitHub 上公开的免费节点仓库，App 启动时直接拉取它们的订阅文件。
// 免费节点存活时间短、随时失效，App 每次打开都重新拉取最新内容。

enum NodeSources {

    static let builtIn: [NodeSource] = [
        NodeSource(
            label: "Au1rxx 日本专区",
            url: "https://raw.githubusercontent.com/Au1rxx/free-vpn-subscriptions/main/output/by-country/v2ray-base64-JP.txt",
            format: .base64,
            jpOnly: true,
            note: "按国家分类，整个文件都是日本节点（VLESS/VMess/SS/Hysteria2），每天更新"
        ),
        NodeSource(
            label: "Au1rxx 全部节点",
            url: "https://raw.githubusercontent.com/Au1rxx/free-vpn-subscriptions/main/output/v2ray-base64.txt",
            format: .base64,
            jpOnly: false,
            note: "全量订阅（1600+ 节点），App 自动筛出日本节点"
        ),
        NodeSource(
            label: "Barabama 合并订阅",
            url: "https://raw.githubusercontent.com/Barabama/FreeNodes/refs/heads/main/nodes/merged.txt",
            format: .base64,
            jpOnly: false,
            note: "多家免费节点站合并（1400+ 节点），含 80+ 日本节点，每天更新"
        ),
        NodeSource(
            label: "Pawdroid 免费节点",
            url: "https://raw.githubusercontent.com/Pawdroid/Free-servers/main/sub",
            format: .base64,
            jpOnly: false,
            note: "20k stars 老牌免费订阅，6 小时更新一次"
        ),
        NodeSource(
            label: "free-nodes 免费节点",
            url: "https://raw.githubusercontent.com/free-nodes/v2rayfree/main/sub",
            format: .base64,
            jpOnly: false,
            note: "15k stars 免费订阅，每日更新"
        ),
        NodeSource(
            label: "snakem982 节点池",
            url: "https://raw.githubusercontent.com/snakem982/proxypool/main/source/v2ray-2.txt",
            format: .plain,
            jpOnly: false,
            note: "免费节点池，明文订阅"
        ),
        NodeSource(
            label: "zhuhaiuk 免费节点",
            url: "https://raw.githubusercontent.com/zhuhaiuk/free-nodes/main/nodes.txt",
            format: .plain,
            jpOnly: false,
            note: "每小时更新的免费节点订阅"
        ),
    ]

    /// 判断节点名是否像日本节点（名字里带国家/城市标记）
    static func isJPName(_ name: String) -> Bool {
        let lower = name.lowercased()
        let keywords = [
            "日本", "🇯🇵", "japan", "东京", "tokyo", "大阪", "osaka",
            "名古屋", "nagoya", "京都", "kyoto", "福冈", "fukuoka",
            "札幌", "sapporo", "横滨", "yokohama", "神户", "kobe",
            "冲绳", "okinawa", "仙台", "sendai", "广岛", "hiroshima",
            "jp-", "-jp", "_jp", " jp", "(jp", "[jp",
        ]
        for kw in keywords {
            if lower.contains(kw) { return true }
        }
        return false
    }
}
