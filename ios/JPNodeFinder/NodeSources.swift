import Foundation

// MARK: - 内置订阅源（2026-12-03 实测有效，地区源 2026-12-04 验过 HTTP 200）
//
// 来源均为 GitHub 上公开的免费节点仓库，App 启动时直接拉取它们的订阅文件。
// 免费节点存活时间短、随时失效，App 每次打开都重新拉取最新内容。
// Au1rxx 按国家分文件：JP / TW / HK / SG / KR 各一个专区文件，整个文件都是该地区节点。

enum NodeSources {

    static let builtIn: [NodeSource] = [
        NodeSource(
            label: "Au1rxx 日本专区",
            url: "https://raw.githubusercontent.com/Au1rxx/free-vpn-subscriptions/main/output/by-country/v2ray-base64-JP.txt",
            format: .base64,
            regionOnly: .japan,
            note: "按国家分类，整个文件都是日本节点（VLESS/VMess/SS/Hysteria2），每天更新"
        ),
        NodeSource(
            label: "Au1rxx 台湾专区",
            url: "https://raw.githubusercontent.com/Au1rxx/free-vpn-subscriptions/main/output/by-country/v2ray-base64-TW.txt",
            format: .base64,
            regionOnly: .taiwan,
            note: "按国家分类，整个文件都是台湾节点，每天更新"
        ),
        NodeSource(
            label: "Au1rxx 香港专区",
            url: "https://raw.githubusercontent.com/Au1rxx/free-vpn-subscriptions/main/output/by-country/v2ray-base64-HK.txt",
            format: .base64,
            regionOnly: .hongKong,
            note: "按国家分类，整个文件都是香港节点，每天更新"
        ),
        NodeSource(
            label: "Au1rxx 新加坡专区",
            url: "https://raw.githubusercontent.com/Au1rxx/free-vpn-subscriptions/main/output/by-country/v2ray-base64-SG.txt",
            format: .base64,
            regionOnly: .singapore,
            note: "按国家分类，整个文件都是新加坡节点，每天更新"
        ),
        NodeSource(
            label: "Au1rxx 韩国专区",
            url: "https://raw.githubusercontent.com/Au1rxx/free-vpn-subscriptions/main/output/by-country/v2ray-base64-KR.txt",
            format: .base64,
            regionOnly: .korea,
            note: "按国家分类，整个文件都是韩国节点，每天更新"
        ),
        NodeSource(
            label: "Au1rxx 全部节点",
            url: "https://raw.githubusercontent.com/Au1rxx/free-vpn-subscriptions/main/output/v2ray-base64.txt",
            format: .base64,
            regionOnly: nil,
            note: "全量订阅（1600+ 节点），App 自动按名字筛地区"
        ),
        NodeSource(
            label: "Barabama 合并订阅",
            url: "https://raw.githubusercontent.com/Barabama/FreeNodes/refs/heads/main/nodes/merged.txt",
            format: .base64,
            regionOnly: nil,
            note: "多家免费节点站合并（1400+ 节点），每天更新"
        ),
        NodeSource(
            label: "Pawdroid 免费节点",
            url: "https://raw.githubusercontent.com/Pawdroid/Free-servers/main/sub",
            format: .base64,
            regionOnly: nil,
            note: "20k stars 老牌免费订阅，6 小时更新一次"
        ),
        NodeSource(
            label: "free-nodes 免费节点",
            url: "https://raw.githubusercontent.com/free-nodes/v2rayfree/main/sub",
            format: .base64,
            regionOnly: nil,
            note: "15k stars 免费订阅，每日更新"
        ),
        NodeSource(
            label: "snakem982 节点池",
            url: "https://raw.githubusercontent.com/snakem982/proxypool/main/source/v2ray-2.txt",
            format: .plain,
            regionOnly: nil,
            note: "免费节点池，明文订阅"
        ),
        NodeSource(
            label: "zhuhaiuk 免费节点",
            url: "https://raw.githubusercontent.com/zhuhaiuk/free-nodes/main/nodes.txt",
            format: .plain,
            regionOnly: nil,
            note: "每小时更新的免费节点订阅"
        ),
    ]

    /// 按名字判断节点属于哪个地区（名字里带国家/城市标记）。
    /// 认不出来返回 .unknown，这类节点只在选“全部”时显示。
    static func detectRegion(_ name: String) -> Region {
        let lower = name.lowercased()
        if matches(lower, keywords: [
            "日本", "🇯🇵", "japan", "东京", "tokyo", "大阪", "osaka",
            "名古屋", "nagoya", "京都", "kyoto", "福冈", "fukuoka",
            "札幌", "sapporo", "横滨", "yokohama", "神户", "kobe",
            "冲绳", "okinawa", "仙台", "sendai", "广岛", "hiroshima",
            "jp-", "-jp", "_jp", " jp", "(jp", "[jp",
        ]) { return .japan }
        if matches(lower, keywords: [
            "台湾", "🇹🇼", "taiwan", "台北", "taipei", "台中", "taichung",
            "高雄", "kaohsiung", "台南", "tainan",
            "tw-", "-tw", "_tw", " tw", "(tw", "[tw",
        ]) { return .taiwan }
        if matches(lower, keywords: [
            "香港", "🇭🇰", "hongkong", "hong kong",
            "hk-", "-hk", "_hk", " hk", "(hk", "[hk",
        ]) { return .hongKong }
        if matches(lower, keywords: [
            "新加坡", "🇸🇬", "singapore",
            "sg-", "-sg", "_sg", " sg", "(sg", "[sg",
        ]) { return .singapore }
        if matches(lower, keywords: [
            "韩国", "🇰🇷", "korea", "首尔", "seoul", "釜山", "busan",
            "kr-", "-kr", "_kr", " kr", "(kr", "[kr",
        ]) { return .korea }
        return .unknown
    }

    private static func matches(_ lower: String, keywords: [String]) -> Bool {
        for kw in keywords {
            if lower.contains(kw) { return true }
        }
        return false
    }
}
