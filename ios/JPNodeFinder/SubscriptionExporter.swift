import Foundation

// MARK: - 导出
//
// 两种导出格式：
//   1. 订阅文本：多行节点链接（明文或 base64），小火箭可直接导入
//   2. Clash YAML：完整 Clash 配置文件，可直接导入 Clash / Clash Mi / OpenClash

enum SubscriptionExporter {

    /// 订阅文本：明文多行链接
    static func subscriptionText(nodes: [ProxyNode]) -> String {
        nodes.map { $0.rawLink }.joined(separator: "\n") + "\n"
    }

    /// 订阅文本：base64 编码（标准订阅格式，小火箭/Clash 都认）
    static func subscriptionBase64(nodes: [ProxyNode]) -> String {
        let text = subscriptionText(nodes: nodes)
        return Data(text.utf8).base64EncodedString()
    }

    // MARK: Clash YAML

    /// YAML 双引号字符串转义
    private static func yq(_ s: String) -> String {
        let e = s
            .replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: "\"", with: "\\\"")
            .replacingOccurrences(of: "\n", with: " ")
            .replacingOccurrences(of: "\r", with: " ")
        return "\"\(e)\""
    }

    /// 生成完整 Clash 配置。返回 (yaml, 跳过的节点数)
    /// 跳过的是 Clash 不支持的协议（ssr 等），它们仍在订阅文本里
    static func clashYAML(nodes: [ProxyNode], groupName: String = "JP-FAST") -> (yaml: String, skipped: Int) {
        // 名字去重（Clash 要求 proxy 名字唯一）
        var usedNames: [String: Int] = [:]
        func uniqueName(_ base: String) -> String {
            let clean = base.trimmingCharacters(in: .whitespacesAndNewlines)
            let name = clean.isEmpty ? "node" : clean
            if let n = usedNames[name] {
                usedNames[name] = n + 1
                return "\(name)-\(n + 1)"
            }
            usedNames[name] = 1
            return name
        }

        var proxyLines: [String] = []
        var groupNames: [String] = []
        var skipped = 0

        for node in nodes {
            let name = uniqueName(node.name)
            guard let entry = clashProxyEntry(node: node, name: name) else {
                skipped += 1
                continue
            }
            proxyLines.append(entry)
            groupNames.append(name)
        }

        var out: [String] = []
        out.append("port: 7890")
        out.append("socks-port: 7891")
        out.append("allow-lan: false")
        out.append("mode: rule")
        out.append("log-level: info")
        out.append("ipv6: false")
        out.append("dns:")
        out.append("  enable: true")
        out.append("  ipv6: false")
        out.append("  nameserver:")
        out.append("    - 223.5.5.5")
        out.append("    - 119.29.29.29")
        out.append("  fallback:")
        out.append("    - 8.8.8.8")
        out.append("    - 1.1.1.1")
        out.append("proxies:")
        out.append(contentsOf: proxyLines)
        out.append("proxy-groups:")
        out.append("  - name: \(yq(groupName))")
        out.append("    type: url-test")
        out.append("    url: http://www.gstatic.com/generate_204")
        out.append("    interval: 300")
        out.append("    proxies:")
        for n in groupNames {
            out.append("      - \(yq(n))")
        }
        out.append("rules:")
        out.append("  - GEOIP,CN,DIRECT")
        out.append("  - MATCH,\(groupName)")
        return (out.joined(separator: "\n") + "\n", skipped)
    }

    /// 单个节点转 Clash proxy 条目；不支持的协议返回 nil
    private static func clashProxyEntry(node: ProxyNode, name: String) -> String? {
        let link = node.rawLink
        let scheme = link.components(separatedBy: "://").first?.lowercased() ?? ""
        switch scheme {
        case "vless":
            guard let p = NodeParser.splitURI(link) else { return nil }
            let tls = (p.query["security"] ?? "") == "tls"
            let net = p.query["type"] ?? "tcp"
            let sni = p.query["sni"] ?? p.query["host"] ?? node.server
            var lines: [String] = []
            lines.append("  - name: \(yq(name))")
            lines.append("    type: vless")
            lines.append("    server: \(yq(node.server))")
            lines.append("    port: \(node.port)")
            lines.append("    uuid: \(yq(p.userinfo))")
            lines.append("    tls: \(tls)")
            if tls { lines.append("    servername: \(yq(sni))") }
            if let flow = p.query["flow"], !flow.isEmpty {
                lines.append("    flow: \(yq(flow))")
            }
            lines.append("    network: \(yq(net))")
            if net == "ws" {
                lines.append("    ws-opts:")
                lines.append("      path: \(yq(p.query["path"] ?? "/"))")
                let host = p.query["host"] ?? node.server
                lines.append("      headers:")
                lines.append("        Host: \(yq(host))")
            } else if net == "grpc" {
                lines.append("    grpc-opts:")
                lines.append("      grpc-service-name: \(yq(p.query["serviceName"] ?? ""))")
            }
            return lines.joined(separator: "\n")

        case "vmess":
            guard let f = NodeParser.vmessFields(link) else { return nil }
            let uuid = f["id"] as? String ?? ""
            let aid = (f["aid"] as? Int) ?? Int(f["aid"] as? String ?? "0") ?? 0
            let net = (f["net"] as? String ?? "tcp").lowercased()
            let tls = (f["tls"] as? String ?? "") == "tls"
            let sni = (f["sni"] as? String ?? f["host"] as? String) ?? node.server
            let path = f["path"] as? String ?? "/"
            let host = (f["host"] as? String ?? "").isEmpty ? node.server : (f["host"] as? String ?? node.server)
            var lines: [String] = []
            lines.append("  - name: \(yq(name))")
            lines.append("    type: vmess")
            lines.append("    server: \(yq(node.server))")
            lines.append("    port: \(node.port)")
            lines.append("    uuid: \(yq(uuid))")
            lines.append("    alterId: \(aid)")
            lines.append("    cipher: auto")
            lines.append("    tls: \(tls)")
            if tls { lines.append("    servername: \(yq(sni))") }
            lines.append("    network: \(yq(net))")
            if net == "ws" {
                lines.append("    ws-opts:")
                lines.append("      path: \(yq(path))")
                lines.append("      headers:")
                lines.append("        Host: \(yq(host))")
            }
            return lines.joined(separator: "\n")

        case "trojan":
            guard let p = NodeParser.splitURI(link) else { return nil }
            let net = p.query["type"] ?? "tcp"
            let sni = p.query["sni"] ?? node.server
            var lines: [String] = []
            lines.append("  - name: \(yq(name))")
            lines.append("    type: trojan")
            lines.append("    server: \(yq(node.server))")
            lines.append("    port: \(node.port)")
            lines.append("    password: \(yq(p.userinfo))")
            lines.append("    sni: \(yq(sni))")
            lines.append("    network: \(yq(net))")
            if net == "ws" {
                lines.append("    ws-opts:")
                lines.append("      path: \(yq(p.query["path"] ?? "/"))")
                lines.append("      headers:")
                lines.append("        Host: \(yq(p.query["host"] ?? node.server))")
            }
            return lines.joined(separator: "\n")

        case "ss":
            guard let cred = NodeParser.ssCredentials(link) else { return nil }
            var lines: [String] = []
            lines.append("  - name: \(yq(name))")
            lines.append("    type: ss")
            lines.append("    server: \(yq(node.server))")
            lines.append("    port: \(node.port)")
            lines.append("    cipher: \(yq(cred.method))")
            lines.append("    password: \(yq(cred.password))")
            return lines.joined(separator: "\n")

        case "hysteria2", "hy2":
            guard let p = NodeParser.splitURI(link) else { return nil }
            let sni = p.query["sni"] ?? node.server
            var lines: [String] = []
            lines.append("  - name: \(yq(name))")
            lines.append("    type: hysteria2")
            lines.append("    server: \(yq(node.server))")
            lines.append("    port: \(node.port)")
            lines.append("    password: \(yq(p.userinfo))")
            lines.append("    sni: \(yq(sni))")
            return lines.joined(separator: "\n")

        case "tuic":
            guard let p = NodeParser.splitURI(link) else { return nil }
            let parts = p.userinfo.components(separatedBy: ":")
            let uuid = parts.first ?? ""
            let password = parts.count > 1 ? parts[1...].joined(separator: ":") : ""
            let sni = p.query["sni"] ?? node.server
            var lines: [String] = []
            lines.append("  - name: \(yq(name))")
            lines.append("    type: tuic")
            lines.append("    server: \(yq(node.server))")
            lines.append("    port: \(node.port)")
            lines.append("    uuid: \(yq(uuid))")
            lines.append("    password: \(yq(password))")
            lines.append("    sni: \(yq(sni))")
            return lines.joined(separator: "\n")

        default:
            return nil
        }
    }
}
