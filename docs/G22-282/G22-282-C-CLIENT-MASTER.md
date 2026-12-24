# G22-282 · 工作包 C：官方客户端母本可获取性调查

> 结论先行：**能取得"官方安装包"的只有日服（Nexon JP）一条匿名直链，但它属于日服版本线，不能当国服母本；国服（世纪天成）官方完整包目前无匿名可取得路径。**`D:\G22_ORIGINAL_ARCHIVE\Client\` 继续维持空目录 + 说明，不用任何私服/第三方件填充。
> 全部实测时间：2026-12-23 16:30–16:45（本机 PowerShell/curl，E2/E1 混合，逐条标注）。

## 1. 必须区分的四类"客户端"

| 类别 | 定义 | 本项目状态 |
| --- | --- | --- |
| 官方安装包 | 官方站点/官方启动器分发、带官方安装器的完整包 | 日服可得（见 §3）；国服当前不可得（§4） |
| 官方原件 | 官方分发的单个二进制/资源（签名可验） | 仅单个文件可验，非整包 |
| 私服改包 | 在官方文件上做过等长补丁/替换/追加的包 | 本项目 pack 层存在这类改动（G22 自身工序） |
| 第三方整合包 | 他人打包的合集（来源不可控） | 一律不作母本（SKILL §53.4） |

**硬口径（不可让步）**：`Client.exe` 的 Authenticode 有效只证明"这一个 exe 由 Nexon 签发"，**不能推出整包官方**。整包官方性需要对每个 pack、每条 data 条目有官方来源哈希可比对；本项目没有这份官方哈希表。

## 2. 现役客户端已知事实（沿用 G22-281 取证，非本轮新结论）

| 项 | 值 |
| --- | --- |
| `Client.exe` | 19,628,592 B，2022-01-17，FileVersion 1.0.0.1，SHA256 `188BFB0C197B2A0D6D01572C79CE0F0B…`，Authenticode **Valid**，签名者 `CN=NEXON Korea Corporation` |
| `Mabinogi.dll` | **NotSigned** |
| pack | 6 个：`470_SQ`、`gfx1_SQ`、`gfx2_SQ`、`material1_SQ`、`pack20250523.pack1`、`zz2k_texture` |
| `version.dat` | `1.5.85` |
| 服务端侧标识 | `mabi_cngame`（崩溃报告器 projectname），即国服产品线 |

⇒ 客户端与国服（`mabi_cngame`）同线；`Client.exe` 时间（2022-01）远早于 `version.dat 1.5.85`，形态符合"官方旧安装包 + 官方增量补丁累积"。

## 3. 日服（Nexon JP）官方手动下载：**可取得，HTTP 200 实测**

来源页：`https://mabinogi.nexon.co.jp/library/gamedownload.asp`（官方"ゲームダウンロード"，明确列出 4 个文件必须全部下载，用 exe 启动安装器）。

直链与实测（2026-12-23，`curl -I`，本机 DNS 可解析 `mabinogi-patch-live.nexon.co.jp`）：

| 文件 | HTTP | Content-Length | Last-Modified |
| --- | --- | --- | --- |
| `Mabinogi_Setup.exe` | 200 | 10,479,793 | 2024-09-10 07:40:32 GMT |
| `Mabinogi_Setup.z00` | 200 | 3,145,492,309 | 2024-09-10 07:40:01 GMT |
| `Mabinogi_Setup.z01` | 200 | 3,142,701,016 | 2024-09-10 07:39:29 GMT |
| `Mabinogi_Setup.z02` | 200 | 2,788,447,889 | 2024-09-10 07:39:20 GMT |
| 合计 | | **9,087,121,007 B（8.46 GiB）** | |

基础 URL：`https://mabinogi-patch-live.nexon.co.jp/inst/`

判定：**这是真正的官方安装包**（官方站点直链、官方安装器、四卷分卷齐全、200 可下载）。但它是**日服版本线**（`jp_mabinogi`，语系/资源/更新节奏与国服不同），**不能作为国服母本**；若用作"官方结构基线"，也只需解包后取结构/字段对照，无需整包长期落盘。

## 4. 国服（世纪天成）官方完整包：**当前无法匿名取得**

| 检查项 | 实测结果 | 等级 |
| --- | --- | --- |
| 官网运营状态 | `luoqi.tiancity.com` 仍在运营：可见 2025-03-04 / 04-16 / 06-03 / 07-15 例行维护公告，最近可见公告 2025-07 | E1 |
| 登录器形态 | 2023-12-22 官方公告：**2023-12-27 起停用原游戏登录器，改由 TC Game（TCG）平台进入**；TCG 支持"变更目录"挂接已有客户端并校验，无需重下 | E1 |
| 下载中心页面 | `https://luoqi.tiancity.com/homepage/v3/download/download.html` 返回 200，但内容是 JS 渲染；关键逻辑为 `$.getJSON("https://ppds.tiancity.com/download/home/index.php?game=luoqi&callback=?")` 取 `_setup`（完整安装包）与 `_tcg`（TCG 客户端）两个 url | E1 |
| 下载清单接口 | 该 JSONP 接口 2026-12-23 实测：`https` 三种参数组合均 **HTTP 200 / 0 字节**；`http` 返回 302 → 无数据 | E2（实测失败） |
| 旧 CDN 直链域 | `dl.tiancity.com` 无 A 记录（DNS 不可解析） | E2 |
| TCG 站点 | `tcg.tiancity.com` 主域不可解析，`/download` 返回 404 | E2 |

判定：国服官方完整安装包**没有匿名可下载的直链**；可行路径只剩 TC Game 平台（需世纪天成账号，且是"平台内安装/校验"，不是可直接归档的整包），属**需要用户自己的账号与明确授权**（A3/用户参与），本轮不执行。

## 5. 其他官方渠道（仅登记，不作为本项目路径）

- 韩服：`mabinogi.nexon.com` 资料室下载页存在，安装走"게임 스타트"启动器，需韩国 Nexon 账号/地区。
- 北美/全球：只通过 Nexon Launcher 或 Steam 分发（官方支持文档明确"用 launcher 的 Repair Installation / Steam 的 Verify Integrity"），无独立 exe 直链，需账号。

## 6. 结论与建议

1. **客户端母本仍为 UNKNOWN**（与 G22-281 一致，本轮未推翻）。可取得的官方件是日服线，非国服线；国服整包无匿名来源。
2. **不下载 8.46 GiB 日服包**填充 `Client\`：一是版本线不符（SKILL §53.4「错误版本不得冒充母本」），二是与空间治理目标直接冲突。若将来需要官方结构基线，按需单文件取用即可。
3. 真要国服母本，唯一可信路径是 **TC Game 平台 + 用户账号**（A3，需用户在场授权）；届时应同时记录平台版本号、校验结果、来源时间，并明确"平台安装产物"仍是"官方分发件"而非"官方原包"。
4. `D:\G22_ORIGINAL_ARCHIVE\Client\CLIENT-MASTER-STATUS.md` 已追加本轮调查结论（见该文件），保持目录内无任何私服/第三方件。

## 7. 复现命令

```powershell
# 日服四件套可用性
foreach($f in 'Mabinogi_Setup.exe','Mabinogi_Setup.z00','Mabinogi_Setup.z01','Mabinogi_Setup.z02'){
  curl.exe -sS -I -m 25 "https://mabinogi-patch-live.nexon.co.jp/inst/$f"
}
# 国服下载清单接口（预期 200 + 0 字节）
curl.exe -sS -m 20 -w "`n[HTTP:%{http_code} SIZE:%{size_download}]" `
  'https://ppds.tiancity.com/download/home/index.php?game=luoqi&callback=cb'
```
