# G22-379 变更清单（候选包，未落生产）

## 一、将写入生产的文件（3 个）

| 路径（相对 `<SERVER-ROOT>\wwwroot\web`） | 动作 | 基线 SHA256 | 候选 SHA256 |
| --- | --- | --- | --- |
| `gm\default.aspx` | 覆盖 | `7895EE5C（前 8 位；完整值仅本地保留）` | `1FB1F854（前 8 位；完整值仅本地保留）` |
| `gm\dl.aspx` | 覆盖 | `4F7A2D3D（前 8 位；完整值仅本地保留）` | `6DC589E5（前 8 位；完整值仅本地保留）` |
| `gm\dlzip.aspx` | 覆盖 | `589DB609（前 8 位；完整值仅本地保留）` | `081C776F（前 8 位；完整值仅本地保留）` |

## 二、将新建的文件 / 目录（仅部署时）

| 路径 | 内容 | ACL |
| --- | --- | --- |
| `<JUNCTION-SERVER>\server_gmsecret\_gmfail\` | 新目录 | `/inheritance:r`；SYSTEM、Administrators 完全控制；`IIS APPPOOL\DefaultAppPool` 修改；`IIS_IUSRS` 只读 |
| `<JUNCTION-SERVER>\server_gmsecret\_gmfail\state.tsv` | 空文件（0 B），之后由页面原子替换写入 | 继承目录 ACL（文件级 Modify 给 DefaultAppPool） |

## 三、代码级改动点（逐处）

### `default.aspx`（+185 / −24）
1. 头部插入锁定核心（8,120 字符）：`GmFailPath` / `GmFailRead` / `GmFailWrite` / `GmFailRegister` / `GmFailClear` / `GmFailCheck` / `GmFailNorm`
2. 原 `static Dictionary<string,long> LOGIN_FAIL` 与 `LOGIN_LOCK` 的**进程内**锁逻辑整体替换为 `GmFailCheck(ip)` 调用
3. 登录成功分支：`LOGIN_FAIL.Remove(ip)` → `GmFailClear(ip)`
4. 登录失败分支：原字典写入 → `GmFailRegister(ip)`（返回锁定级别，写审计 `login-bad` / `login-locked`）

### `dl.aspx`（+187 / −1）
1. 同一份锁定核心
2. `Request.Form["pw"]` 比对**之前**插入 `GmFailCheck(dlip)`，命中直接 403 + 剩余时间提示
3. 校验通过、Cookie 下发后 `GmFailClear(dlip)`
4. 原 `login-fail` 审计前插入 `GmFailRegister(dlip)`

### `dlzip.aspx`（+194 / −1）
1. 同一份锁定核心
2. `IpAllowed` 之后插入 `GmFailCheck`
3. `!Authed()` 分支：**带 `g22dl` Cookie 但值无效**才算无效凭据尝试 → `GmFailRegister`；**完全无 Cookie** 属未登录，不计数
4. `Authed()` 通过后 `GmFailClear`

## 四、明确不改

- `gm.pass`（8 B / `1BC10EEC…`）、`gm.allow.txt`（314 B / `3C619BFC…`）、`_gm_auth.log` 及其 ACL
- `web.config`、`secrets\appsettings.config`、`App_Code\*`、`bin\*`
- 五个 `.bak_*`：`default.aspx.bak_pushlink_20261204`、`dl.aspx.bak_fp_1204`、`dl.aspx.bak_pushtoggle_20261204`、`dlzip.aspx.bak_fp_1204`、`push.aspx.bak_moved_20261204`
- `RechargeAdmin.aspx` / `RechargeAdmin.aspx.cs`（377 已部署版，保持不动）
- IIS 站点配置、应用池身份、Launcher / updates、NAS、Gitea、GitHub 镜像策略
- 服务进程：不启停、不回收、不重启

## 五、入仓脱敏

`make_repo_copy_379.ps1` 12 条替换规则（主机名/user profile/内网 IP/本机端口/各根目录）+ 长哈希截断；所有进 `g22-ops` 的副本必须先过替换并自检**0 命中**。
