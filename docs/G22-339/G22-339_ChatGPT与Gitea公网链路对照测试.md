# G22-339 ChatGPT 与 Gitea 公网访问链路对照测试

- 任务：G22-339，只读对照测试
- 执行：豆包 · DESKTOP-IAI62H7 · 2026-12-24 22:50 前后
- 基线：远端 `main` = `ba44cacf363c8740319f87f17bc2cc61fd7e7165`（G22-338 已推送）
- 边界遵守：未改 DNS、未改防火墙、未改端口映射、未改 Gitea 配置、未开新端口、未重启服务、未提供任何账号或 Token、仓库仍为 public。

## 0. 结论先说

**网络层面没有任何东西阻止外部读取仓库**：本次用了两个相互独立的出口——① 家宽内网本机；② 豆包云端抓取服务（位于家宽之外），两个出口对 `http://117.39.34.62:3000` 与 `http://343499.xyz:3000` 四大类资源全部 **200**。

**ChatGPT 读不到，卡的是"地址形态"而不是"能不能通"**，一共四处：

| # | 障碍 | 证据等级 | 说明 |
| --- | --- | --- | --- |
| 1 | `git.343499.xyz` 的 A 记录指向 `117.39.38.125`（旧 IP） | **E1 实测** | 该地址 3000 端口"积极拒绝"，443/80 超时；`http://git.343499.xyz:3000/...` 直接连不上 |
| 2 | 443 端口是 iKuai 管理界面，没有 Gitea 反代 | **E1 实测** | `https://343499.xyz/wenwen/g22-ops.git/info/refs` → **302 `/login`**；443 证书 `CN=ikuai.work`。任何 `https://` 地址都到不了仓库 |
| 3 | Gitea 的 `ROOT_URL` 是内网 `http://192.168.1.2:3000`，API 返回的链接全是内网地址 | **E1 实测** | `GET /api/v1/repos/wenwen/g22-ops` 的 `url`/`languages_url` 是 `192.168.1.2:3000`；`commits` 接口的 `html_url`/`url` 也是内网。ChatGPT 顺着这些链接走会掉进不可达的内网 |
| 4 | 仓库只有明文 HTTP + 非标端口 3000，没有 HTTPS | **E1 实测** | `https://117.39.34.62:3000` TLS 握手失败；443 被占。多数外部抓取器/模型工具只走 443/https，这一条属"工具侧策略"，**我方无法取证 = UNKNOWN** |

## 1. 测试一：服务端公网状态（家宽网络内本机，经公网 IP 访问）

原始命令（PowerShell，`Invoke-WebRequest`，`-MaximumRedirection 0` 不跟随跳转）：

```powershell
Invoke-WebRequest 'http://117.39.34.62:3000/' -UseBasicParsing -MaximumRedirection 0 -TimeoutSec 12
Invoke-WebRequest 'http://117.39.34.62:3000/api/v1/repos/wenwen/g22-ops' -UseBasicParsing -MaximumRedirection 0
Invoke-WebRequest 'http://117.39.34.62:3000/wenwen/g22-ops/raw/branch/main/README.md' -UseBasicParsing
Invoke-WebRequest 'http://343499.xyz:3000/wenwen/g22-ops' -UseBasicParsing
```

| URL | DNS 解析 | TCP | HTTP | 响应时间 | 重定向 | 返回内容 |
| --- | --- | --- | --- | --- | --- | --- |
| `http://117.39.34.62:3000/` | 字面 IP | OK | **200** | 35 ms | 无 | 15,732 B，Gitea 首页 HTML（`data-theme="gitea-auto"`） |
| `http://117.39.34.62:3000/api/v1/repos/wenwen/g22-ops` | 字面 IP | OK | **200** | 3 ms | 无 | 2,428 B JSON，`"visibility":"public"`、`"private":false`、`permissions.pull=true`、`push=false` |
| `http://117.39.34.62:3000/wenwen/g22-ops/raw/branch/main/README.md` | 字面 IP | OK | **200** | 6 ms | 无 | 4,333 B，内容为新版 README（`# g22-ops ｜ G22 私服运维与发布代码仓库`） |
| `http://343499.xyz:3000/wenwen/g22-ops` | → `117.39.34.62` | OK | **200** | 20 ms | 无 | 80,216 B，仓库首页 HTML |

稳定性（每条 3 次）：`/api/v1/version` 7/2/2 ms、`raw README` 9/14/9 ms、`343499.xyz` 仓库 API 4/8/8 ms，全部 200，无抖动、无限流。

## 2. 测试二：不同网络对照

| 网络 | 是否可用 | 结果 | 说明 |
| --- | --- | --- | --- |
| ① 家宽内网本机（FNOS 所在网络） | 可用 | 四类资源全 200（上表） | 注意：走公网 IP 时受 NAT 环回影响，不能单独作为"外部可通"的证据 |
| ② 豆包云端抓取服务（家宽之外，云端出口） | **可用** | 见 §2.1，全部取到真实内容 | 这就是本轮的"外部网络"对照，也是最强证据 |
| ③ 手机移动网络 | **未测** | — | 本机无移动网络出口，且任务要求"不为测试改变网络环境"，故不测，标 UNKNOWN |
| ④ 境外独立网络 | **未测（无现成线路）** | — | 同上。替代证据：云端抓取服务出口不在本地家宽网段，已能读通，说明不存在"仅白名单 IP 可访问"的限制 |

### 2.1 云端外部抓取结果（原始返回摘录）

- `http://117.39.34.62:3000/api/v1/repos/wenwen/g22-ops` → 返回完整 JSON（605 字符分页片段），`"name":"g22-ops"`、`"size":8408`、`"default_branch":"main"`、`"updated_at":"2026-12-24T22:47:00+08:00"`、`clone_url` = `http://117.39.34.62:3000/wenwen/g22-ops.git`。
- `http://343499.xyz:3000/wenwen/g22-ops/raw/branch/main/README.md` → 返回完整 911 字符 README 正文（目录结构表、铁律 7 条、"怎么用这个仓库"看板表、回滚说明）。
- `http://117.39.34.62:3000/api/v1/repos/wenwen/g22-ops/commits?limit=1&sha=main` → 返回 `sha=ba44cac…`、`message=[G22-336] 交付报告回填…`、`files: docs/G22-336/…md`。

这三条证明：**同一个公网地址，换一个完全不同的出口网络，依然匿名可读**——所以"外部读不了"不是网络层问题。

## 3. 测试三：给 ChatGPT 的公开地址清单（基准 `ba44cac`，无需登录 / Cookie / Token）

| 用途 | URL |
| --- | --- |
| 仓库首页 | `http://117.39.34.62:3000/wenwen/g22-ops` |
| 仓库首页（域名版） | `http://343499.xyz:3000/wenwen/g22-ops` |
| README 原文 | `http://117.39.34.62:3000/wenwen/g22-ops/raw/branch/main/README.md` |
| 仓库 API | `http://117.39.34.62:3000/api/v1/repos/wenwen/g22-ops` |
| main 最新提交 API | `http://117.39.34.62:3000/api/v1/repos/wenwen/g22-ops/commits?limit=1&sha=main` |
| 指定提交详情 API | `http://117.39.34.62:3000/api/v1/repos/wenwen/g22-ops/git/commits/ba44cacf363c8740319f87f17bc2cc61fd7e7165` |
| 公开 Markdown #1 | `http://117.39.34.62:3000/wenwen/g22-ops/raw/branch/main/SECURITY.md`（4,501 B，200 已验证） |
| 公开 Markdown #2 | `http://117.39.34.62:3000/wenwen/g22-ops/raw/branch/main/PROJECT_STATUS.md` |
| 公开代码文件 #1（模板） | `http://117.39.34.62:3000/wenwen/g22-ops/raw/branch/main/templates/wwwroot/web/dl.ashx.template`（18,440 B，200 已验证） |
| 公开代码文件 #2（C#） | `http://117.39.34.62:3000/wenwen/g22-ops/raw/branch/main/wwwroot/web/CHPvP/PvPRank.aspx.cs`（9,634 B，200 已验证） |
| 公开脚本（bat） | `http://117.39.34.62:3000/wenwen/g22-ops/raw/branch/main/server_root/00_一键启动全部.bat`（239 B，200 已验证） |
| 匿名 clone 地址 | `http://117.39.34.62:3000/wenwen/g22-ops.git` |

注意两点，请转告 ChatGPT：
1. **必须用 `http://`，不要用 `https://`**——443 上没有 Gitea，任何 https 都会落到 iKuai 登录页（302 `/login`）。
2. **API 返回里的 `url`/`html_url`/`languages_url` 是内网 `192.168.1.2:3000`**（ROOT_URL 配置所致），不要顺着这些字段再请求；要拼地址就用上表里的 `117.39.34.62:3000` 前缀。

## 4. 测试四：限制排查（逐项给证据）

| 疑点 | 结论 | 证据 |
| --- | --- | --- |
| 境外 IP 访问限制 | **不存在** | 云端抓取服务（非本地家宽出口）三次抓取全部拿到真实内容（§2.1）；同一时刻本机也全通 |
| iKuai 防火墙 / 访问控制 | **对 3000 未阻断**（精确规则集 UNKNOWN） | 外部出口可直连 3000 并拿到 Gitea 响应；未登录 iKuai 后台，故"是否只有部分 IP 放行"无法逐条确认，但至少不是白名单式封锁 |
| 运营商封锁 3000 端口 | **未封** | 上行 3000 在外部出口可访问，四类资源 200；若被封则外部必然全部超时 |
| Gitea 反向代理 / Host 头限制 | **无反代；无 Host 白名单** | ① 443 上任何 Git 路径都 302 `/login`（iKuai）；② 同一 3000 端口分别用 `Host: git.343499.xyz` / `343499.xyz` / `117.39.34.62:3000` / `192.168.1.2:3000` 请求仓库首页，**全部 200**，无 400/403/跳转 → Gitea 未校验 Host |
| 动态 IP / DNS 解析 | **有问题，且是现存最硬的一条** | `343499.xyz` apex A = `117.39.34.62`（= 当前出口 IP，DDNS 正常）；`git.343499.xyz` A = `117.39.38.125`（旧 IP，3000 积极拒绝）；`git` 子域**无 AAAA**，apex 有 AAAA `240e:358:1000:a838:…:29f3`，本机无 IPv6 出口，IPv6 可达性 UNKNOWN |
| Gitea ROOT_URL 泄漏内网地址 | **存在** | API `url`/`languages_url`/`ssh_url` = `192.168.1.2:3000`；`commits` 的 `html_url` 同为内网；仓库首页 3 处出现 `192.168.1.2`（Host 传内网 IP 时增至 9 处） |
| ChatGPT 侧自身的抓取策略（只接受 https/443、拒绝裸 IP 或非标端口） | **UNKNOWN，无法从我方取证** | 我方没有任何 ChatGPT 请求日志或报错原文；本轮只能证明"服务端对外可用"，不能证明"ChatGPT 一定会接受这种地址形态" |

## 5. 判读：ChatGPT 侧最可能卡在哪

按可能性排序（前三条都有 E1 实测支撑，第四条只能标 UNKNOWN）：

1. 它拿到的地址是 `https://git.343499.xyz` —— 域名指向死 IP，且 443 是 iKuai → **必然失败**。
2. 它拿到的是 `https://…` 形式的任何地址 → 443 上没有仓库 → **必然失败**。
3. 它顺着 API 里的 `192.168.1.2:3000` 链接走 → 内网地址在外部不可达 → **必然失败**。
4. 它可能只允许 443/https → 即便给了 `http://117.39.34.62:3000`，也可能在工具层被拒 → **需 ChatGPT 侧实测反馈**。

## 6. 建议（均需批准，本轮未执行）

| 优先级 | 动作 | 效果 | 风险 |
| --- | --- | --- | --- |
| P0 | 把 `git.343499.xyz` 的 A 记录改成跟随当前 IP（或上 DDNS） | 域名版 `http://git.343499.xyz:3000` 立刻可用 | 低，改一条记录，秒级回滚 |
| P1 | 给 Gitea 配 `ROOT_URL = http://117.39.34.62:3000`（或域名版） | 消除 API/页面里的内网地址，ChatGPT 顺着链接走不会掉坑 | 中：改 `app.ini` 需重启 Gitea（本轮禁止） |
| P2 | 在 iKuai/fnOS 上配 `git.343499.xyz` 反代到 `192.168.1.2:3000` + 证书 | 提供 `https://git.343499.xyz` 这种"标准形态"，最省解释成本 | 中高：涉及 443 与证书，配错会影响 iKuai 管理页 |
| P3 | 若 ChatGPT 明确只吃 https，P2 是唯一根治方案 | — | — |

## 7. 未做 / 不可确认（明确边界）

- 未测试手机移动网络、无境外独立线路（任务禁止为测试改网络环境），故这两条为 **UNKNOWN**，不得写成"已验证无地域限制"以外的更强结论。
- 未登录 iKuai 与 fnOS 后台，防火墙/反代的**具体规则条目**为 UNKNOWN；本报告只证明"外部访问 3000 的事实成立"。
- 未取得 ChatGPT 的具体报错原文；其抓取策略（是否强制 https/443、是否接受裸 IP）为 **UNKNOWN**，需用户把 §3 的地址交给 ChatGPT 实测后回填。
- IPv6 路径未验证（本机无 IPv6 出口；`git` 子域无 AAAA，apex 有 AAAA）。
