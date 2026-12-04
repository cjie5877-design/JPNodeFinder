import Foundation

// MARK: - 订阅解析
//
// 支持的订阅格式：
//   1. 整段 base64（解码后是多行链接）—— 大多数免费订阅都是这种
//   2. 明文多行链接
// 支持的节点协议：vless / vmess / trojan / ss / ssr / hysteria / hysteria2(hy2) / tuic

enum NodeParser {

    // MARK: base64 工具

    /// 兼容标准 base64 与 URL 安全 base64，自动补齐 "="
    static func base64Decode(_ s: String) -> Data? {
        var t = s.trimmingCharacters(in: .whitespacesAndNewlines)
        t = t.replacingOccurrences(of: "-", with: "+")
             .replacingOccurrences(of: "_", with: "/")
        let pad = (4 - t.count % 4) % 4
        if pad > 0 { t += String(repeating: "=", count: pad) }
        return Data(base64Encoded: t)
    }

    static func base64DecodeString(_ s: String) -> String? {
        guard let d = base64Decode(s) else { return nil }
        return String(data: d, encoding: .utf8)
    }

    /// 把订阅文件内容还原成明文多行链接
    static func decodeSubscription(_ text: String) -> String {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return "" }
        // 已经是明文链接 / YAML，直接返回
        if trimmed.contains("://") || trimmed.hasPrefix("proxies:") {
            return trimmed
        }
        // 否则当作一整段 base64 尝试解码
        if let decoded = base64DecodeString(trimmed), decoded.contains("://") {
            return decoded
        }
        return trimmed
    }

    // MARK: 入口

    /// 解析一个订阅源，返回节点列表（已按来源标记地区）
    static func parseSubscription(_ text: String, source: NodeSource) -> [ProxyNode] {
        let plain = decodeSubscription(text)
        var nodes: [ProxyNode] = []
        for rawLine in plain.components(separatedBy: .newlines) {
            let line = rawLine.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !line.isEmpty, line.contains("://") else { continue }
            if let node = parseLink(line, source: source.label, regionOnly: source.regionOnly) {
                nodes.append(node)
            }
        }
        return nodes
    }

    /// 多个源合并 + 去重（同一协议+服务器+端口只留一个，优先保留能认出地区的）
    static func mergeAndDedupe(_ lists: [[ProxyNode]]) -> [ProxyNode] {
        var best: [String: ProxyNode] = [:]
        for list in lists {
            for node in list {
                if let old = best[node.dedupKey] {
                    if old.region == .unknown && node.region != .unknown { best[node.dedupKey] = node }
                } else {
                    best[node.dedupKey] = node
                }
            }
        }
        return Array(best.values)
    }

    // MARK: 单条链接解析

    static func parseLink(_ line: String, source: String, regionOnly: Region?) -> ProxyNode? {
        guard let schemeEnd = line.range(of: "://") else { return nil }
        let scheme = String(line[..<schemeEnd.lowerBound]).lowercased()
        switch scheme {
        case "vless", "trojan", "hysteria2", "hy2", "hysteria", "tuic":
            return parseURIStyle(line, scheme: scheme, source: source, regionOnly: regionOnly)
        case "vmess":
            return parseVMess(line, source: source, regionOnly: regionOnly)
        case "ss":
            return parseSS(line, source: source, regionOnly: regionOnly)
        case "ssr":
            return parseSSR(line, source: source, regionOnly: regionOnly)
        default:
            return nil
        }
    }

    // MARK: URI 式链接（vless/trojan/hysteria2/tuic）

    /// 供导出器（Clash YAML 生成）复用的链接拆解结果
    struct URIParts {
        var userinfo: String
        var host: String
        var port: Int
        var query: [String: String]
        var name: String
    }

    /// 手工拆链接：scheme://[userinfo@]host:port[?query][#name]
    static func splitURI(_ line: String) -> URIParts? {
        guard let schemeEnd = line.range(of: "://") else { return nil }
        var rest = String(line[schemeEnd.upperBound...])

        // #name
        var name = ""
        if let hashIdx = rest.firstIndex(of: "#") {
            name = String(rest[rest.index(after: hashIdx)...])
            rest = String(rest[..<hashIdx])
            name = name.removingPercentEncoding ?? name
        }

        // ?query
        var query: [String: String] = [:]
        if let qIdx = rest.firstIndex(of: "?") {
            let q = String(rest[rest.index(after: qIdx)...])
            rest = String(rest[..<qIdx])
            for pair in q.components(separatedBy: "&") {
                let kv = pair.components(separatedBy: "=")
                if kv.count == 2 {
                    let k = kv[0].removingPercentEncoding ?? kv[0]
                    let v = kv[1].removingPercentEncoding ?? kv[1]
                    query[k] = v
                }
            }
        }

        // userinfo@host:port
        var userinfo = ""
        if let atIdx = rest.lastIndex(of: "@") {
            userinfo = String(rest[..<atIdx])
            rest = String(rest[rest.index(after: atIdx)...])
        }

        // host:port（host 可能是 [ipv6] 或域名或 ipv4）
        var host = rest
        var port = 443
        if host.hasPrefix("[") {
            if let close = host.firstIndex(of: "]") {
                let after = host[host.index(after: close)...]
                host = String(host[host.index(after: host.startIndex)..<close])
                if after.hasPrefix(":") {
                    port = Int(after.dropFirst()) ?? 443
                }
            }
        } else if let colonIdx = host.lastIndex(of: ":") {
            let p = String(host[host.index(after: colonIdx)...])
            if let n = Int(p) {
                port = n
                host = String(host[..<colonIdx])
            }
        }
        host = host.trimmingCharacters(in: CharacterSet(charactersIn: "[]"))
        guard !host.isEmpty else { return nil }
        return URIParts(userinfo: userinfo, host: host, port: port, query: query, name: name)
    }

    private static func parseURIStyle(_ line: String, scheme: String, source: String, regionOnly: Region?) -> ProxyNode? {
        guard let p = splitURI(line) else { return nil }
        let proto = scheme == "hy2" ? "hysteria2" : scheme
        let displayName = p.name.isEmpty ? "\(proto.uppercased())-\(p.host)" : p.name
        let region = regionOnly ?? NodeSources.detectRegion(displayName)
        return ProxyNode(
            name: displayName, proto: proto, server: p.host, port: p.port,
            rawLink: line, source: source, latencyMs: nil, region: region
        )
    }

    // MARK: VMess（vmess://base64(JSON)）

    private static func parseVMess(_ line: String, source: String, regionOnly: Region?) -> ProxyNode? {
        let payload = String(line.dropFirst("vmess://".count))
        let b64 = payload.components(separatedBy: "#").first ?? payload
        guard let jsonData = base64Decode(b64),
              let obj = try? JSONSerialization.jsonObject(with: jsonData) as? [String: Any] else {
            return nil
        }
        guard let host = obj["add"] as? String, !host.isEmpty else { return nil }
        let port: Int
        if let n = obj["port"] as? Int { port = n }
        else if let s = obj["port"] as? String, let n = Int(s) { port = n }
        else { return nil }
        let name = (obj["ps"] as? String ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let displayName = name.isEmpty ? "VMess-\(host)" : name
        let region = regionOnly ?? NodeSources.detectRegion(displayName)
        return ProxyNode(
            name: displayName, proto: "vmess", server: host, port: port,
            rawLink: line, source: source, latencyMs: nil, region: region
        )
    }

    // MARK: Shadowsocks

    private static func parseSS(_ line: String, source: String, regionOnly: Region?) -> ProxyNode? {
        var rest = String(line.dropFirst("ss://".count))
        var name = ""
        if let hashIdx = rest.firstIndex(of: "#") {
            name = String(rest[rest.index(after: hashIdx)...])
            rest = String(rest[..<hashIdx])
            name = name.removingPercentEncoding ?? name
        }
        // 形式 A：ss://base64(method:password@host:port)
        // 形式 B：ss://base64(method:password)@host:port
        // 形式 C：ss://method:password@host:port（明文）
        var hostPort = ""
        if let atIdx = rest.lastIndex(of: "@") {
            // 形式 B 或 C：@ 后面就是 host:port
            hostPort = String(rest[rest.index(after: atIdx)...])
        } else {
            // 形式 A：整段是 base64(method:password@host:port)
            if let decoded = base64DecodeString(rest), let at = decoded.lastIndex(of: "@") {
                hostPort = String(decoded[decoded.index(after: at)...])
            } else {
                return nil
            }
        }
        guard let colonIdx = hostPort.lastIndex(of: ":") else { return nil }
        let host = String(hostPort[..<colonIdx]).trimmingCharacters(in: CharacterSet(charactersIn: "[]"))
        guard let port = Int(hostPort[hostPort.index(after: colonIdx)...]), !host.isEmpty else { return nil }
        let displayName = name.isEmpty ? "SS-\(host)" : name
        let region = regionOnly ?? NodeSources.detectRegion(displayName)
        return ProxyNode(
            name: displayName, proto: "ss", server: host, port: port,
            rawLink: line, source: source, latencyMs: nil, region: region
        )
    }

    // MARK: SSR（ssr://base64(server:port:proto:method:obfs:base64pass/?remarks=..)）

    private static func parseSSR(_ line: String, source: String, regionOnly: Region?) -> ProxyNode? {
        let payload = String(line.dropFirst("ssr://".count))
        guard let decoded = base64DecodeString(payload) else { return nil }
        let main = decoded.components(separatedBy: "/?").first ?? decoded
        let parts = main.components(separatedBy: ":")
        guard parts.count >= 6 else { return nil }
        let host = parts[0]
        guard let port = Int(parts[1]), !host.isEmpty else { return nil }
        var name = ""
        // remarks 参数是 base64 的名字
        if let q = decoded.components(separatedBy: "/?").last,
           let remRange = q.range(of: "remarks=") {
            let remB64 = String(q[remRange.upperBound...]).components(separatedBy: "&").first ?? ""
            if let n = base64DecodeString(remB64), !n.isEmpty { name = n }
        }
        let displayName = name.isEmpty ? "SSR-\(host)" : name
        let region = regionOnly ?? NodeSources.detectRegion(displayName)
        return ProxyNode(
            name: displayName, proto: "ssr", server: host, port: port,
            rawLink: line, source: source, latencyMs: nil, region: region
        )
    }

    // MARK: 供导出器使用的字段解析

    /// vmess 链接解码后的 JSON 字典（Clash 导出用）
    static func vmessFields(_ line: String) -> [String: Any]? {
        let payload = String(line.dropFirst("vmess://".count))
        let b64 = payload.components(separatedBy: "#").first ?? payload
        guard let jsonData = base64Decode(b64),
              let obj = try? JSONSerialization.jsonObject(with: jsonData) as? [String: Any] else {
            return nil
        }
        return obj
    }

    /// ss 链接的加密方式与密码（Clash 导出用）
    static func ssCredentials(_ line: String) -> (method: String, password: String)? {
        var rest = String(line.dropFirst("ss://".count))
        if let hashIdx = rest.firstIndex(of: "#") {
            rest = String(rest[..<hashIdx])
        }
        // 形式 A：整段 base64(method:password@host:port)
        if !rest.contains("@") {
            if let decoded = base64DecodeString(rest),
               let at = decoded.lastIndex(of: "@") {
                let cred = String(decoded[..<at])
                let kv = cred.components(separatedBy: ":")
                if kv.count >= 2 {
                    return (kv[0], kv[1...].joined(separator: ":"))
                }
            }
            return nil
        }
        // 形式 B：base64(method:password)@host:port
        // 形式 C：method:password@host:port（明文）
        let left = String(rest[..<rest.lastIndex(of: "@")!])
        if let decoded = base64DecodeString(left) {
            let kv = decoded.components(separatedBy: ":")
            if kv.count >= 2 {
                return (kv[0], kv[1...].joined(separator: ":"))
            }
        }
        let kv = left.components(separatedBy: ":")
        if kv.count >= 2 {
            return (kv[0], kv[1...].joined(separator: ":"))
        }
        return nil
    }
}
