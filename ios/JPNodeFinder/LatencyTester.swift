import Foundation
import Network

// MARK: - 延迟实测
//
// 对每个节点做一次真实 TCP 连接（连 server:port），从发起连接到连通的时间就是延迟。
// 这是在手机上直接测的真实延迟，不是假数据。连不上 / 超时记为不通。
// 原理和 Clash / 小火箭的测速一样：TCP 能通，节点就能用；延迟越低越快。

enum LatencyTester {

    /// 测单个节点，返回毫秒；-1 表示不通
    static func testOne(_ node: ProxyNode, timeout: TimeInterval = 5) async -> Int {
        await withCheckedContinuation { (cont: CheckedContinuation<Int, Never>) in
            let host = NWEndpoint.Host(node.server)
            guard let port = NWEndpoint.Port(rawValue: UInt16(clamping: node.port)) else {
                cont.resume(returning: -1)
                return
            }
            let conn = NWConnection(host: host, port: port, using: .tcp)
            let start = Date()
            var finished = false
            let queue = DispatchQueue(label: "jpnodefinder.latency")

            func finish(_ ms: Int) {
                if finished { return }
                finished = true
                conn.cancel()
                cont.resume(returning: ms)
            }

            conn.stateUpdateHandler = { state in
                switch state {
                case .ready:
                    let ms = Int(Date().timeIntervalSince(start) * 1000)
                    finish(max(ms, 1))
                case .failed(_), .cancelled:
                    finish(-1)
                default:
                    break
                }
            }
            conn.start(queue: queue)
            queue.asyncAfter(deadline: .now() + timeout) {
                finish(-1)
            }
        }
    }

    /// 批量测速：每批 12 个并发，进度回调返回 (已完成数, 总数)
    static func testAll(
        _ nodes: [ProxyNode],
        batchSize: Int = 12,
        timeout: TimeInterval = 5,
        progress: @escaping (Int, Int) -> Void
    ) async -> [ProxyNode] {
        var result = nodes
        var done = 0
        let total = nodes.count
        var startIndex = 0
        while startIndex < total {
            let endIndex = min(startIndex + batchSize, total)
            let batch = Array(startIndex..<endIndex)
            await withTaskGroup(of: (Int, Int).self) { group in
                for i in batch {
                    group.addTask {
                        let ms = await testOne(nodes[i], timeout: timeout)
                        return (i, ms)
                    }
                }
                for await (i, ms) in group {
                    result[i].latencyMs = ms
                    done += 1
                    progress(done, total)
                }
            }
            startIndex = endIndex
        }
        return result
    }

    /// 按延迟排序：能通的在前（从低到高），不通的在后，未测的最后
    static func sortByLatency(_ nodes: [ProxyNode]) -> [ProxyNode] {
        nodes.sorted { a, b in
            let la = a.latencyMs ?? Int.max
            let lb = b.latencyMs ?? Int.max
            let ka = la < 0 ? Int.max - 1 : la
            let kb = lb < 0 ? Int.max - 1 : lb
            if ka != kb { return ka < kb }
            return a.name < b.name
        }
    }
}
