import Foundation
import SwiftUI

// MARK: - 界面状态管理

@MainActor
class NodeFinderViewModel: ObservableObject {

    @Published var allNodes: [ProxyNode] = []
    @Published var onlyJP = true
    @Published var isFetching = false
    @Published var isTesting = false
    @Published var fetchLog: [String] = []
    @Published var testDone = 0
    @Published var testTotal = 0
    @Published var sourceCounts: [String: Int] = [:]
    @Published var lastFetchDate: Date?

    /// 用户自己加的订阅地址（换行分隔，存在手机里）
    @AppStorage("customSubURLs") var customURLsText: String = ""

    var customSources: [NodeSource] {
        customURLsText
            .components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { $0.hasPrefix("http") }
            .map {
                NodeSource(label: "自定义订阅", url: $0, format: .base64, jpOnly: false,
                           note: "用户自己添加的订阅")
            }
    }

    var allSources: [NodeSource] { NodeSources.builtIn + customSources }

    /// 当前要显示 / 导出的节点（按开关过滤 + 按延迟排序）
    var visibleNodes: [ProxyNode] {
        let list = onlyJP ? allNodes.filter { $0.isJP } : allNodes
        return LatencyTester.sortByLatency(list)
    }

    var reachableCount: Int {
        visibleNodes.filter { ($0.latencyMs ?? -1) >= 0 }.count
    }

    // MARK: 拉取订阅

    func fetchAll() async {
        guard !isFetching else { return }
        isFetching = true
        fetchLog = []
        sourceCounts = [:]
        defer { isFetching = false }

        var parsedLists: [[ProxyNode]] = []
        await withTaskGroup(of: (String, [ProxyNode]).self) { group in
            for src in allSources {
                group.addTask {
                    let nodes = await self.fetchOne(src)
                    return (src.label, nodes)
                }
            }
            for await (label, nodes) in group {
                sourceCounts[label] = nodes.count
                if !nodes.isEmpty { parsedLists.append(nodes) }
                fetchLog.append("\(label)：\(nodes.count) 个节点")
            }
        }

        var merged = NodeParser.mergeAndDedupe(parsedLists)
        // 重新按名字判断一次日本节点（合并后去重可能丢了 jpOnly 的标记）
        for i in merged.indices {
            if NodeSources.isJPName(merged[i].name) { merged[i].isJP = true }
        }
        allNodes = merged
        lastFetchDate = Date()
        fetchLog.append("共 \(merged.count) 个节点，其中日本 \(merged.filter { $0.isJP }.count) 个")
    }

    private func fetchOne(_ src: NodeSource) async -> [ProxyNode] {
        guard let url = URL(string: src.url) else { return [] }
        var request = URLRequest(url: url)
        request.timeoutInterval = 30
        request.setValue("JPNodeFinder/1.0", forHTTPHeaderField: "User-Agent")
        do {
            let (data, _) = try await URLSession.shared.data(for: request)
            guard let text = String(data: data, encoding: .utf8) else { return [] }
            return NodeParser.parseSubscription(text, source: src)
        } catch {
            return []
        }
    }

    // MARK: 测速

    func testVisible() async {
        let targets = visibleNodes
        guard !targets.isEmpty, !isTesting else { return }
        isTesting = true
        testDone = 0
        testTotal = targets.count
        defer { isTesting = false }

        let tested = await LatencyTester.testAll(targets, progress: { done, total in
            Task { @MainActor in
                self.testDone = done
                self.testTotal = total
            }
        })
        // 把测速结果写回 allNodes（按 id 匹配）
        var byId: [UUID: Int] = [:]
        for (i, n) in allNodes.enumerated() { byId[n.id] = i }
        for n in tested {
            if let i = byId[n.id] { allNodes[i].latencyMs = n.latencyMs }
        }
    }

    // MARK: 导出

    /// 导出用的节点：已测速的优先，未测速的也照常导出
    func exportNodes() -> [ProxyNode] {
        visibleNodes
    }

    func subscriptionPlain() -> String {
        SubscriptionExporter.subscriptionText(nodes: exportNodes())
    }

    func subscriptionBase64() -> String {
        SubscriptionExporter.subscriptionBase64(nodes: exportNodes())
    }

    func clashYAML() -> (yaml: String, skipped: Int) {
        SubscriptionExporter.clashYAML(nodes: exportNodes())
    }
}
