# JPNodeFinder（附近节点搜索）

iPhone 应用：从 GitHub 上公开的免费节点订阅里，把**离中国近的地区（日本 / 台湾 / 香港 / 新加坡 / 韩国）**的节点找出来，逐个**实测延迟**，
按延迟从低到高排好，再生成**小火箭（Shadowrocket）和 Clash 都能用**的订阅 / 配置文件。

## 功能

1. **选地区**：下拉菜单选地区——🇯🇵 日本、🇹🇼 台湾、🇭🇰 香港、🇸🇬 新加坡、🇰🇷 韩国，或 🌐 全部。都是离中国近的，延迟低。选过的地区下次打开还记得（默认日本）。
2. **搜节点**：拉取 GitHub 上多个公开免费订阅（见下表），解析 VLESS / VMess / Trojan / SS / SSR / Hysteria / Hysteria2 / TUIC 节点，按所选地区过滤。Au1rxx 有各地区的专区文件（整个文件都是该地区节点），混合订阅则按节点名字自动识别地区。
3. **测速**：在手机上对每个节点做一次真实 TCP 连接，测出延迟（毫秒），按延迟排序。不是假数据。
4. **导出**：
   - 订阅文本（明文或 base64）→ 小火箭可直接导入；
   - Clash 配置文件（.yaml，含自动测速分组：日本 JP-FAST、台湾 TW-FAST、香港 HK-FAST、新加坡 SG-FAST、韩国 KR-FAST）→ Clash / Clash Mi / OpenClash 可直接导入。
5. **自定义订阅**：可以把自己的订阅地址（比如自建 Cloudflare Worker 的 `/sub`）加进来，一起测速排序。

## 节点来源（2026-12-03 实测有效，地区专区 2026-12-04 验过 HTTP 200）

| 来源 | 订阅地址 | 说明 |
|---|---|---|
| Au1rxx 日本专区 | `raw.githubusercontent.com/Au1rxx/free-vpn-subscriptions/main/output/by-country/v2ray-base64-JP.txt` | 整个文件都是日本节点（85 个），每天更新 |
| Au1rxx 台湾专区 | `raw.githubusercontent.com/Au1rxx/free-vpn-subscriptions/main/output/by-country/v2ray-base64-TW.txt` | 整个文件都是台湾节点（31 个），每天更新 |
| Au1rxx 香港专区 | `raw.githubusercontent.com/Au1rxx/free-vpn-subscriptions/main/output/by-country/v2ray-base64-HK.txt` | 整个文件都是香港节点（125 个），每天更新 |
| Au1rxx 新加坡专区 | `raw.githubusercontent.com/Au1rxx/free-vpn-subscriptions/main/output/by-country/v2ray-base64-SG.txt` | 整个文件都是新加坡节点（231 个），每天更新 |
| Au1rxx 韩国专区 | `raw.githubusercontent.com/Au1rxx/free-vpn-subscriptions/main/output/by-country/v2ray-base64-KR.txt` | 整个文件都是韩国节点（42 个），每天更新 |
| Au1rxx 全部节点 | `raw.githubusercontent.com/Au1rxx/free-vpn-subscriptions/main/output/v2ray-base64.txt` | 全量 1600+ 节点，App 自动按名字筛地区 |
| Barabama 合并订阅 | `raw.githubusercontent.com/Barabama/FreeNodes/refs/heads/main/nodes/merged.txt` | 1400+ 节点，每天更新 |
| Pawdroid 免费节点 | `raw.githubusercontent.com/Pawdroid/Free-servers/main/sub` | 20k stars，6 小时更新 |
| free-nodes 免费节点 | `raw.githubusercontent.com/free-nodes/v2rayfree/main/sub` | 15k stars，每日更新 |
| snakem982 节点池 | `raw.githubusercontent.com/snakem982/proxypool/main/source/v2ray-2.txt` | 明文订阅 |
| zhuhaiuk 免费节点 | `raw.githubusercontent.com/zhuhaiuk/free-nodes/main/nodes.txt` | 每小时更新 |

免费节点随时可能失效、变慢，打不开就重新拉取、重新测速换一批。

## 怎么拿到 IPA（没有 Mac 也能编）

本仓库用 **GitHub Actions（苹果免费提供的 macOS 机器）** 编译，不需要你有 Mac。

### 步骤（约 10 分钟）

1. 在 GitHub 上新建一个仓库（名字随便，比如 `JPNodeFinder`，选 Public），把本仓库的全部文件传上去。
   - 网页上传：仓库页面 → Add file → Upload files，把 `ios/`、`.github/`、`README.md` 这些文件拖进去。
2. 点仓库顶部的 **Actions** 标签页 → 左边选 **Build IPA** → 右边点 **Run workflow** → 再点 **Run workflow**。
3. 等 3–5 分钟，任务变绿后，点进去，页面最下方 **Artifacts** 里下载 **JPNodeFinder-ipa**（是个 zip，解压得到 `JPNodeFinder.ipa`）。
4. 也可以直接 push 一次代码到 main 分支，会自动触发编译。

> 编出来的是**未签名 IPA**（CI 里没有你的 Apple ID）。未签名不能直接装，
> 要用下面的方法在你电脑上用你自己的免费 Apple ID 签名后再装。

### 装到手机（侧载）

**用 AltStore（推荐，可自动续签 7 天）：**

1. 电脑装 AltServer，手机装 AltStore（已装好就跳过）。
2. 把 `JPNodeFinder.ipa` 拖到 AltStore 里（或在电脑 AltServer 里选 Install IPA），用你的 Apple ID 签名安装。
3. 手机上打开就能用。

**用 Sideloadly：**

1. 电脑打开 Sideloadly，手机连电脑，选 `JPNodeFinder.ipa`，填 Apple ID，点 Start 安装。
2. 手机上信任证书后打开。

### 本地编译（有 Mac / Xcode 时）

```bash
open ios/JPNodeFinder.xcodeproj
```

选自己的 Team，点 Run 即可。最低 iOS 16.0。

## 使用方法

1. 打开 App，点「1. 获取节点」。
2. 点「2. 测速并排序」，等测完（延迟最低的排最前面）。
3. 导出：
   - **小火箭**：点「分享订阅文件」，在分享菜单里选小火箭；或点「复制订阅」后在小火箭里添加订阅。
   - **Clash**：点「分享 Clash 配置」，把 `.yaml` 文件导入 Clash / Clash Mi。
4. 在小火箭 / Clash 里选延迟最低的节点，打开开关。

## 网页版（不用装 App 也能用）

不想等编译的话，直接用网页版：`web/index.html`（用手机浏览器打开即可）。
功能一样：拉订阅 → 筛日本节点 → 测速 → 生成订阅 / Clash 配置。
注意：浏览器的测速是近似值（受浏览器限制），App 内的测速更准确。

## 技术说明

- 纯 SwiftUI + Foundation + Network，无第三方依赖。
- 测速用 `NWConnection` 直连 `server:port` 做 TCP 握手计时，并发 12 个，超时 5 秒。
- 订阅解析支持 base64 整段订阅和明文订阅；节点协议支持 vless / vmess / trojan / ss / ssr / hysteria / hysteria2 / tuic。
- 不收集任何数据，不上传任何内容，所有操作都在本机完成。
