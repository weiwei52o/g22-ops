# G22-373 验证方案（无副作用）

原则：**默认零 POST、零业务动作、零数据库连接**。登录只允许人工做；任何"充值/发物品/删角色/改金币"一律不在验证范围。

## 一、分层与当前实测状态

| 层 | 内容 | 副作用 | 本轮状态 |
|---|---|---|---|
| L0 文件层 | 生产 4 件哈希 = 候选包；不含旧口令 | 无 | **PASS** |
| L0 凭据层 | `gm.pass` 存在 24B、与包一致；`gm.allow.txt` 内容正确 | 无（管理员会话读取，明文不输出） | **PASS** |
| L0 ACL 层 | 目录/日志 ACE 按 SID 核对 | 无 | **PASS** |
| L1 审计层 | `_gm_auth.log` 可写、失败不静默 | 无 | **PASS**（实测 14 条） |
| L2 HTTP 只读 | 无参数 GET：`/version.txt`、`/gm/*` | 只读 | **部分 FAIL**（见 REPORT 第四节：500 / 404） |
| L3 认证层 | 旧 Cookie 失效、新口令登录、`?k=` 失效 | 人工操作 | **NOT RUN**（人工） |
| L4 业务层 | 发版/暂停/恢复/回退、充值 | **有副作用** | **NOT RUN（禁止）** |

## 二、L2 只读 GET 的正确探测姿势（本轮踩坑后固化）

- **站点绑定**：`mabinogi-web` = `http/*:18085:`，物理根 `D:\g20s2\web`（Junction → `D:\g22\_newshop\server\wwwroot\web`），应用池 `DefaultAppPool`。
- **URL 形态**：`http://<host>:18085/gm/<page>.aspx`（**没有** `/web` 前缀）。
- **来源 IP**：白名单 = `127.0.0.1,::1,192.168.1.*`。
  - 从本机 `<LAN-HOST>` 发起 → 源 `<LAN-HOST>`（白名单内）；
  - 从本机 `127.0.0.1` 或 `hosts` 里的 `rd.343499.xyz`（→127.0.0.1）发起 → 当前 v2 因 F2 缺陷被 404 挡住，v3 修复后应 200。
- **判读**：
  - `404` + 正文 `Not Found`(9B) = 命中 `IpAllowed()` 拒绝分支（看 `_gm_auth.log` 的 `deny-ip` 佐证）；
  - `403` = 已通过 IP，但无认证 Cookie；
  - `500` = 页面运行期异常（必须当事故处理，本轮即 F1）；
  - `200` = 正常渲染。

## 三、部署后（v3）建议验证清单

1. `GET /version.txt` → 200（证明站点与下载链路正常）。
2. `GET /gm/default.aspx`（源 <LAN-HOST>）→ 200，页面含登录表单。
3. `GET /gm/default.aspx`（源 127.0.0.1）→ 200（F2 修复证据）。
4. `GET /gm/dl.aspx`（无 Cookie）→ 200 登录页；`GET /gm/dlzip.aspx`（无 Cookie）→ 403。
5. `_gm_auth.log` 增量：**不应**再出现 `deny-ip ip=127.0.0.1`。
6. 人工登录（幽幽）：新口令登录成功；旧口令登录失败；旧 Cookie 失效；`/gm/RechargeAdmin.aspx?k=…` 不再能认证。
7. 全程禁止：POST、充值、重置、加物品、删角色、连库查询。

## 四、NOT RUN 的写法

未执行的层必须写 `NOT RUN` 并注明原因（缺人工 / 需授权 / 有副作用 / 无外部源 IP），**不得**用"应该没问题"代替，也不得沿用历史结论冒充本次实测。

## 五、本轮已实现的自动化脚本

- `verify_fixed.ps1`（= 372 `verify.ps1` 修 `$F/$f` 变量冲突版，**默认零 POST**，`-NoPost` 显式声明）。
- `probe_http.ps1`（HttpClient 手写探测：不跟随重定向、打印状态码/正文片段/Set-Cookie）。
- `rollback_v3.ps1`（DRY-RUN 列出快照；`-Restore` 才写）。
