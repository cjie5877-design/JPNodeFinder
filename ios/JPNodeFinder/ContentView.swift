import SwiftUI
import UIKit

// MARK: - 分享面板

struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]
    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }
    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

// MARK: - 主界面

struct ContentView: View {
    @StateObject private var vm = NodeFinderViewModel()
    @State private var shareItems: [Any] = []
    @State private var showShare = false
    @State private var showHelp = false
    @State private var showAddSource = false
    @State private var newSourceURL = ""
    @State private var toast = ""
    @State private var showToast = false

    var body: some View {
        NavigationStack {
            List {
                statusSection
                actionsSection
                sourcesSection
                exportSection
                nodesSection
            }
            .navigationTitle("节点搜索")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("使用说明") { showHelp = true }
                }
            }
            .sheet(isPresented: $showShare) {
                ShareSheet(items: shareItems)
            }
            .sheet(isPresented: $showHelp) {
                HelpView()
            }
            .sheet(isPresented: $showAddSource) {
                addSourceSheet
            }
            .alert("已复制", isPresented: $showToast) {
                Button("好", role: .cancel) {}
            } message: {
                Text(toast)
            }
        }
    }

    // MARK: 状态

    private var statusSection: some View {
        Section {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("节点总数：\(vm.allNodes.count)")
                    Text("\(vm.selectedRegion.displayName)节点：\(vm.visibleNodes.count)")
                    Text("测速可用：\(vm.reachableCount)")
                    if let date = vm.lastFetchDate {
                        Text("更新于 \(date.formatted(date: .abbreviated, time: .shortened))")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
                Spacer()
                if vm.isFetching || vm.isTesting {
                    ProgressView()
                }
            }
            if !vm.fetchLog.isEmpty {
                ForEach(vm.fetchLog, id: \.self) { line in
                    Text(line).font(.caption).foregroundColor(.secondary)
                }
            }
        } header: {
            Text("状态")
        }
    }

    // MARK: 操作

    private var actionsSection: some View {
        Section {
            Button {
                Task { await vm.fetchAll() }
            } label: {
                Label(vm.isFetching ? "正在拉取订阅…" : "1. 获取节点", systemImage: "arrow.down.circle")
            }
            .disabled(vm.isFetching || vm.isTesting)

            Button {
                Task { await vm.testVisible() }
            } label: {
                Label(vm.isTesting ? "测速中 \(vm.testDone)/\(vm.testTotal)" : "2. 测速并排序", systemImage: "speedometer")
            }
            .disabled(vm.allNodes.isEmpty || vm.isFetching || vm.isTesting)

            if vm.isTesting {
                ProgressView(value: Double(vm.testDone), total: Double(max(vm.testTotal, 1)))
            }

            Picker("地区", selection: $vm.selectedRegion) {
                ForEach(Region.pickerCases) { region in
                    Text(region.displayName).tag(region)
                }
            }
            .pickerStyle(.menu)
        } header: {
            Text("操作")
        } footer: {
            Text("先选地区（日本 / 台湾 / 香港 / 新加坡 / 韩国，都是离中国近的，延迟低），再点「获取节点」拉取 GitHub 免费订阅，然后点「测速并排序」实测每个节点的延迟，延迟最低的排在最前面。选「全部」会显示所有地区的节点。")
        }
    }

    // MARK: 来源

    private var sourcesSection: some View {
        Section {
            ForEach(vm.allSources) { src in
                VStack(alignment: .leading, spacing: 2) {
                    HStack {
                        Text(src.label)
                        Spacer()
                        if let n = vm.sourceCounts[src.label] {
                            Text("\(n) 个").foregroundColor(.secondary)
                        }
                    }
                    Text(src.note).font(.caption).foregroundColor(.secondary)
                }
            }
            Button {
                newSourceURL = ""
                showAddSource = true
            } label: {
                Label("添加自己的订阅地址", systemImage: "plus.circle")
            }
        } header: {
            Text("节点来源（GitHub 免费订阅）")
        }
    }

    private var addSourceSheet: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("https://…/sub", text: $newSourceURL)
                        .autocapitalization(.none)
                        .disableAutocorrection(true)
                    Text("可以把你自己的订阅链接（比如 Cloudflare Worker 的 /sub）加进来，一起测速排序。")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                Section {
                    Button("添加") {
                        let url = newSourceURL.trimmingCharacters(in: .whitespacesAndNewlines)
                        guard url.hasPrefix("http") else { return }
                        var lines = vm.customURLsText.components(separatedBy: .newlines)
                        if !lines.contains(url) { lines.append(url) }
                        vm.customURLsText = lines.filter { !$0.isEmpty }.joined(separator: "\n")
                        showAddSource = false
                    }
                    .disabled(!newSourceURL.trimmingCharacters(in: .whitespaces).hasPrefix("http"))
                }
            }
            .navigationTitle("添加订阅")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { showAddSource = false }
                }
            }
        }
    }

    // MARK: 导出

    private var exportSection: some View {
        Section {
            Button {
                copyToClipboard(vm.subscriptionBase64(), message: "订阅内容（base64）已复制，去小火箭添加订阅时粘贴")
            } label: {
                Label("复制订阅（base64）", systemImage: "doc.on.doc")
            }
            .disabled(vm.visibleNodes.isEmpty)

            Button {
                shareFile(content: vm.subscriptionPlain(), filename: "\(vm.selectedRegion.code)-nodes-sub.txt")
            } label: {
                Label("分享订阅文件（.txt）", systemImage: "square.and.arrow.up")
            }
            .disabled(vm.visibleNodes.isEmpty)

            Button {
                let (yaml, skipped) = vm.clashYAML()
                if skipped > 0 {
                    toast = "已生成 Clash 配置，\(skipped) 个 Clash 不支持的节点已跳过（仍在订阅文件里）"
                    showToast = true
                }
                shareFile(content: yaml, filename: "\(vm.selectedRegion.code)-nodes-clash.yaml")
            } label: {
                Label("分享 Clash 配置（.yaml）", systemImage: "square.and.arrow.up")
            }
            .disabled(vm.visibleNodes.isEmpty)

            Button {
                let (yaml, _) = vm.clashYAML()
                copyToClipboard(yaml, message: "Clash 配置已复制")
            } label: {
                Label("复制 Clash 配置", systemImage: "doc.on.doc")
            }
            .disabled(vm.visibleNodes.isEmpty)
        } header: {
            Text("导出（给小火箭 / Clash 用）")
        } footer: {
            Text("小火箭：用「分享订阅文件」在分享菜单里选小火箭，或把订阅内容复制后在小火箭里添加订阅。Clash：用「分享 Clash 配置」把 .yaml 文件导入 Clash / Clash Mi。详细步骤见「使用说明」。")
        }
    }

    // MARK: 节点列表

    private var nodesSection: some View {
        Section {
            if vm.visibleNodes.isEmpty {
                Text("还没有节点。点「获取节点」开始搜索。")
                    .foregroundColor(.secondary)
            } else {
                ForEach(vm.visibleNodes.prefix(200)) { node in
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(node.name).lineLimit(1)
                            Text("\(node.proto.uppercased()) · \(node.server):\(node.port)")
                                .font(.caption)
                                .foregroundColor(.secondary)
                            Text("来源：\(node.source)")
                                .font(.caption2)
                                .foregroundColor(.secondary)
                        }
                        Spacer()
                        Text(node.latencyText)
                            .font(.subheadline)
                            .bold()
                            .foregroundColor(latencyColor(node.latencyMs))
                    }
                }
                if vm.visibleNodes.count > 200 {
                    Text("只显示前 200 个，导出时会包含全部 \(vm.visibleNodes.count) 个。")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
        } header: {
            Text("节点（按延迟排序）")
        }
    }

    private func latencyColor(_ ms: Int?) -> Color {
        guard let ms = ms else { return .secondary }
        if ms < 0 { return .red }
        if ms < 150 { return .green }
        if ms < 400 { return .orange }
        return .red
    }

    // MARK: 复制 / 分享

    private func copyToClipboard(_ text: String, message: String) {
        UIPasteboard.general.string = text
        toast = message
        showToast = true
    }

    private func shareFile(content: String, filename: String) {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(filename)
        do {
            try content.write(to: url, atomically: true, encoding: .utf8)
            shareItems = [url]
            showShare = true
        } catch {
            toast = "保存文件失败：\(error.localizedDescription)"
            showToast = true
        }
    }
}

// MARK: - 使用说明

struct HelpView: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section("这个 App 是干嘛的") {
                    Text("从 GitHub 上公开的免费节点订阅里，把离中国近的地区（日本、台湾、香港、新加坡、韩国）的节点找出来，逐个实测延迟，按延迟从低到高排好，再生成小火箭和 Clash 都能用的订阅 / 配置文件。")
                }
                Section("小火箭（Shadowrocket）怎么导入") {
                    Text("方法一（推荐）：点「分享订阅文件」，在分享菜单里选「小火箭」，会自动导入全部节点。")
                    Text("方法二：点「复制订阅」，打开小火箭 → 右上角 ＋ → 类型选「Subscribe」→ 把订阅内容粘贴到 URL 栏 → 保存。")
                    Text("导入后在小火箭里点「测速」，选延迟最低的节点，打开开关就能用。")
                }
                Section("Clash / Clash Mi 怎么导入") {
                    Text("点「分享 Clash 配置」，把配置文件保存到手机，再在 Clash 里导入。")
                    Text("配置里已经有一个自动测速选最快的分组（日本是 JP-FAST，台湾是 TW-FAST，香港是 HK-FAST，新加坡是 SG-FAST，韩国是 KR-FAST），打开 Clash 开关就能用。")
                }
                Section("注意") {
                    Text("免费节点是别人分享的，随时可能失效、变慢。今天能用的节点，明天可能就不能用了。打不开就重新点「获取节点」和「测速」，换一批。")
                    Text("测速是在你手机上直接测的，延迟是真实的。")
                    Text("节点来源全部是 GitHub 公开免费订阅，不含任何付费内容。")
                }
            }
            .navigationTitle("使用说明")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完成") { dismiss() }
                }
            }
        }
    }
}
