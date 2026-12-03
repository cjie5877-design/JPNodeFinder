# 免费日本节点来源实测记录（2026-12-03）

本文件记录 JPNodeFinder 内置订阅源的实测结果。免费节点随时失效，App 每次打开都会重新拉取最新内容。

## 实测结果

| 来源 | 订阅地址 | 节点总数 | 日本节点 | 协议 | 更新频率 |
|---|---|---|---|---|---|
| Au1rxx 日本专区 | `Au1rxx/free-vpn-subscriptions` 的 `output/by-country/v2ray-base64-JP.txt` | 85 | 85（整个文件都是日本） | vless/vmess/ss/hysteria2 | 每天 |
| Au1rxx 全部节点 | 同上 `output/v2ray-base64.txt` | 1677 | 0（名字不带国家标记，需用上面的日本专区文件） | vless/vmess/ss/trojan | 每天 |
| Barabama 合并订阅 | `Barabama/FreeNodes` 的 `nodes/merged.txt` | 1420 | 103（名字带日本标记） | vless/vmess/ss/trojan/hysteria/hysteria2 | 每天 |
| Pawdroid 免费节点 | `Pawdroid/Free-servers` 的 `sub` | 12 | 0 | vless/ss | 6 小时 |
| free-nodes 免费节点 | `free-nodes/v2rayfree` 的 `sub` | 16 | 0 | vless/ss | 每天 |
| snakem982 节点池 | `snakem982/proxypool` 的 `source/v2ray-2.txt` | 62 | 0 | vless/vmess/ss/trojan/hysteria2 | 每天 |
| zhuhaiuk 免费节点 | `zhuhaiuk/free-nodes` 的 `nodes.txt` | 5 | 0 | vless/ss | 每小时 |

合并去重后：约 1114 个唯一节点，其中日本节点约 119 个（实测 2026-12-03）。

## 说明

- 日本节点的判断：名字含「日本/Japan/东京/Tokyo/大阪/Osaka/🇯🇵」等标记，或来源本身就是按国家分的日本专区文件。
- 延迟只能在手机上实测（直连）。沙箱里无法测真延迟：沙箱出口走 HTTP 代理，curl 的 time_connect 测到的是代理本身（实测全是 1ms，假的），所以不在此记录延迟数据。
- 节点去重：同一协议 + 同一服务器 + 同一端口只留一个，优先保留名字带日本标记的。
